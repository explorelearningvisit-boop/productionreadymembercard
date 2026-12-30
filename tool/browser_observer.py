#!/usr/bin/env python3
"""Opt-In Companion Browser Observation Classifier (Living AI Ecosystem Part 2).

Classifies supported browser session interactions into:
  - accidental_click (short dwell <1800ms, never treated as preference)
  - uncertain (1800..4499ms)
  - intentional_selection (>=4500ms dwell)
  - repeated_preference (>=2 intentional hits on same visual tag)
  - explicitly_approved (user save/download/approval)

Strictly blocks private browsing sessions and unsupported/unrelated domains.
"""
from __future__ import annotations

import sqlite3
import sys
import time
from pathlib import Path
from typing import Any

TOOL_DIR = Path(__file__).resolve().parent
if str(TOOL_DIR) not in sys.path:
    sys.path.insert(0, str(TOOL_DIR))

import preference_memory as pm  # noqa: E402

SUPPORTED_DOMAINS = {
    "pinterest.com",
    "dribbble.com",
    "behance.net",
    "figma.com",
    "flutter.dev",
    "pub.dev",
    "material.io",
    "studio_internal",
}


def is_supported_domain(domain: str) -> bool:
    clean = (domain or "").strip().lower()
    return any(clean == d or clean.endswith(f".{d}") for d in SUPPORTED_DOMAINS)


def ensure_observer_table(conn: sqlite3.Connection) -> None:
    conn.execute(
        """
        CREATE TABLE IF NOT EXISTS browser_observations (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            domain TEXT NOT NULL,
            item_title TEXT NOT NULL,
            dwell_ms INTEGER NOT NULL,
            classification TEXT NOT NULL,
            approved INTEGER NOT NULL,
            style_tags TEXT NOT NULL,
            observed_at REAL NOT NULL
        )
        """
    )


def observe_event(
    *,
    opt_in: bool,
    domain: str,
    item_title: str,
    dwell_ms: int,
    approved: bool = False,
    is_private: bool = False,
    style_tags: list[str] | None = None,
) -> dict[str, Any]:
    if not opt_in or is_private or not is_supported_domain(domain):
        return {
            "ok": False,
            "ignored": True,
            "reason": "Opt-out, private session, or unsupported domain",
        }

    tags = [t.strip().lower() for t in (style_tags or []) if t.strip()]
    now = time.time()

    with pm._connect() as conn:
        ensure_observer_table(conn)
        prior_hits = 0
        for tag in tags:
            rows = conn.execute(
                "SELECT COUNT(*) FROM browser_observations WHERE style_tags LIKE ? AND classification != 'accidental_click'",
                (f"%{tag}%",),
            ).fetchone()
            prior_hits = max(prior_hits, int(rows[0]) if rows else 0)

        if approved:
            kind = "explicitly_approved"
        elif dwell_ms < 1800 and prior_hits == 0:
            kind = "accidental_click"
        elif (dwell_ms >= 4000 and prior_hits >= 1):
            kind = "repeated_preference"
        elif dwell_ms >= 4500:
            kind = "intentional_selection"
        else:
            kind = "uncertain"

        conn.execute(
            """
            INSERT INTO browser_observations (domain, item_title, dwell_ms, classification, approved, style_tags, observed_at)
            VALUES (?, ?, ?, ?, ?, ?, ?)
            """,
            (domain.strip().lower(), item_title.strip(), int(dwell_ms), kind, 1 if approved else 0, ",".join(tags), now),
        )

    if approved and tags:
        pm.store_preference(
            category="approvedReference",
            pref_key=item_title.strip(),
            value_summary=f"Approved from {domain}: {', '.join(tags)}",
            evidence_ref=f"browser:{domain}",
            source="pinterest_approved",
            confidence=0.86,
            approved=True,
        )

    return {
        "ok": True,
        "classification": kind,
        "domain": domain.strip().lower(),
        "itemTitle": item_title,
        "styleTags": tags,
        "treatedAsPreference": kind in {"repeated_preference", "explicitly_approved"},
    }
