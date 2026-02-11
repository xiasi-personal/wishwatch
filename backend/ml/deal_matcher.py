"""
State-of-the-art semantic deal matcher using Sentence Transformers.

Uses the all-MiniLM-L6-v2 model to create dense embeddings of wish
descriptions and product listings, then scores with cosine similarity.
Only returns results above a strict confidence threshold to ensure
every surfaced deal is genuinely relevant.
"""

from __future__ import annotations

import logging
import os
from datetime import datetime, timezone
from typing import Optional

import numpy as np

# Set HF cache to project-local directory to avoid permission issues
_CACHE_DIR = os.path.join(os.path.dirname(__file__), "..", ".hf_cache")
os.environ.setdefault("HF_HOME", _CACHE_DIR)

from sentence_transformers import SentenceTransformer, util

logger = logging.getLogger(__name__)

# ── Configuration ──────────────────────────────────────────────────────────────

# Minimum cosine similarity to consider a match (0-1 scale).
# 0.45 is deliberately strict — we'd rather show nothing than bad matches.
SIMILARITY_THRESHOLD = 0.45

# Maximum deals to return per wish
MAX_DEALS_PER_WISH = 5

# Model name — all-MiniLM-L6-v2 is fast, small (80MB), and excellent
# for semantic similarity tasks. Runs on CPU with no issues.
MODEL_NAME = "all-MiniLM-L6-v2"


# ── Text helpers ───────────────────────────────────────────────────────────────

def build_wish_query(title: str, description: Optional[str] = None) -> str:
    """Build a rich query string from a wish for embedding."""
    parts = [title]
    if description:
        parts.append(description)
    return " ".join(parts).strip()


def build_product_text(product: dict) -> str:
    """Build a rich text representation of a product for embedding."""
    parts = [
        product.get("title", ""),
        product.get("description", ""),
        product.get("retailer", ""),
    ]
    return " ".join(p for p in parts if p).strip()


# ── Matching engine ────────────────────────────────────────────────────────────

class DealMatcher:
    """
    Semantic deal matcher powered by sentence-transformers.

    Encodes wishes and products into 384-dim dense vectors and uses
    cosine similarity for matching. Only surfaces results above the
    strict SIMILARITY_THRESHOLD.
    """

    def __init__(self) -> None:
        logger.info("Loading sentence transformer model: %s", MODEL_NAME)
        self.model = SentenceTransformer(MODEL_NAME)
        logger.info("Model loaded successfully")

    def score_products(
        self,
        wish_title: str,
        wish_description: Optional[str],
        products: list[dict],
        max_price: Optional[float] = None,
    ) -> list[dict]:
        """
        Score a list of products against a single wish.

        Returns only products above SIMILARITY_THRESHOLD, sorted by
        descending similarity. Each result is:
            { "product": <dict>, "score": <float 0-1> }
        """
        if not products:
            return []

        wish_query = build_wish_query(wish_title, wish_description)
        product_texts = [build_product_text(p) for p in products]

        # Encode wish and all products in one batch (efficient)
        wish_embedding = self.model.encode(wish_query, convert_to_tensor=True)
        product_embeddings = self.model.encode(product_texts, convert_to_tensor=True)

        # Cosine similarities
        similarities = util.cos_sim(wish_embedding, product_embeddings)[0]
        scores = similarities.cpu().numpy()

        results = []
        for idx, product in enumerate(products):
            score = float(scores[idx])

            # Hard filter: below threshold
            if score < SIMILARITY_THRESHOLD:
                continue

            # Hard filter: over budget
            sale_price = product.get("sale_price") or product.get("price", 0)
            if max_price is not None and sale_price > max_price:
                continue

            results.append({"product": product, "score": round(score, 4)})

        # Sort by score descending, cap at MAX_DEALS_PER_WISH
        results.sort(key=lambda r: r["score"], reverse=True)
        return results[:MAX_DEALS_PER_WISH]

    def match_wishes(
        self, wishes: list[dict], products: list[dict]
    ) -> list[dict]:
        """
        Match all wishes against all available products.

        Returns a flat list of deal dicts ready for the API layer.
        """
        deals: list[dict] = []
        now = datetime.now(timezone.utc).isoformat()

        for wish in wishes:
            scored = self.score_products(
                wish_title=wish["title"],
                wish_description=wish.get("description"),
                products=products,
                max_price=wish.get("max_price"),
            )

            for entry in scored:
                product = entry["product"]
                original = product.get("original_price") or product.get("price", 0)
                sale = product.get("sale_price") or product.get("price", 0)
                discount_pct = (
                    round((original - sale) / original * 100, 1)
                    if original > 0 and sale < original
                    else 0.0
                )

                deals.append(
                    {
                        "id": f"{wish['id']}-{product.get('id', 'unknown')}",
                        "wish_id": wish["id"],
                        "title": product.get("title", ""),
                        "original_price": original,
                        "sale_price": sale,
                        "discount_pct": discount_pct,
                        "retailer": product.get("retailer", "Unknown"),
                        "url": product.get("url", ""),
                        "image_url": product.get("image_url"),
                        "similarity_score": entry["score"],
                        "matched_at": now,
                    }
                )

        return deals


# Module-level singleton
matcher = DealMatcher()
