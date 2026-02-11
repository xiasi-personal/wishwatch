"""
WishWatch API — FastAPI backend with ML-powered deal matching.

Uses sentence-transformers for semantic matching and real retailer
search integrations. Scans retailers daily in the background.

Run with:
    uvicorn main:app --reload --port 4000
"""

from __future__ import annotations

import asyncio
import logging
import uuid
from contextlib import asynccontextmanager
from datetime import datetime, timezone
from typing import Optional

from apscheduler.schedulers.asyncio import AsyncIOScheduler
from fastapi import FastAPI, HTTPException, Query
from fastapi.middleware.cors import CORSMiddleware

from models import (
    Category,
    DealResponse,
    HealthCheck,
    SavingsSummary,
    WishCreate,
    WishResponse,
    WishStatus,
)
from ml.deal_matcher import matcher
from services.retailers import search_all_retailers, get_retailer_search_urls

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

# ── In-memory store ────────────────────────────────────────────────────────────

wishes: list[dict] = []
deals: list[dict] = []
purchased: list[dict] = []
product_cache: list[dict] = []  # cached products from last retailer scan


# ── Background deal scanning ───────────────────────────────────────────────────

async def scan_deals_for_wish(wish: dict) -> list[dict]:
    """
    Search all retailers for a single wish, then ML-rank the results.
    Only returns high-confidence matches.
    """
    query = wish["title"]
    if wish.get("description"):
        query += " " + wish["description"]

    logger.info("Scanning retailers for wish: %s", wish["title"])

    # Search all retailers in parallel
    products = await search_all_retailers(query)

    if not products:
        logger.info("No products found from retailers for: %s", wish["title"])
        return []

    # ML-rank the results with strict threshold
    matched = matcher.score_products(
        wish_title=wish["title"],
        wish_description=wish.get("description"),
        products=products,
        max_price=wish.get("max_price"),
    )

    logger.info(
        "Found %d high-confidence matches for: %s",
        len(matched), wish["title"],
    )

    # Build deal objects
    now = datetime.now(timezone.utc).isoformat()
    wish_deals = []
    for entry in matched:
        product = entry["product"]
        original = product.get("original_price", 0)
        sale = product.get("sale_price", 0)
        discount_pct = (
            round((original - sale) / original * 100, 1)
            if original > 0 and sale < original
            else 0.0
        )

        # If we couldn't get a real product URL, use the retailer search URL
        product_url = product.get("url", "")
        if not product_url or product_url == "":
            retailer_urls = get_retailer_search_urls(wish["title"])
            for ru in retailer_urls:
                if ru["retailer"].lower() in product.get("retailer", "").lower():
                    product_url = ru["url"]
                    break
            if not product_url:
                product_url = retailer_urls[0]["url"]  # Fallback to Amazon search

        wish_deals.append({
            "id": f"{wish['id']}-{product.get('id', uuid.uuid4().hex[:8])}",
            "wish_id": wish["id"],
            "title": product.get("title", ""),
            "original_price": original,
            "sale_price": sale,
            "discount_pct": discount_pct,
            "retailer": product.get("retailer", "Unknown"),
            "url": product_url,
            "image_url": product.get("image_url"),
            "similarity_score": entry["score"],
            "matched_at": now,
        })

    return wish_deals


async def run_full_scan() -> None:
    """Scan all retailers for all active wishes. Runs daily."""
    global deals
    logger.info("Starting full deal scan for %d wishes...", len(wishes))

    active = [w for w in wishes if w["status"] in (WishStatus.ACTIVE, WishStatus.DEAL_FOUND)]
    if not active:
        logger.info("No active wishes to scan.")
        return

    all_deals: list[dict] = []
    for wish in active:
        try:
            wish_deals = await scan_deals_for_wish(wish)
            all_deals.extend(wish_deals)
        except Exception as e:
            logger.error("Failed scanning for wish %s: %s", wish["title"], e)

    deals = all_deals

    # Update wish statuses
    wish_ids_with_deals = {d["wish_id"] for d in deals}
    for w in wishes:
        if w["status"] == WishStatus.ACTIVE and w["id"] in wish_ids_with_deals:
            w["status"] = WishStatus.DEAL_FOUND
        elif w["status"] == WishStatus.DEAL_FOUND and w["id"] not in wish_ids_with_deals:
            w["status"] = WishStatus.ACTIVE

    logger.info("Full scan complete. Found %d total deals.", len(deals))


# ── App lifecycle ──────────────────────────────────────────────────────────────

scheduler = AsyncIOScheduler()


@asynccontextmanager
async def lifespan(app: FastAPI):
    # Schedule daily scan at 6 AM
    scheduler.add_job(run_full_scan, "cron", hour=6, minute=0, id="daily_scan")
    scheduler.start()
    logger.info("Background scheduler started — daily scan at 6:00 AM")
    yield
    scheduler.shutdown()


# ── App setup ──────────────────────────────────────────────────────────────────

app = FastAPI(
    title="WishWatch API",
    version="0.2.0",
    description="ML-powered deal hunting with sentence-transformers and real retailer search.",
    lifespan=lifespan,
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_methods=["*"],
    allow_headers=["*"],
)


# ── Routes ─────────────────────────────────────────────────────────────────────

@app.get("/", response_model=HealthCheck)
async def root():
    return HealthCheck()


@app.get("/health", response_model=HealthCheck)
async def health():
    return HealthCheck()


# ── Wishes ─────────────────────────────────────────────────────────────────────

@app.get("/wishes", response_model=list[WishResponse])
async def list_wishes():
    return [
        WishResponse(
            **{k: v for k, v in w.items() if k != "deal_count"},
            deal_count=sum(1 for d in deals if d["wish_id"] == w["id"]),
        )
        for w in wishes
    ]


@app.post("/wishes", response_model=WishResponse, status_code=201)
async def create_wish(body: WishCreate):
    wish = {
        "id": f"wish-{uuid.uuid4().hex[:8]}",
        "title": body.title,
        "description": body.description,
        "category": body.category,
        "max_price": body.max_price,
        "needed_by": body.needed_by,
        "status": WishStatus.ACTIVE,
        "created_at": datetime.now(timezone.utc),
    }
    wishes.insert(0, wish)

    # Immediately scan for this new wish in background
    asyncio.create_task(_scan_single_wish(wish))

    return WishResponse(
        **wish,
        deal_count=0,
    )


async def _scan_single_wish(wish: dict) -> None:
    """Background task: scan retailers for a newly added wish."""
    try:
        new_deals = await scan_deals_for_wish(wish)
        deals.extend(new_deals)
        if new_deals:
            wish["status"] = WishStatus.DEAL_FOUND
            logger.info("Found %d deals for new wish: %s", len(new_deals), wish["title"])
        else:
            logger.info("No deals yet for: %s (will retry on next scan)", wish["title"])
    except Exception as e:
        logger.error("Background scan failed for %s: %s", wish["title"], e)


@app.delete("/wishes/{wish_id}")
async def delete_wish(wish_id: str):
    global wishes, deals
    before = len(wishes)
    wishes = [w for w in wishes if w["id"] != wish_id]
    if len(wishes) == before:
        raise HTTPException(404, "Wish not found")
    deals = [d for d in deals if d["wish_id"] != wish_id]
    return {"ok": True}


@app.post("/wishes/{wish_id}/purchased")
async def mark_purchased(wish_id: str, actual_price: Optional[float] = Query(None)):
    """Mark a wish as purchased and record savings."""
    wish = next((w for w in wishes if w["id"] == wish_id), None)
    if not wish:
        raise HTTPException(404, "Wish not found")
    wish["status"] = WishStatus.PURCHASED

    best_deal = min(
        (d for d in deals if d["wish_id"] == wish_id),
        key=lambda d: d["sale_price"],
        default=None,
    )
    if best_deal:
        saved = best_deal["original_price"] - (
            actual_price if actual_price is not None else best_deal["sale_price"]
        )
        purchased.append({
            "wish_id": wish_id,
            "title": wish["title"],
            "saved": max(saved, 0),
            "deal_title": best_deal["title"],
            "purchased_at": datetime.now(timezone.utc).isoformat(),
        })

    # Remove deals for purchased wish
    deals[:] = [d for d in deals if d["wish_id"] != wish_id]
    return {"ok": True}


# ── Deals ──────────────────────────────────────────────────────────────────────

@app.get("/deals", response_model=list[DealResponse])
async def list_deals():
    return [DealResponse(**d) for d in deals]


@app.get("/deals/{wish_id}", response_model=list[DealResponse])
async def deals_for_wish(wish_id: str):
    return [DealResponse(**d) for d in deals if d["wish_id"] == wish_id]


@app.post("/deals/refresh")
async def refresh_deals():
    """Trigger an immediate full scan of all retailers."""
    await run_full_scan()
    return {"ok": True, "deal_count": len(deals)}


# ── Savings ────────────────────────────────────────────────────────────────────

@app.get("/savings", response_model=SavingsSummary)
async def savings_summary():
    total_saved = sum(p["saved"] for p in purchased)
    best_pct = 0.0
    for d in deals:
        if d["original_price"] > 0:
            pct = (d["original_price"] - d["sale_price"]) / d["original_price"] * 100
            best_pct = max(best_pct, pct)
    return SavingsSummary(
        total_saved=round(total_saved, 2),
        wishes_tracked=len([w for w in wishes if w["status"] != WishStatus.PURCHASED]),
        deals_found=len(deals),
        best_discount_pct=round(best_pct, 1),
    )
