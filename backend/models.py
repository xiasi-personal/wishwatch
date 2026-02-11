"""Pydantic models shared across the WishWatch backend."""

from __future__ import annotations

from datetime import datetime
from enum import Enum
from typing import Optional

from pydantic import BaseModel, Field


# ── Enums ──────────────────────────────────────────────────────────────────────

class WishStatus(str, Enum):
    ACTIVE = "active"
    DEAL_FOUND = "deal_found"
    PURCHASED = "purchased"
    EXPIRED = "expired"


class Category(str, Enum):
    ELECTRONICS = "electronics"
    HOME = "home"
    FASHION = "fashion"
    SPORTS = "sports"
    BEAUTY = "beauty"
    TOYS = "toys"
    BOOKS = "books"
    AUTOMOTIVE = "automotive"
    GROCERY = "grocery"
    OTHER = "other"


# ── Request / Response ─────────────────────────────────────────────────────────

class WishCreate(BaseModel):
    title: str = Field(..., min_length=1, max_length=200)
    description: Optional[str] = Field(None, max_length=1000)
    category: Category = Category.OTHER
    max_price: Optional[float] = Field(None, gt=0)
    needed_by: Optional[str] = Field(
        None, description="Human-readable deadline, e.g. 'Mar 15' or '2026-03-15'"
    )


class WishResponse(BaseModel):
    id: str
    title: str
    description: Optional[str] = None
    category: Category
    max_price: Optional[float] = None
    needed_by: Optional[str] = None
    status: WishStatus
    created_at: datetime
    deal_count: int = 0


class DealResponse(BaseModel):
    id: str
    wish_id: str
    title: str
    original_price: float
    sale_price: float
    discount_pct: float
    retailer: str
    url: str
    image_url: Optional[str] = None
    similarity_score: float = Field(
        ..., ge=0, le=1, description="ML confidence 0‒1"
    )
    matched_at: datetime


class SavingsSummary(BaseModel):
    total_saved: float
    wishes_tracked: int
    deals_found: int
    best_discount_pct: float


class HealthCheck(BaseModel):
    ok: bool = True
    version: str = "0.1.0"
