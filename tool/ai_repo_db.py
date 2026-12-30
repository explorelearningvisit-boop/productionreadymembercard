#!/usr/bin/env python3
"""SQLite Knowledge Graph & Cross-File Impact Indexer for BAD GYM.

Indexes every Dart, Kotlin, Python, YAML, and Asset file into `.antigem/repo_knowledge.db`
and writes a compact JSON mirror (`docs/AI_SYMBOL_MAP.json`) so any AI agent can locate
exact feature folders, files, symbols, ValueKeys, assets, and cross-file impact edges
without reading massive monolithic files.
"""

from __future__ import annotations

import argparse
import json
import os
import re
import sqlite3
import subprocess
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
DB_PATH = ROOT / ".antigem" / "repo_knowledge.db"
JSON_OUT = ROOT / "docs" / "AI_SYMBOL_MAP.json"

CODE_DIRS = ["lib", "test", "tool", "android/app/src", "runner_hud_android/app/src"]
EXTS = {".dart", ".kt", ".py", ".sh", ".yaml", ".yml", ".md"}
ASSET_EXTS = {".png", ".jpg", ".jpeg", ".webp", ".svg", ".json", ".riv", ".ttf"}


def classify_feature(rel: str) -> str:
    low = rel.lower()
    if "canva_shell" in low or "canva_studio_bar" in low:
        return "canva_shell"
    if "layers_position" in low or "layers" in low:
        return "layers_position"
    if "uploads_assets" in low or "asset" in low or "gallery" in low or "inbox" in low:
        return "uploads_assets"
    if "image_studio" in low or "image_fx" in low or "cutout" in low or "mlkit" in low:
        return "image_editing"
    if "motion" in low or "3d" in low or "menu_presets" in low:
        return "motion_3d"
    if "copilot" in low or "collab" in low or "bridge" in low or "stitch" in low or "harness" in low or "agent_runtime" in low:
        return "ai_copilot"
    if "runner_hud" in low or "monitoring" in low or "codespace" in low:
        return "cloud_workstation"
    if "studio_editor" in low:
        return "studio_core"
    if "screens/" in low or "widgets/" in low:
        return "dashboard_ui"
    if "theme" in low or "shade_catalog" in low or "poster_theme" in low:
        return "themes_visuals"
    if rel.startswith("test/"):
        return "tests"
    if rel.startswith("tool/"):
        return "tooling_ci"
    if rel.startswith("android/"):
        return "android_native"
    return "general"


def classify_asset(rel: str) -> str:
    low = rel.lower()
    if "cutout" in low or "nobg" in low:
        return "cutout_png"
    if "background" in low or "_bg" in low or "bg_" in low:
        return "background"
    if "shared_vault" in low or "inbox" in low:
        return "shared_vault"
    if low.endswith(".svg"):
        return "vector_svg"
    if low.endswith(".riv"):
        return "rive_anim"
    if low.endswith(".json"):
        return "lottie_or_spec"
    return "graphic_asset"


def init_db(conn: sqlite3.Connection) -> None:
    conn.executescript(
        """
        DROP TABLE IF EXISTS files;
        DROP TABLE IF EXISTS symbols;
        DROP TABLE IF EXISTS impact_edges;
        DROP TABLE IF EXISTS value_keys;
        DROP TABLE IF EXISTS assets;
        DROP TABLE IF EXISTS slider_audit;
        DROP TABLE IF EXISTS git_history;

        CREATE TABLE files (
            path TEXT PRIMARY KEY,
            feature_area TEXT NOT NULL,
            ext TEXT NOT NULL,
            line_count INTEGER NOT NULL,
            byte_size INTEGER NOT NULL
        );

        CREATE TABLE symbols (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            kind TEXT NOT NULL,
            file_path TEXT NOT NULL,
            line_no INTEGER NOT NULL,
            signature TEXT NOT NULL
        );

        CREATE TABLE impact_edges (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            source_file TEXT NOT NULL,
            target_file TEXT NOT NULL,
            relation TEXT NOT NULL,
            line_no INTEGER NOT NULL
        );

        CREATE TABLE value_keys (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            key_name TEXT NOT NULL,
            file_path TEXT NOT NULL,
            line_no INTEGER NOT NULL
        );

        CREATE TABLE assets (
            path TEXT PRIMARY KEY,
            category TEXT NOT NULL,
            filename TEXT NOT NULL,
            size_kb REAL NOT NULL
        );

        CREATE TABLE slider_audit (
            prop_name TEXT PRIMARY KEY,
            model_refs INTEGER NOT NULL,
            ctrl_refs INTEGER NOT NULL,
            renderer_refs INTEGER NOT NULL,
            dashboard_refs INTEGER NOT NULL,
            status TEXT NOT NULL
        );

        CREATE TABLE git_history (
            commit_sha TEXT PRIMARY KEY,
            committed_at TEXT NOT NULL,
            summary TEXT NOT NULL,
            files_changed TEXT NOT NULL
        );

        CREATE INDEX idx_sym_name ON symbols(name);
        CREATE INDEX idx_imp_target ON impact_edges(target_file);
        CREATE INDEX idx_imp_source ON impact_edges(source_file);
        CREATE INDEX idx_vkey_name ON value_keys(key_name);
        CREATE INDEX idx_asset_cat ON assets(category);
        CREATE INDEX idx_slider_status ON slider_audit(status);
        """
    )


def _audit_element_override_sliders(conn: sqlite3.Connection) -> dict:
    models_p = ROOT / "lib" / "studio_editor" / "studio_models.dart"
    if not models_p.exists():
        return {"total": 0, "live": 0, "partial": 0, "unwired": 0}
    raw = models_p.read_text(encoding="utf-8", errors="ignore")
    m = re.search(r"class ElementOverride\s*\{(.*?)\n\}", raw, re.S)
    if not m:
        return {"total": 0, "live": 0, "partial": 0, "unwired": 0}
    fields = re.findall(r"\bfinal\s+[\w<>?\s]+?\s+(\w+);", m.group(1))
    ctrl_raw = (ROOT / "lib" / "studio_editor" / "studio_controller.dart").read_text(encoding="utf-8", errors="ignore")
    studio_widgets_raw = (ROOT / "lib" / "studio_editor" / "studio_widgets.dart").read_text(encoding="utf-8", errors="ignore")
    runtime_fx_raw = (ROOT / "lib" / "studio_editor" / "studio_live_fx_renderer.dart").read_text(encoding="utf-8", errors="ignore")
    runtime_renderer_raw = (ROOT / "lib" / "studio_editor" / "studio_runtime_renderer.dart").read_text(encoding="utf-8", errors="ignore")
    img_fx_raw = (ROOT / "lib" / "studio_editor" / "studio_image_fx.dart").read_text(encoding="utf-8", errors="ignore")
    all_render_raw = studio_widgets_raw + runtime_fx_raw + runtime_renderer_raw + img_fx_raw
    dash_text = ""
    for folder in ("lib/screens", "lib/widgets"):
        fp = ROOT / folder
        if fp.exists():
            for df in fp.rglob("*.dart"):
                dash_text += df.read_text(encoding="utf-8", errors="ignore") + "\n"

    rows = []
    counts = {"live": 0, "partial": 0, "unwired": 0}
    for f in fields:
        if f in {"dx", "dy", "hidden", "locked"}:
            status = "LIVE_CORE"
            c_cnt = len(re.findall(rf"\b{re.escape(f)}\b", ctrl_raw))
            r_cnt = len(re.findall(rf"\.{re.escape(f)}\b", studio_widgets_raw + runtime_fx_raw + runtime_renderer_raw))
            d_cnt = len(re.findall(rf"\.{re.escape(f)}\b", dash_text))
            counts["live"] += 1
        else:
            m_cnt = len(re.findall(rf"\b{re.escape(f)}\b", raw))
            c_cnt = len(re.findall(rf"\b{re.escape(f)}\b", ctrl_raw))
            r_cnt = len(re.findall(rf"\.{re.escape(f)}\b", all_render_raw))
            d_cnt = len(re.findall(rf"\.{re.escape(f)}\b", dash_text))
            if r_cnt >= 2 or d_cnt >= 1:
                status = "LIVE_WIRED"
                counts["live"] += 1
            elif r_cnt == 1:
                status = "PARTIAL"
                counts["partial"] += 1
            else:
                status = "UNWIRED"
                counts["unwired"] += 1
        m_cnt = len(re.findall(rf"\b{re.escape(f)}\b", raw))
        rows.append((f, m_cnt, c_cnt, r_cnt, d_cnt, status))
    conn.executemany("INSERT OR REPLACE INTO slider_audit VALUES (?, ?, ?, ?, ?, ?)", rows)
    return {"total": len(rows), **counts}


def _index_git_history(conn: sqlite3.Connection) -> int:
    try:
        out = subprocess.check_output(
            ["git", "log", "-n", "25", "--date=short", "--pretty=format:%h|%ad|%s"],
            cwd=str(ROOT),
            text=True,
            stderr=subprocess.DEVNULL,
        )
    except Exception:
        return 0
    rows = []
    for line in out.splitlines():
        parts = line.split("|", 2)
        if len(parts) != 3:
            continue
        sha, dt, subj = parts
        try:
            files = subprocess.check_output(
                ["git", "show", "--name-only", "--pretty=format:", sha],
                cwd=str(ROOT),
                text=True,
                stderr=subprocess.DEVNULL,
            ).strip().splitlines()
            files_csv = ", ".join([x for x in files if x][:10])
        except Exception:
            files_csv = ""
        rows.append((sha, dt, subj, files_csv))
    conn.executemany("INSERT OR REPLACE INTO git_history VALUES (?, ?, ?, ?)", rows)
    return len(rows)


def build_db() -> dict:
    DB_PATH.parent.mkdir(parents=True, exist_ok=True)
    JSON_OUT.parent.mkdir(parents=True, exist_ok=True)
    conn = sqlite3.connect(DB_PATH)
    init_db(conn)

    sym_rx_dart = re.compile(
        r"^(?:abstract\s+)?(class|enum|mixin|extension)\s+(\w+)|^const\s+(k\w+)|^\s*(?:Future<[^>]+>|List<[^>]+>|Map<[^>]+>|Widget|StudioShape|String\??|bool|int|double|void)\s+(\w+)\("
    )
    sym_rx_kt = re.compile(r"^\s*(?:class|object|data\s+class)\s+(\w+)|^\s*(?:private\s+|override\s+)?fun\s+(\w+)\(")
    sym_rx_py = re.compile(r"^(?:class|def)\s+(\w+)")
    import_rx_dart = re.compile(r"^\s*(?:import|export|part)\s+['\"]([^'\"]+)['\"]")
    key_rx = re.compile(r"ValueKey\(\s*['\"]([^'\"]+)['\"]\s*\)")

    file_rows = []
    sym_rows = []
    edge_rows = []
    vkey_rows = []
    asset_rows = []

    seen_files = set()
    for base in CODE_DIRS:
        base_dir = ROOT / base
        if not base_dir.exists():
            continue
        for p in sorted(base_dir.rglob("*")):
            if not p.is_file() or p.suffix not in EXTS:
                continue
            rel = p.relative_to(ROOT).as_posix()
            if rel in seen_files:
                continue
            seen_files.add(rel)
            raw = p.read_text(encoding="utf-8", errors="ignore")
            lines = raw.splitlines()
            area = classify_feature(rel)
            file_rows.append((rel, area, p.suffix, len(lines), p.stat().st_size))

            for idx, line in enumerate(lines, 1):
                if p.suffix == ".dart":
                    m = sym_rx_dart.match(line)
                    if m:
                        kind = m.group(1) or ("const" if m.group(3) else "fn")
                        name = m.group(2) or m.group(3) or m.group(4)
                        if name:
                            sym_rows.append((name, kind, rel, idx, line.strip()[:100]))
                    im = import_rx_dart.match(line)
                    if im:
                        imp = im.group(1)
                        if not imp.startswith("dart:") and not imp.startswith("package:flutter"):
                            resolved = imp
                            if not imp.startswith("package:"):
                                resolved = os.path.normpath(
                                    (p.parent / imp).as_posix()
                                )
                                try:
                                    resolved = Path(resolved).relative_to(ROOT).as_posix()
                                except Exception:
                                    pass
                            edge_rows.append((rel, resolved, "import", idx))
                    for km in key_rx.finditer(line):
                        vkey_rows.append((km.group(1), rel, idx))
                elif p.suffix == ".kt":
                    m = sym_rx_kt.match(line)
                    if m:
                        name = m.group(1) or m.group(2)
                        kind = "class" if m.group(1) else "fun"
                        if name:
                            sym_rows.append((name, kind, rel, idx, line.strip()[:100]))
                elif p.suffix == ".py":
                    m = sym_rx_py.match(line)
                    if m:
                        sym_rows.append((m.group(1), "py", rel, idx, line.strip()[:100]))

    assets_dir = ROOT / "assets"
    if assets_dir.exists():
        for p in sorted(assets_dir.rglob("*")):
            if p.is_file() and p.suffix.lower() in ASSET_EXTS:
                rel = p.relative_to(ROOT).as_posix()
                asset_rows.append((rel, classify_asset(rel), p.name, round(p.stat().st_size / 1024.0, 1)))

    conn.executemany("INSERT INTO files VALUES (?, ?, ?, ?, ?)", file_rows)
    conn.executemany("INSERT INTO symbols(name, kind, file_path, line_no, signature) VALUES (?, ?, ?, ?, ?)", sym_rows)
    conn.executemany("INSERT INTO impact_edges(source_file, target_file, relation, line_no) VALUES (?, ?, ?, ?)", edge_rows)
    conn.executemany("INSERT INTO value_keys(key_name, file_path, line_no) VALUES (?, ?, ?)", vkey_rows)
    conn.executemany("INSERT INTO assets VALUES (?, ?, ?, ?)", asset_rows)
    audit_stats = _audit_element_override_sliders(conn)
    git_cnt = _index_git_history(conn)
    conn.commit()

    # Build compact GitHub JSON summary per feature area
    cur = conn.cursor()
    areas = {}
    for area, cnt, total_lines in cur.execute(
        "SELECT feature_area, COUNT(*), SUM(line_count) FROM files GROUP BY feature_area ORDER BY SUM(line_count) DESC"
    ):
        top_files = [
            {"path": r[0], "lines": r[1]}
            for r in cur.execute(
                "SELECT path, line_count FROM files WHERE feature_area=? ORDER BY line_count DESC LIMIT 8",
                (area,),
            )
        ]
        areas[area] = {"files_count": cnt, "total_lines": total_lines, "top_files": top_files}

    unwired_list = [
        r[0]
        for r in cur.execute("SELECT prop_name FROM slider_audit WHERE status='UNWIRED' ORDER BY prop_name")
    ]
    partial_list = [
        r[0]
        for r in cur.execute("SELECT prop_name FROM slider_audit WHERE status='PARTIAL' ORDER BY prop_name")
    ]
    summary = {
        "generated_at_epoch": int(time.time()),
        "files_indexed": len(file_rows),
        "symbols_indexed": len(sym_rows),
        "impact_edges_indexed": len(edge_rows),
        "value_keys_indexed": len(vkey_rows),
        "assets_indexed": len(asset_rows),
        "git_commits_indexed": git_cnt,
        "slider_audit": {**audit_stats, "unwired": unwired_list, "partial": partial_list},
        "feature_areas": areas,
    }
    JSON_OUT.write_text(json.dumps(summary, indent=2) + "\n", encoding="utf-8")
    conn.close()
    return summary


def query_term(term: str) -> None:
    if not DB_PATH.exists():
        build_db()
    conn = sqlite3.connect(DB_PATH)
    like = f"%{term}%"
    print(f"=== FILES matching '{term}' ===")
    for r in conn.execute(
        "SELECT path, feature_area, line_count FROM files WHERE path LIKE ? OR feature_area LIKE ? ORDER BY line_count ASC LIMIT 12",
        (like, like),
    ):
        print(f"  [{r[1]}] {r[0]} ({r[2]} lines)")

    print(f"=== SYMBOLS matching '{term}' ===")
    for r in conn.execute(
        "SELECT file_path, line_no, kind, name FROM symbols WHERE name LIKE ? ORDER BY file_path, line_no LIMIT 20",
        (like,),
    ):
        print(f"  {r[0]}:{r[1]} [{r[2]}] {r[3]}")

    print(f"=== VALUE KEYS matching '{term}' ===")
    for r in conn.execute(
        "SELECT key_name, file_path, line_no FROM value_keys WHERE key_name LIKE ? LIMIT 15",
        (like,),
    ):
        print(f"  '{r[0]}' -> {r[1]}:{r[2]}")
    conn.close()


def query_impact(target: str) -> None:
    if not DB_PATH.exists():
        build_db()
    conn = sqlite3.connect(DB_PATH)
    like = f"%{target}%"
    print(f"=== OUTGOING IMPORTS of '{target}' ===")
    for r in conn.execute(
        "SELECT source_file, line_no, target_file FROM impact_edges WHERE source_file LIKE ? LIMIT 25",
        (like,),
    ):
        print(f"  {r[0]}:{r[1]} -> {r[2]}")

    print(f"=== INCOMING CALLERS / AFFECTED FILES of '{target}' ===")
    for r in conn.execute(
        "SELECT source_file, line_no, target_file FROM impact_edges WHERE target_file LIKE ? ORDER BY source_file LIMIT 30",
        (like,),
    ):
        print(f"  {r[0]}:{r[1]} depends on {r[2]}")
    conn.close()


def query_assets(term: str) -> None:
    if not DB_PATH.exists():
        build_db()
    conn = sqlite3.connect(DB_PATH)
    like = f"%{term}%"
    for r in conn.execute(
        "SELECT category, path, size_kb FROM assets WHERE path LIKE ? OR category LIKE ? LIMIT 30",
        (like, like),
    ):
        print(f"  [{r[0]}] {r[1]} ({r[2]} KB)")
    conn.close()


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--build", action="store_true")
    ap.add_argument("--query", help="Search files, symbols, and ValueKeys")
    ap.add_argument("--impact", help="Show cross-file dependency / blast radius")
    ap.add_argument("--asset", help="Search categorized assets & cutouts")
    args = ap.parse_args()

    if args.build or (not args.query and not args.impact and not args.asset):
        s = build_db()
        print(json.dumps(s, indent=2))
    if args.query:
        query_term(args.query)
    if args.impact:
        query_impact(args.impact)
    if args.asset:
        query_assets(args.asset)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
