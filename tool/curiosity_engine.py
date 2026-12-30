#!/usr/bin/env python3
"""Curiosity Engine scoring repeated visual observations & generating high-value
deduplicated questions stored in SQLite (Living AI Ecosystem Part 3).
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

import browser_observer as bo  # noqa: E402
import preference_memory as pm  # noqa: E402


def _ensure_table(conn: sqlite3.Connection) -> None:
    conn.execute(
        """
        CREATE TABLE IF NOT EXISTS curiosity_questions (
            dedupe_key TEXT PRIMARY KEY,
            question TEXT NOT NULL,
            category TEXT NOT NULL,
            pref_key TEXT NOT NULL,
            score REAL NOT NULL,
            status TEXT NOT NULL,       -- pending | answered | dismissed
            owner_reply TEXT NOT NULL DEFAULT '',
            answered_by_voice INTEGER NOT NULL DEFAULT 0,
            updated_at REAL NOT NULL
        )
        """
    )


def generate_curiosity_candidates(min_score: float = 0.62) -> list[dict[str, Any]]:
    with pm._connect() as conn:
        _ensure_table(conn)
        bo.ensure_observer_table(conn)
        conn.row_factory = sqlite3.Row
        rows = conn.execute(
            "SELECT style_tags, classification, domain, item_title FROM browser_observations WHERE classification IN ('repeated_preference', 'intentional_selection', 'explicitly_approved') ORDER BY observed_at DESC LIMIT 30"
        ).fetchall()

        tag_counts: dict[str, int] = {}
        sample_ref: dict[str, str] = {}
        for r in rows:
            for t in (r["style_tags"] or "").split(","):
                t = t.strip()
                if not t:
                    continue
                tag_counts[t] = tag_counts.get(t, 0) + 1
                sample_ref.setdefault(t, f"{r['domain']}: {r['item_title']}")

        created = []
        now = time.time()
        for tag, cnt in sorted(tag_counts.items(), key=lambda x: -x[1]):
            score = min(1.0, 0.50 + cnt * 0.14)
            if score < min_score:
                continue
            dedupe = f"cur_tag_{tag}"
            existing = conn.execute(
                "SELECT status FROM curiosity_questions WHERE dedupe_key = ?",
                (dedupe,),
            ).fetchone()
            if existing and existing["status"] in ("pending", "answered", "dismissed"):
                continue
            q_text = f"Aap repeatedly '{tag}' visual pattern pasand kar rahe hain ({sample_ref[tag]}). Kya ise default Studio preset banayein?"
            conn.execute(
                """
                INSERT INTO curiosity_questions (dedupe_key, question, category, pref_key, score, status, updated_at)
                VALUES (?, ?, 'visual', ?, ?, 'pending', ?)
                """,
                (dedupe, q_text, tag, round(score, 2), now),
            )
            created.append({"dedupeKey": dedupe, "question": q_text, "score": round(score, 2)})
    return created


def answer_curiosity_question(dedupe_key: str, reply: str, *, by_voice: bool = False) -> dict[str, Any]:
    with pm._connect() as conn:
        _ensure_table(conn)
        conn.row_factory = sqlite3.Row
        row = conn.execute(
            "SELECT * FROM curiosity_questions WHERE dedupe_key = ?",
            (dedupe_key,),
        ).fetchone()
        if not row:
            return {"ok": False, "error": f"Question not found: {dedupe_key}"}
        conn.execute(
            "UPDATE curiosity_questions SET status='answered', owner_reply=?, answered_by_voice=?, updated_at=? WHERE dedupe_key=?",
            (reply, 1 if by_voice else 0, time.time(), dedupe_key),
        )
    pref_res = pm.store_preference(
        category=row["category"],
        pref_key=row["pref_key"],
        value_summary=reply,
        evidence_ref=f"curiosity:{dedupe_key}",
        source="owner_voice" if by_voice else "curiosity_answer",
        confidence=0.92 if by_voice else 0.88,
        approved=True,
    )
    return {"ok": True, "dedupeKey": dedupe_key, "byVoice": by_voice, "memory": pref_res}
