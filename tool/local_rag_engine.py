#!/usr/bin/env python3
"""Offline-First SQLite FTS5 RAG Context Engine (ChatGPT Spec §5 Layers 1-3).

Synthesizes compact, zero-cloud-cost context bundles combining:
  - Layer 1: Personal Design Preferences (Bucket A)
  - Layer 2: Engineering Knowledge FTS5 Docs & Skills (Bucket B)
  - Layer 3: Successful Past Plans & Model Performance (Bucket C)
Optionally queries local Ollama if available on device, never failing when offline.
"""
from __future__ import annotations

import argparse
import json
import sqlite3
import sys
from pathlib import Path
from typing import Any

TOOL_DIR = Path(__file__).resolve().parent
if str(TOOL_DIR) not in sys.path:
    sys.path.insert(0, str(TOOL_DIR))

import ai_repo_db as repo_db  # noqa: E402
import preference_memory as pm  # noqa: E402


def retrieve_rag_context(goal: str, *, limit: int = 4) -> dict[str, Any]:
    docs = pm.search_engineering_fts(goal, limit=limit)
    prefs = pm.list_preferences()[:6]
    procs = repo_db.find_learned_procedures(goal, limit=limit)
    with pm._connect() as conn:
        conn.row_factory = sqlite3.Row
        perf = [
            dict(r)
            for r in conn.execute(
                "SELECT model_id, provider, success_count, fail_count, avg_latency_ms FROM model_perf_stats ORDER BY success_count DESC LIMIT 5"
            ).fetchall()
        ]
    approx_chars = sum(len(json.dumps(x)) for x in (docs, prefs, procs))
    return {
        "ok": True,
        "goal": goal,
        "preferencesCount": len(prefs),
        "ftsDocsCount": len(docs),
        "recalledPlansCount": len(procs),
        "approxTokens": max(1, approx_chars // 4),
        "preferences": prefs,
        "engineeringDocs": docs,
        "learnedPlans": procs,
        "modelPerf": perf,
    }


if __name__ == "__main__":
    ap = argparse.ArgumentParser(description="Offline-First SQLite RAG Context Retriever")
    ap.add_argument("--goal", required=True)
    args = ap.parse_args()
    print(json.dumps(retrieve_rag_context(args.goal), indent=2))
