#!/usr/bin/env python3
"""Self-Learning Studio Tool Telemetry, Slider/Zoom Experiments & Code Rationale DB.

Extends `.antigem/repo_knowledge.db` with three persistent learning tables:
  1. `tool_usage_telemetry` — tracks tool taps, hop friction, scroll/clip issues,
     and adaptive ordering priority (`get_recommended_tool_order`).
  2. `slider_value_experiments` — logs every programmatic/AI slider or zoom change
     (`prev -> new`), before/after contrast & overlap deltas, visual verdict,
     and `why_reason`, computing safe optimal ranges (`best_value_bounds`).
  3. `code_rationale_links` — maps why/where Studio tools, controllers, and
     sliders live and their verified side-effects.
"""
from __future__ import annotations

import json
import sqlite3
import time
from pathlib import Path
from typing import Any

REPO_ROOT = Path(__file__).resolve().parent.parent
DB_PATH = REPO_ROOT / ".antigem" / "repo_knowledge.db"

CORE_RATIONALES: list[tuple[str, str, str, str, str]] = [
    ("contextual_bar_order", "lib/studio_editor/features/canva_shell/canva_contextual_bar.dart", "CanvaContextualActionBar", "Top horizontal action bar for selected widget tools; adaptive priority puts frequent tools first so horizontal scrolling is minimal.", "Improves tool reachability; excess pills trigger horizontal scroll clipping."),
    ("canvas_zoom", "lib/studio_editor/features/spatial_stage/canvas_coordinate_mapper.dart", "CanvasCoordinateMapper", "Controls viewport zoomScale (0.30..4.0) with centered transform; studio safe range is 0.72..1.25.", "Too low (<0.65) shrinks text below readable height; >1.35 clips card edges off 360dp width."),
    ("cursor_card_height", "lib/studio_editor/features/multi_cursor_stage/multi_cursor_stage_overlay.dart", "_SingleBotCursorView", "Uses Align + Row(MainAxisSize.min) + maxHeight clamp (42..120dp) so AI cursor cards never stretch full viewport height.", "Prevents black box occlusion over edited cards."),
    ("live_ui_schema", "lib/studio_editor/features/runtime_ui_schema/live_ui_schema_engine.dart", "LiveUiSchemaEngine", "Applies runtime JSON patches to top bar, rail, drag bar, omnibar, and Schema Dock without waiting 3-5m for APK rebuilds.", "Instant mobile toolbar tweaks; persisted at BADGYM_ASSETS_INBOX/live_ui_schema.json."),
    ("noca_controllers", "tool/noca_mobile_controllers.py", "serve_all_controllers", "Separates NOCA computer (:8000), browser (:8001), and terminal (:8002) actions safely across Android/Termux.", "Enables screen observation, Lottie JSON fetch validation, and hot-reload FIFO control."),
    ("learned_guards", "lib/studio_editor/features/orchestrator/learned_guard_registry.dart", "LearnedGuardRegistry", "Evaluates WCAG contrast >=4.5:1 and sibling overlap <=0.25 locally at 0 API tokens before committing canvas mutations.", "Blocks layout regressions offline on device."),
]


def ensure_learning_tables(conn: sqlite3.Connection) -> None:
    conn.executescript(
        """
        CREATE TABLE IF NOT EXISTS tool_usage_telemetry (
            tool_id TEXT PRIMARY KEY,
            surface TEXT NOT NULL DEFAULT 'contextual_bar',
            use_count INTEGER NOT NULL DEFAULT 0,
            avg_hops REAL NOT NULL DEFAULT 1.0,
            scroll_clip_count INTEGER NOT NULL DEFAULT 0,
            priority_score REAL NOT NULL DEFAULT 0.0,
            last_used_at REAL NOT NULL DEFAULT 0.0
        );

        CREATE TABLE IF NOT EXISTS slider_value_experiments (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            element_id TEXT NOT NULL,
            param_name TEXT NOT NULL,
            prev_val REAL NOT NULL,
            new_val REAL NOT NULL,
            contrast_before REAL NOT NULL DEFAULT 0.0,
            contrast_after REAL NOT NULL DEFAULT 0.0,
            overlaps_before INTEGER NOT NULL DEFAULT 0,
            overlaps_after INTEGER NOT NULL DEFAULT 0,
            zoom_scale REAL NOT NULL DEFAULT 1.0,
            verdict TEXT NOT NULL,
            why_reason TEXT NOT NULL,
            model_id TEXT NOT NULL DEFAULT 'local',
            created_at REAL NOT NULL
        );

        CREATE TABLE IF NOT EXISTS code_rationale_links (
            topic TEXT PRIMARY KEY,
            file_path TEXT NOT NULL,
            symbol TEXT NOT NULL,
            why_written TEXT NOT NULL,
            effects_summary TEXT NOT NULL,
            updated_at REAL NOT NULL
        );
        """
    )


def seed_rationales() -> dict[str, Any]:
    DB_PATH.parent.mkdir(parents=True, exist_ok=True)
    now = time.time()
    with sqlite3.connect(DB_PATH) as conn:
        ensure_learning_tables(conn)
        for topic, fpath, sym, why, eff in CORE_RATIONALES:
            conn.execute(
                """
                INSERT INTO code_rationale_links(topic, file_path, symbol, why_written, effects_summary, updated_at)
                VALUES (?, ?, ?, ?, ?, ?)
                ON CONFLICT(topic) DO UPDATE SET
                    file_path=excluded.file_path,
                    symbol=excluded.symbol,
                    why_written=excluded.why_written,
                    effects_summary=excluded.effects_summary,
                    updated_at=excluded.updated_at
                """,
                (topic, fpath, sym, why, eff, now),
            )
        count = conn.execute("SELECT COUNT(*) FROM code_rationale_links").fetchone()[0]
        conn.commit()
    return {"ok": True, "rationales": count}


def record_tool_usage(
    *,
    tool_id: str,
    surface: str = "contextual_bar",
    hops: int = 1,
    scroll_clip: bool = False,
    count_delta: int = 1,
) -> dict[str, Any]:
    clean_id = (tool_id or "").strip()
    if not clean_id:
        return {"ok": False, "error": "tool_id required"}
    DB_PATH.parent.mkdir(parents=True, exist_ok=True)
    now = time.time()
    with sqlite3.connect(DB_PATH) as conn:
        ensure_learning_tables(conn)
        row = conn.execute(
            "SELECT use_count, avg_hops, scroll_clip_count FROM tool_usage_telemetry WHERE tool_id = ?",
            (clean_id,),
        ).fetchone()
        if row:
            prev_use, prev_hops, prev_clips = int(row[0]), float(row[1]), int(row[2])
            new_use = prev_use + max(1, count_delta)
            new_hops = ((prev_hops * prev_use) + hops) / max(1, new_use)
            new_clips = prev_clips + (1 if scroll_clip else 0)
        else:
            new_use = max(1, count_delta)
            new_hops = float(max(1, hops))
            new_clips = 1 if scroll_clip else 0
        # Higher priority score promotes frequently used + high-hop tools earlier in horizontal rail
        priority = round(new_use * 2.5 + max(0.0, new_hops - 1.0) * 3.0 + new_clips * 4.0, 2)
        conn.execute(
            """
            INSERT INTO tool_usage_telemetry(tool_id, surface, use_count, avg_hops, scroll_clip_count, priority_score, last_used_at)
            VALUES (?, ?, ?, ?, ?, ?, ?)
            ON CONFLICT(tool_id) DO UPDATE SET
                surface=excluded.surface,
                use_count=excluded.use_count,
                avg_hops=excluded.avg_hops,
                scroll_clip_count=excluded.scroll_clip_count,
                priority_score=excluded.priority_score,
                last_used_at=excluded.last_used_at
            """,
            (clean_id, surface, new_use, round(new_hops, 2), new_clips, priority, now),
        )
        conn.commit()
    return {"ok": True, "toolId": clean_id, "useCount": new_use, "priorityScore": priority}


def get_recommended_tool_order(surface: str | None = None, limit: int = 24) -> list[dict[str, Any]]:
    if not DB_PATH.exists():
        return []
    with sqlite3.connect(DB_PATH) as conn:
        ensure_learning_tables(conn)
        conn.row_factory = sqlite3.Row
        if surface:
            rows = conn.execute(
                "SELECT * FROM tool_usage_telemetry WHERE surface = ? ORDER BY priority_score DESC, use_count DESC LIMIT ?",
                (surface, limit),
            ).fetchall()
        else:
            rows = conn.execute(
                "SELECT * FROM tool_usage_telemetry ORDER BY priority_score DESC, use_count DESC LIMIT ?",
                (limit,),
            ).fetchall()
        return [dict(r) for r in rows]


def record_value_experiment(
    *,
    element_id: str,
    param_name: str,
    prev_val: float,
    new_val: float,
    contrast_before: float = 0.0,
    contrast_after: float = 0.0,
    overlaps_before: int = 0,
    overlaps_after: int = 0,
    zoom_scale: float = 1.0,
    verdict: str = "pass",
    why_reason: str = "",
    model_id: str = "local",
) -> dict[str, Any]:
    DB_PATH.parent.mkdir(parents=True, exist_ok=True)
    now = time.time()
    with sqlite3.connect(DB_PATH) as conn:
        ensure_learning_tables(conn)
        cur = conn.execute(
            """
            INSERT INTO slider_value_experiments
            (element_id, param_name, prev_val, new_val, contrast_before, contrast_after, overlaps_before, overlaps_after, zoom_scale, verdict, why_reason, model_id, created_at)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            """,
            (
                element_id, param_name, float(prev_val), float(new_val),
                float(contrast_before), float(contrast_after),
                int(overlaps_before), int(overlaps_after), float(zoom_scale),
                verdict, why_reason[:300], model_id, now,
            ),
        )
        conn.commit()
    return {"ok": True, "experimentId": cur.lastrowid, "verdict": verdict}


def best_value_bounds(param_name: str | None = None) -> dict[str, Any]:
    if not DB_PATH.exists():
        return {"ok": True, "bounds": {}}
    with sqlite3.connect(DB_PATH) as conn:
        ensure_learning_tables(conn)
        conn.row_factory = sqlite3.Row
        q = "SELECT param_name, MIN(new_val) AS min_safe, MAX(new_val) AS max_safe, AVG(new_val) AS avg_best, COUNT(*) AS wins FROM slider_value_experiments WHERE verdict IN ('pass','improved')"
        args: tuple[Any, ...] = ()
        if param_name:
            q += " AND param_name = ?"
            args = (param_name,)
        q += " GROUP BY param_name"
        rows = [dict(r) for r in conn.execute(q, args).fetchall()]
        rationales = [dict(r) for r in conn.execute("SELECT topic, file_path, symbol, why_written, effects_summary FROM code_rationale_links").fetchall()]
    return {"ok": True, "bounds": {r["param_name"]: r for r in rows}, "rationales": rationales}


def query_learning_summary() -> dict[str, Any]:
    seed_rationales()
    tools = get_recommended_tool_order(limit=16)
    bounds = best_value_bounds()
    return {
        "ok": True,
        "recommendedTools": tools,
        "orderedToolIds": [t["tool_id"] for t in tools],
        "bounds": bounds.get("bounds", {}),
        "rationales": bounds.get("rationales", []),
    }


def main() -> int:
    print(json.dumps(query_learning_summary(), indent=2))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
