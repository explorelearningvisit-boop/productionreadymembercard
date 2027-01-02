#!/usr/bin/env python3
"""Schema-Validated Tool Registry for BAD GYM Ecosystem (Phase 5 / Part 8).

Persists discoverable tools across MCP, CLI, Python utilities, Flutter helpers,
image processors, and code analyzers inside `.antigem/repo_knowledge.db`
(`tool_registry` table) with permission & approval gates.
"""
from __future__ import annotations

import argparse
import json
import shutil
import sqlite3
import time
from dataclasses import asdict, dataclass
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parent.parent
DB_PATH = REPO_ROOT / ".antigem" / "repo_knowledge.db"


@dataclass
class ToolRecord:
    name: str
    description: str
    category: str           # cli | python | runtime | mcp | flutter
    input_schema: str
    output_schema: str
    supported_os: str
    file_types: str
    permissions: str        # read_only | canvas_edit | device_adb | privileged
    dependencies: str
    execution_method: str
    cost_tier: str          # free_local | included_cli | metered_api
    test_status: str        # verified | partial | pending_approval
    version: str
    approved: int = 1


BUILTIN_TOOLS: list[ToolRecord] = [
    ToolRecord("ai_context_sync", "Instant verified repo HEAD, version & APK snapshot", "python", "{}", "json", "android,linux", ".py,.yaml", "read_only", "python3", "python3 tool/ai_context_sync.py", "free_local", "verified", "1.0"),
    ToolRecord("ai_repo_db", "SQLite symbol/key/impact/asset graph search", "python", "{query,impact,asset}", "json", "android,linux", ".dart,.py,.kt", "read_only", "sqlite3", "python3 tool/ai_repo_db.py --query <term>", "free_local", "verified", "1.0"),
    ToolRecord("ai_harness", "Task router & preference/invariant reinforcement", "python", "{route,memory}", "json", "android,linux", "*", "read_only", "python3", "python3 tool/ai_harness.py --route <goal>", "free_local", "verified", "1.0"),
    ToolRecord("agent_live_runtime", "In-app :8766 inspect, dp-edit, ui-action, control lock", "runtime", "{id,op,fields}", "json", "android", "runtime", "canvas_edit", "flutter", "HTTP 127.0.0.1:8766/agent/*", "free_local", "verified", "290"),
    ToolRecord("studio_value_auditor", "Live value-by-value audit across tabs, dp bounds & contrast", "python", "{agentUrl,delay}", "json", "android,linux", "runtime", "canvas_edit", "python3", "python3 tool/studio_value_auditor.py", "free_local", "verified", "1.0"),
    ToolRecord("ui_spatial_graph", "Validates spatial route ValueKeys against Dart sources", "python", "{}", "json", "android,linux", ".dart", "read_only", "python3", "python3 tool/ui_spatial_graph.py", "free_local", "verified", "1.0"),
    ToolRecord("ai_council", "Persistent-thread two-way Head <-> Worker AI orchestrator", "python", "{goal,head,workers}", "json", "android,linux", "*", "read_only", "codex,agy,opencode", "python3 tool/ai_council.py --goal <goal>", "included_cli", "verified", "2.0"),
    ToolRecord("vision_region_diff", "Crops bbox region using /agent/inspect & computes delta", "python", "{image,rect}", "json", "android,linux", ".png,.jpg", "read_only", "Pillow", "python3 tool/vision_region_diff.py", "free_local", "verified", "1.0"),
    ToolRecord("screen_vision_engine", "Multi-region tile-SSIM, pixel WCAG contrast & spatial-map defect auditor", "python", "{before,after,spatialMap}", "json", "android,linux", ".png,.jpg", "read_only", "Pillow", "python3 -c 'import screen_vision_engine'", "free_local", "verified", "299"),
    ToolRecord("live_vision_screencast", "Zero-API-fee live screen vision frame-delta gate & multi-cursor director", "python", "{pngBase64,spatialMap,goal,director}", "json", "android,linux", ".png", "canvas_edit", "Pillow,opencode,codex", "HTTP :8765/ecosystem/screencast-tick", "free_local", "verified", "300"),
    ToolRecord("skill_evolution_engine", "Verification-gated skill promotion, learned guard rules & adaptive weights", "python", "{goal,verified,patchOp}", "json", "android,linux", "*", "read_only", "sqlite3", "python3 -c 'import skill_evolution_engine'", "free_local", "verified", "299"),
    ToolRecord("skill_scout_forge", "SPDX license check + modular Flutter feature blueprint generator", "python", "{name,license,source}", "json", "android,linux", ".md,.dart", "read_only", "python3", "python3 tool/skill_scout_forge.py", "free_local", "verified", "1.0"),
    ToolRecord("flutter_analyzer", "Fast targeted Dart static analysis (no heavy full build)", "flutter", "{paths}", "text", "android,linux", ".dart", "read_only", "flutter", "flutter analyze --no-pub <paths>", "free_local", "verified", "3.50.1"),
    ToolRecord("autonomous_ecosystem_runner", "Coordinates SQLite plans, :8766 orchestrator DAG, visual diff & learning", "python", "{goal,agentUrl,dryRun}", "json", "android,linux", "*", "canvas_edit", "python3", "python3 tool/autonomous_ecosystem_runner.py --goal <goal>", "free_local", "verified", "1.0"),
    ToolRecord("preference_memory", "5-bucket SQLite + FTS5 personal design memory & model perf store", "python", "{category,prefKey,fts}", "json", "android,linux", "*", "read_only", "sqlite3", "python3 tool/preference_memory.py --list", "free_local", "verified", "1.0"),
    ToolRecord("browser_observer", "Opt-in supported-site dwell & intentional vs accidental selection classifier", "python", "{optIn,domain,dwellMs}", "json", "android,linux", "runtime", "read_only", "sqlite3", "python3 tool/browser_observer.py", "free_local", "verified", "1.0"),
    ToolRecord("curiosity_engine", "Curiosity scoring, deduplicated design questions & voice reply store", "python", "{dedupeKey,reply,byVoice}", "json", "android,linux", "*", "read_only", "sqlite3", "python3 tool/curiosity_engine.py", "free_local", "verified", "1.0"),
    ToolRecord("reference_reconstruct", "6-metric quantitative reference-to-design SSIM/edge/color verifier", "python", "{ref,design}", "json", "android,linux", ".png,.jpg", "read_only", "Pillow", "python3 tool/reference_reconstruct.py", "free_local", "verified", "1.0"),
    ToolRecord("design_researcher", "10-step authorized design research & blueprint draft workflow", "python", "{featureName,domain,summary}", "json", "android,linux", "*", "read_only", "python3", "python3 tool/design_researcher.py", "free_local", "verified", "1.0"),
    ToolRecord("dataset_exporter", "Reviewed-only curated JSONL + Colab LoRA spec exporter", "python", "{baseModel,loraRank}", "json", "android,linux", ".jsonl", "read_only", "sqlite3", "python3 tool/dataset_exporter.py", "free_local", "verified", "1.0"),
    ToolRecord("local_rag_engine", "Offline-first SQLite FTS5 RAG context synthesizer across Buckets A-C", "python", "{goal,limit}", "json", "android,linux", "*", "read_only", "sqlite3", "python3 tool/local_rag_engine.py --goal <goal>", "free_local", "verified", "1.0"),
    ToolRecord("provider_quota_guard", "Live provider quota DB, OpenCode/OpenRouter fallback & <=10% handoff router", "python", "{ping,task,antigem5h,codex5h}", "json", "android,linux", ".db,.json", "read_only", "sqlite3", "python3 tool/provider_quota_guard.py --ping", "free_local", "verified", "2.0"),
    ToolRecord("resilient_tool_runner", "Self-healing CLI wrapper with auto-diagnosis, retry & SQLite failure ledger", "python", "{cmd,timeout,history}", "json", "android,linux", "*", "read_only", "sqlite3", "python3 tool/resilient_tool_runner.py --cmd <cmd>", "free_local", "verified", "1.0"),
    ToolRecord("quota_handoff_daemon", "Zero-token session checkpoint saver & Termux <=10% / >=50% wakeup daemon", "python", "{save,load,status,watch}", "json", "android,linux", ".json", "read_only", "python3", "python3 tool/quota_handoff_daemon.py --status", "free_local", "verified", "1.0"),
    ToolRecord("model_quota_prober", "Multi-model capability, vision & rate-limit prober into SQLite", "python", "{probe}", "json", "android,linux", ".db", "read_only", "sqlite3", "python3 tool/model_quota_prober.py", "free_local", "verified", "1.0"),
]


def _init_table(conn: sqlite3.Connection) -> None:
    conn.execute(
        """
        CREATE TABLE IF NOT EXISTS tool_registry (
            name TEXT PRIMARY KEY,
            description TEXT,
            category TEXT,
            input_schema TEXT,
            output_schema TEXT,
            supported_os TEXT,
            file_types TEXT,
            permissions TEXT,
            dependencies TEXT,
            execution_method TEXT,
            cost_tier TEXT,
            test_status TEXT,
            version TEXT,
            approved INTEGER DEFAULT 0,
            updated_at REAL
        )
        """
    )


def sync_registry() -> dict:
    DB_PATH.parent.mkdir(parents=True, exist_ok=True)
    now = time.time()
    with sqlite3.connect(DB_PATH) as conn:
        _init_table(conn)
        for t in BUILTIN_TOOLS:
            conn.execute(
                """
                INSERT INTO tool_registry VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                ON CONFLICT(name) DO UPDATE SET
                    description=excluded.description,
                    category=excluded.category,
                    test_status=excluded.test_status,
                    version=excluded.version,
                    updated_at=excluded.updated_at
                """,
                (*asdict(t).values(), now),
            )
        count = conn.execute("SELECT COUNT(*) FROM tool_registry").fetchone()[0]
    return {"ok": True, "registered": count}


def register_sandboxed_tool(record: ToolRecord, *, owner_approved: bool = False) -> dict:
    if record.permissions == "privileged" and not owner_approved:
        record.approved = 0
        record.test_status = "pending_approval"
    with sqlite3.connect(DB_PATH) as conn:
        _init_table(conn)
        conn.execute(
            "INSERT OR REPLACE INTO tool_registry VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)",
            (*asdict(record).values(), time.time()),
        )
    return {"ok": True, "tool": record.name, "approved": bool(record.approved), "status": record.test_status}


def search_tools(query: str = "") -> list[dict]:
    sync_registry()
    q = f"%{query.strip().lower()}%"
    with sqlite3.connect(DB_PATH) as conn:
        conn.row_factory = sqlite3.Row
        rows = conn.execute(
            "SELECT * FROM tool_registry WHERE lower(name) LIKE ? OR lower(description) LIKE ? OR lower(category) LIKE ? ORDER BY approved DESC, name ASC",
            (q, q, q),
        ).fetchall()
    return [dict(r) for r in rows]


def main() -> int:
    ap = argparse.ArgumentParser(description="Schema-validated Tool Registry")
    ap.add_argument("--sync", action="store_true")
    ap.add_argument("--search", default="")
    args = ap.parse_args()
    if args.sync:
        print(json.dumps(sync_registry(), indent=2))
        return 0
    print(json.dumps({"ok": True, "tools": search_tools(args.search)}, indent=2))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
