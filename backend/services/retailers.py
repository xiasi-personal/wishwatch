"""
Retailer search integrations.

Searches real retailer websites/APIs for product deals matching a wish.
Each retailer function returns a list of product dicts with:
    id, title, description, original_price, sale_price, retailer, url, image_url

Strategy:
  - Use retailer search URLs via httpx to fetch real product data
  - Parse results to extract product info and actual product page URLs
  - Fallback to Google Shopping search for broad coverage
"""

from __future__ import annotations

import hashlib
import logging
import re
from typing import Optional
from urllib.parse import quote_plus, urljoin

import httpx
from bs4 import BeautifulSoup

logger = logging.getLogger(__name__)

# Shared HTTP client config
HEADERS = {
    "User-Agent": (
        "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) "
        "AppleWebKit/537.36 (KHTML, like Gecko) "
        "Chrome/120.0.0.0 Safari/537.36"
    ),
    "Accept": "text/html,application/xhtml+xml,application/json",
    "Accept-Language": "en-US,en;q=0.9",
}

TIMEOUT = httpx.Timeout(15.0, connect=10.0)


def _product_id(retailer: str, title: str) -> str:
    """Generate a stable product ID from retailer + title."""
    raw = f"{retailer}:{title}".encode()
    return hashlib.md5(raw).hexdigest()[:12]


def _parse_price(text: str) -> Optional[float]:
    """Extract a numeric price from a string like '$149.99' or '149.99'."""
    if not text:
        return None
    match = re.search(r"[\d,]+\.?\d*", text.replace(",", ""))
    if match:
        try:
            return float(match.group())
        except ValueError:
            return None
    return None


# ── Google Shopping Search ─────────────────────────────────────────────────────

async def search_google_shopping(query: str, max_results: int = 10) -> list[dict]:
    """
    Search Google Shopping for deals.
    Returns product listings with real URLs.
    """
    products = []
    url = f"https://www.google.com/search?q={quote_plus(query)}+deal+sale&tbm=shop"

    try:
        async with httpx.AsyncClient(headers=HEADERS, timeout=TIMEOUT, follow_redirects=True) as client:
            resp = await client.get(url)
            resp.raise_for_status()

        soup = BeautifulSoup(resp.text, "lxml")

        # Google Shopping product cards
        for card in soup.select(".sh-dgr__grid-result, .sh-dlr__list-result")[:max_results]:
            title_el = card.select_one("h3, .tAxDx, .Xjkr3b")
            price_el = card.select_one(".a8Pemb, .kHxwFf, .XrAfOe")
            link_el = card.select_one("a[href]")
            merchant_el = card.select_one(".aULzUe, .IuHnof")

            if not title_el:
                continue

            title = title_el.get_text(strip=True)
            price = _parse_price(price_el.get_text(strip=True) if price_el else "")
            merchant = merchant_el.get_text(strip=True) if merchant_el else "Google Shopping"

            # Extract the actual product URL from Google's redirect
            raw_href = link_el.get("href", "") if link_el else ""
            if raw_href.startswith("/url?"):
                # Extract actual URL from Google redirect
                url_match = re.search(r"[?&]q=([^&]+)", raw_href)
                product_url = url_match.group(1) if url_match else raw_href
            elif raw_href.startswith("http"):
                product_url = raw_href
            else:
                product_url = f"https://www.google.com{raw_href}" if raw_href else ""

            if title and price:
                products.append({
                    "id": _product_id("google", title),
                    "title": title,
                    "description": "",
                    "original_price": price,
                    "sale_price": price,
                    "retailer": merchant,
                    "url": product_url,
                    "image_url": None,
                })

    except Exception as e:
        logger.warning("Google Shopping search failed: %s", e)

    return products


# ── Amazon Search ──────────────────────────────────────────────────────────────

async def search_amazon(query: str, max_results: int = 10) -> list[dict]:
    """
    Search Amazon for product deals.
    Uses Amazon's search page to find products.
    """
    products = []
    url = f"https://www.amazon.com/s?k={quote_plus(query)}&deals-widget=NONE"

    try:
        async with httpx.AsyncClient(headers=HEADERS, timeout=TIMEOUT, follow_redirects=True) as client:
            resp = await client.get(url)
            resp.raise_for_status()

        soup = BeautifulSoup(resp.text, "lxml")

        for item in soup.select('[data-component-type="s-search-result"]')[:max_results]:
            title_el = item.select_one("h2 a span, h2 span")
            price_whole = item.select_one(".a-price-whole")
            price_frac = item.select_one(".a-price-fraction")
            link_el = item.select_one("h2 a")
            old_price_el = item.select_one(".a-text-price .a-offscreen")

            if not title_el:
                continue

            title = title_el.get_text(strip=True)

            # Build price
            current_price = None
            if price_whole:
                whole = price_whole.get_text(strip=True).replace(",", "").rstrip(".")
                frac = price_frac.get_text(strip=True) if price_frac else "00"
                try:
                    current_price = float(f"{whole}.{frac}")
                except ValueError:
                    continue

            if not current_price:
                continue

            # Original price (before discount)
            original_price = current_price
            if old_price_el:
                parsed = _parse_price(old_price_el.get_text(strip=True))
                if parsed and parsed > current_price:
                    original_price = parsed

            # Product URL
            href = link_el.get("href", "") if link_el else ""
            product_url = f"https://www.amazon.com{href}" if href.startswith("/") else href

            products.append({
                "id": _product_id("amazon", title),
                "title": title,
                "description": "",
                "original_price": original_price,
                "sale_price": current_price,
                "retailer": "Amazon",
                "url": product_url,
                "image_url": None,
            })

    except Exception as e:
        logger.warning("Amazon search failed: %s", e)

    return products


# ── Best Buy Search ────────────────────────────────────────────────────────────

async def search_bestbuy(query: str, max_results: int = 10) -> list[dict]:
    """Search Best Buy for product deals."""
    products = []
    url = f"https://www.bestbuy.com/site/searchpage.jsp?st={quote_plus(query)}"

    try:
        async with httpx.AsyncClient(headers=HEADERS, timeout=TIMEOUT, follow_redirects=True) as client:
            resp = await client.get(url)
            resp.raise_for_status()

        soup = BeautifulSoup(resp.text, "lxml")

        for item in soup.select(".sku-item, .list-item")[:max_results]:
            title_el = item.select_one(".sku-title a, h4.sku-header a")
            price_el = item.select_one('[data-testid="customer-price"] span, .priceView-customer-price span')
            was_price_el = item.select_one(".pricing-price__regular-price, .priceView-was-price")

            if not title_el:
                continue

            title = title_el.get_text(strip=True)
            price = _parse_price(price_el.get_text(strip=True) if price_el else "")
            if not price:
                continue

            original = price
            if was_price_el:
                parsed = _parse_price(was_price_el.get_text(strip=True))
                if parsed and parsed > price:
                    original = parsed

            href = title_el.get("href", "")
            product_url = f"https://www.bestbuy.com{href}" if href.startswith("/") else href

            products.append({
                "id": _product_id("bestbuy", title),
                "title": title,
                "description": "",
                "original_price": original,
                "sale_price": price,
                "retailer": "Best Buy",
                "url": product_url,
                "image_url": None,
            })

    except Exception as e:
        logger.warning("Best Buy search failed: %s", e)

    return products


# ── Target Search ──────────────────────────────────────────────────────────────

async def search_target(query: str, max_results: int = 10) -> list[dict]:
    """Search Target using their Redsky API."""
    products = []
    api_url = (
        f"https://redsky.target.com/redsky_aggregations/v1/web/plp_search_v2"
        f"?key=9f36aeafbe60771e321a7cc95a78140772ab3e96"
        f"&channel=WEB&count={max_results}"
        f"&keyword={quote_plus(query)}"
        f"&offset=0&page=%2Fs%2F{quote_plus(query)}"
        f"&pricing_store_id=3991&visitor_id=anonymous"
    )

    try:
        async with httpx.AsyncClient(headers=HEADERS, timeout=TIMEOUT, follow_redirects=True) as client:
            resp = await client.get(api_url)
            resp.raise_for_status()

        data = resp.json()
        search_results = (
            data.get("data", {})
            .get("search", {})
            .get("products", [])
        )

        for item in search_results[:max_results]:
            title = item.get("item", {}).get("product_description", {}).get("title", "")
            tcin = item.get("tcin", "")

            price_data = item.get("price", {})
            current_price = price_data.get("current_retail", 0) or price_data.get("formatted_current_price_default_message", 0)
            reg_price = price_data.get("reg_retail", current_price)

            if isinstance(current_price, str):
                current_price = _parse_price(current_price) or 0
            if isinstance(reg_price, str):
                reg_price = _parse_price(reg_price) or current_price

            if not title or not current_price:
                continue

            product_url = f"https://www.target.com/p/-/A-{tcin}" if tcin else ""

            products.append({
                "id": _product_id("target", title),
                "title": title,
                "description": "",
                "original_price": float(reg_price) if reg_price else float(current_price),
                "sale_price": float(current_price),
                "retailer": "Target",
                "url": product_url,
                "image_url": None,
            })

    except Exception as e:
        logger.warning("Target search failed: %s", e)

    return products


# ── Walmart Search ─────────────────────────────────────────────────────────────

async def search_walmart(query: str, max_results: int = 10) -> list[dict]:
    """Search Walmart for products."""
    products = []
    url = f"https://www.walmart.com/search?q={quote_plus(query)}"

    try:
        async with httpx.AsyncClient(headers=HEADERS, timeout=TIMEOUT, follow_redirects=True) as client:
            resp = await client.get(url)
            resp.raise_for_status()

        soup = BeautifulSoup(resp.text, "lxml")

        for item in soup.select('[data-item-id], .search-result-gridview-item')[:max_results]:
            title_el = item.select_one('[data-automation-id="product-title"], .product-title-link span')
            price_el = item.select_one('[data-automation-id="product-price"] .f2, .price-main .visuallyhidden')
            link_el = item.select_one('a[href*="/ip/"]')

            if not title_el:
                continue

            title = title_el.get_text(strip=True)
            price = _parse_price(price_el.get_text(strip=True) if price_el else "")
            if not price:
                continue

            href = link_el.get("href", "") if link_el else ""
            product_url = f"https://www.walmart.com{href}" if href.startswith("/") else href

            products.append({
                "id": _product_id("walmart", title),
                "title": title,
                "description": "",
                "original_price": price,
                "sale_price": price,
                "retailer": "Walmart",
                "url": product_url,
                "image_url": None,
            })

    except Exception as e:
        logger.warning("Walmart search failed: %s", e)

    return products


# ── Aggregator ─────────────────────────────────────────────────────────────────

async def search_all_retailers(query: str) -> list[dict]:
    """
    Search all supported retailers in parallel and combine results.
    Falls back gracefully if individual retailers fail.
    """
    import asyncio

    tasks = [
        search_google_shopping(query),
        search_amazon(query),
        search_bestbuy(query),
        search_target(query),
        search_walmart(query),
    ]

    results = await asyncio.gather(*tasks, return_exceptions=True)

    all_products = []
    retailer_names = ["Google Shopping", "Amazon", "Best Buy", "Target", "Walmart"]

    for i, result in enumerate(results):
        if isinstance(result, Exception):
            logger.warning("Retailer %s failed: %s", retailer_names[i], result)
        elif isinstance(result, list):
            logger.info("Retailer %s returned %d products", retailer_names[i], len(result))
            all_products.extend(result)

    logger.info("Total products from all retailers: %d", len(all_products))
    return all_products


# ── Direct Search URL generators (always work as fallback) ─────────────────────

def get_retailer_search_urls(query: str) -> list[dict]:
    """
    Generate direct search URLs for all retailers.
    These always work and take users directly to search results.
    Used as a guaranteed fallback.
    """
    encoded = quote_plus(query)
    return [
        {
            "retailer": "Amazon",
            "url": f"https://www.amazon.com/s?k={encoded}",
        },
        {
            "retailer": "Google Shopping",
            "url": f"https://www.google.com/search?tbm=shop&q={encoded}+deal",
        },
        {
            "retailer": "Best Buy",
            "url": f"https://www.bestbuy.com/site/searchpage.jsp?st={encoded}",
        },
        {
            "retailer": "Target",
            "url": f"https://www.target.com/s?searchTerm={encoded}",
        },
        {
            "retailer": "Walmart",
            "url": f"https://www.walmart.com/search?q={encoded}",
        },
    ]
