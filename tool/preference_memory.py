#!/usr/bin/env python3
"""Personal Design Memory & 5-Bucket Offline-First SQLite FTS5 Knowledge Engine
(Living AI Ecosystem Parts 4 & 7).

Strictly separates:
  A. User Preference Memory (`pref_memory_entries` — 12 categories + confidence + forget)
  B. Engineering Knowledge (`eng_knowledge_meta` + FTS5 `eng_knowledge_fts`)
  C. Task Experience & Model Performance (`learned_procedures`, `model_perf_stats`)
  D. Curated Training Datasets (`curated_training_datasets` — reviewed-only gate!)
  E. Model Weights / LoRA Adapter Metadata (`model_weights_meta`)
"""
from __future__ import annotations

import argparse
import json
import sqlite3
import time
from pathlib import Path
from typing import Any

REPO_ROOT = Path(__file__).resolve().parent.parent
DB_PATH = REPO_ROOT / ".antigem" / "repo_knowledge.db"

PREF_CATEGORIES = {
    "visual",
    "typography",
    "colour",
    "layout",
    "borderRadius",
    "glassMaterial",
    "animation",
    "approvedReference",
    "rejectedPattern",
    "successfulImpl",
    "failedImpl",
    "voiceFeedback",
}


def ensure_living_buckets(conn: sqlite3.Connection) -> None:
    conn.executescript(
        """
        -- Bucket A: User Preference Memory (12 categories, provenance & forget support)
        CREATE TABLE IF NOT EXISTS pref_memory_entries (
            id TEXT PRIMARY KEY,
            category TEXT NOT NULL,
            pref_key TEXT NOT NULL,
            value_summary TEXT NOT NULL,
            confidence REAL NOT NULL,
            evidence_ref TEXT NOT NULL,
            source TEXT NOT NULL,
            evidence_count INTEGER NOT NULL DEFAULT 1,
            corrected_by_owner INTEGER NOT NULL DEFAULT 0,
            updated_at REAL NOT NULL
        );

        -- Bucket B: Engineering Knowledge (FTS5 full-text search + metadata)
        CREATE TABLE IF NOT EXISTS eng_knowledge_meta (
            doc_id TEXT PRIMARY KEY,
            kind TEXT NOT NULL,       -- cached_doc | skill_def | code_example | research_note
            title TEXT NOT NULL,
            source_url TEXT NOT NULL,
            body TEXT NOT NULL,
            license_id TEXT NOT NULL,
            updated_at REAL NOT NULL
        );
        CREATE VIRTUAL TABLE IF NOT EXISTS eng_knowledge_fts USING fts5(
            doc_id UNINDEXED,
            title,
            kind,
            body
        );

        -- Bucket C: Model Performance Telemetry
        CREATE TABLE IF NOT EXISTS model_perf_stats (
            model_id TEXT PRIMARY KEY,
            provider TEXT NOT NULL,
            success_count INTEGER NOT NULL DEFAULT 0,
            fail_count INTEGER NOT NULL DEFAULT 0,
            avg_latency_ms INTEGER NOT NULL DEFAULT 0,
            avg_tokens INTEGER NOT NULL DEFAULT 0,
            updated_at REAL NOT NULL
        );

        -- Bucket D: Curated-Only Training Datasets (raw browsing NEVER admitted!)
        CREATE TABLE IF NOT EXISTS curated_training_datasets (
            sample_id TEXT PRIMARY KEY,
            bucket_source TEXT NOT NULL,
            prompt TEXT NOT NULL,
            expected_json TEXT NOT NULL,
            approved_by_owner INTEGER NOT NULL DEFAULT 0,
            reviewed_by TEXT NOT NULL,
            created_at REAL NOT NULL
        );

        -- Bucket E: Model Weights & Optional LoRA Adapter Metadata
        CREATE TABLE IF NOT EXISTS model_weights_meta (
            adapter_id TEXT PRIMARY KEY,
            base_model TEXT NOT NULL,
            adapter_path TEXT NOT NULL,
            lora_rank INTEGER NOT NULL DEFAULT 8,
            dataset_samples INTEGER NOT NULL DEFAULT 0,
            status TEXT NOT NULL,
            updated_at REAL NOT NULL
        );

        -- Continuous Self-Evolution: Verified Skills, Active Guard Rules & Adaptive Routing Weights
        CREATE TABLE IF NOT EXISTS skill_catalog (
            skill_id TEXT PRIMARY KEY,
            title TEXT NOT NULL,
            feature_area TEXT NOT NULL,
            trigger_keywords TEXT NOT NULL,
            tool_chain TEXT NOT NULL,
            patch_template_json TEXT NOT NULL,
            preconditions_json TEXT NOT NULL,
            verify_assertions_json TEXT NOT NULL,
            success_count INTEGER NOT NULL DEFAULT 0,
            fail_count INTEGER NOT NULL DEFAULT 0,
            confidence REAL NOT NULL DEFAULT 0.5,
            status TEXT NOT NULL DEFAULT 'candidate',
            updated_at REAL NOT NULL
        );

        CREATE TABLE IF NOT EXISTS learned_guard_rules (
            rule_id TEXT PRIMARY KEY,
            category TEXT NOT NULL,
            target_pattern TEXT NOT NULL,
            predicate_json TEXT NOT NULL,
            fix_patch_json TEXT NOT NULL,
            severity TEXT NOT NULL DEFAULT 'warn',
            hits_prevented INTEGER NOT NULL DEFAULT 0,
            origin_bug TEXT NOT NULL DEFAULT '',
            active INTEGER NOT NULL DEFAULT 1,
            updated_at REAL NOT NULL
        );

        CREATE TABLE IF NOT EXISTS routing_weights (
            area TEXT NOT NULL,
            keyword TEXT NOT NULL,
            file_path TEXT NOT NULL,
            model_id TEXT NOT NULL,
            weight REAL NOT NULL DEFAULT 1.0,
            successes INTEGER NOT NULL DEFAULT 0,
            failures INTEGER NOT NULL DEFAULT 0,
            updated_at REAL NOT NULL,
            PRIMARY KEY (area, keyword, file_path, model_id)
        );
        """
    )


def _connect() -> sqlite3.Connection:
    DB_PATH.parent.mkdir(parents=True, exist_ok=True)
    conn = sqlite3.connect(DB_PATH)
    ensure_living_buckets(conn)
    return conn


def store_preference(
    *,
    category: str,
    pref_key: str,
    value_summary: str,
    evidence_ref: str,
    source: str,
    confidence: float = 0.7,
    is_private_browsing: bool = False,
    approved: bool = True,
) -> dict[str, Any]:
    if is_private_browsing or not approved:
        return {
            "ok": False,
            "blocked": "privacy_gate",
            "error": "Private or unapproved observation cannot enter personal memory",
        }
    if category not in PREF_CATEGORIES:
        return {"ok": False, "error": f"Unknown preference category: {category}"}
    entry_id = f"{category}::{pref_key.strip()}"
    now = time.time()
    conf = max(0.0, min(1.0, float(confidence)))
    with _connect() as conn:
        row = conn.execute(
            "SELECT confidence, evidence_count FROM pref_memory_entries WHERE id = ?",
            (entry_id,),
        ).fetchone()
        if row:
            new_conf = max(0.0, min(1.0, ((float(row[0]) + conf) / 2.0) + 0.08))
            ev_cnt = int(row[1]) + 1
            conn.execute(
                """
                UPDATE pref_memory_entries
                SET value_summary=?, confidence=?, evidence_ref=?, source=?, evidence_count=?, updated_at=?
                WHERE id=?
                """,
                (value_summary, new_conf, evidence_ref, source, ev_cnt, now, entry_id),
            )
            return {"ok": True, "id": entry_id, "confidence": round(new_conf, 2), "evidenceCount": ev_cnt}
        conn.execute(
            """
            INSERT INTO pref_memory_entries
            (id, category, pref_key, value_summary, confidence, evidence_ref, source, evidence_count, corrected_by_owner, updated_at)
            VALUES (?, ?, ?, ?, ?, ?, ?, 1, 0, ?)
            """,
            (entry_id, category, pref_key.strip(), value_summary, conf, evidence_ref, source, now),
        )
    return {"ok": True, "id": entry_id, "confidence": round(conf, 2), "evidenceCount": 1}


def forget_preference(entry_id: str) -> dict[str, Any]:
    with _connect() as conn:
        cur = conn.execute("DELETE FROM pref_memory_entries WHERE id = ?", (entry_id,))
        return {"ok": cur.rowcount > 0, "deleted": cur.rowcount}


def list_preferences(category: str | None = None) -> list[dict[str, Any]]:
    with _connect() as conn:
        conn.row_factory = sqlite3.Row
        if category:
            rows = conn.execute(
                "SELECT * FROM pref_memory_entries WHERE category = ? ORDER BY updated_at DESC",
                (category,),
            ).fetchall()
        else:
            rows = conn.execute("SELECT * FROM pref_memory_entries ORDER BY updated_at DESC").fetchall()
    return [dict(r) for r in rows]


def index_engineering_doc(
    *,
    doc_id: str,
    kind: str,
    title: str,
    body: str,
    source_url: str = "internal",
    license_id: str = "INTERNAL",
) -> dict[str, Any]:
    now = time.time()
    with _connect() as conn:
        conn.execute(
            """
            INSERT OR REPLACE INTO eng_knowledge_meta (doc_id, kind, title, source_url, body, license_id, updated_at)
            VALUES (?, ?, ?, ?, ?, ?, ?)
            """,
            (doc_id, kind, title, source_url, body, license_id, now),
        )
        conn.execute("DELETE FROM eng_knowledge_fts WHERE doc_id = ?", (doc_id,))
        conn.execute(
            "INSERT INTO eng_knowledge_fts (doc_id, title, kind, body) VALUES (?, ?, ?, ?)",
            (doc_id, title, kind, body),
        )
    return {"ok": True, "docId": doc_id}


def search_engineering_fts(query: str, limit: int = 8) -> list[dict[str, Any]]:
    clean = " ".join(w for w in query.strip().split() if w.isalnum() or "_" in w)
    if not clean:
        return []
    with _connect() as conn:
        conn.row_factory = sqlite3.Row
        rows = conn.execute(
            """
            SELECT m.doc_id, m.kind, m.title, m.source_url, m.license_id, bm25(eng_knowledge_fts) AS rank
            FROM eng_knowledge_fts f
            JOIN eng_knowledge_meta m ON m.doc_id = f.doc_id
            WHERE eng_knowledge_fts MATCH ?
            ORDER BY rank ASC LIMIT ?
            """,
            (clean, limit),
        ).fetchall()
    return [dict(r) for r in rows]


def record_model_perf(model_id: str, provider: str, *, ok: bool, latency_ms: int, tokens: int) -> dict[str, Any]:
    now = time.time()
    with _connect() as conn:
        row = conn.execute(
            "SELECT success_count, fail_count, avg_latency_ms, avg_tokens FROM model_perf_stats WHERE model_id=?",
            (model_id,),
        ).fetchone()
        if row:
            s = int(row[0]) + (1 if ok else 0)
            f = int(row[1]) + (0 if ok else 1)
            n = max(1, s + f)
            avg_l = int(((int(row[2]) * (n - 1)) + latency_ms) / n)
            avg_t = int(((int(row[3]) * (n - 1)) + tokens) / n)
            conn.execute(
                "UPDATE model_perf_stats SET provider=?, success_count=?, fail_count=?, avg_latency_ms=?, avg_tokens=?, updated_at=? WHERE model_id=?",
                (provider, s, f, avg_l, avg_t, now, model_id),
            )
            return {"ok": True, "modelId": model_id, "success": s, "fail": f, "avgLatencyMs": avg_l}
        conn.execute(
            "INSERT INTO model_perf_stats VALUES (?, ?, ?, ?, ?, ?, ?)",
            (model_id, provider, 1 if ok else 0, 0 if ok else 1, latency_ms, tokens, now),
        )
    return {"ok": True, "modelId": model_id, "success": 1 if ok else 0, "fail": 0 if ok else 1}


def main() -> int:
    ap = argparse.ArgumentParser(description="5-Bucket Personal Memory & FTS5 Knowledge CLI")
    ap.add_argument("--list", action="store_true")
    ap.add_argument("--fts", default="")
    args = ap.parse_args()
    if args.fts:
        print(json.dumps({"ok": True, "hits": search_engineering_fts(args.fts)}, indent=2))
        return 0
    print(json.dumps({"ok": True, "preferences": list_preferences()}, indent=2))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
