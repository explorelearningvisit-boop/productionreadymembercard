#!/usr/bin/env python3
"""SQLite Knowledge Graph & Cross-File Impact Indexer for BAD GYM.

Indexes every Dart, Kotlin, Python, YAML, and Asset file into `.antigem/repo_knowledge.db`
and writes a compact JSON mirror (`docs/AI_SYMBOL_MAP.json`) so any AI agent can locate
exact feature folders, files, symbols, ValueKeys, assets, and cross-file impact edges
without reading massive monolithic files.
"""

from __future__ import annotations

import argparse
from collections import Counter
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
        DROP TABLE IF EXISTS assets_detailed;
        DROP TABLE IF EXISTS owner_memory_timeline;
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

        CREATE TABLE assets_detailed (
            path TEXT PRIMARY KEY,
            category TEXT NOT NULL,
            filename TEXT NOT NULL,
            size_kb REAL NOT NULL,
            used_in_elements TEXT NOT NULL,
            ui_purpose TEXT NOT NULL
        );

        CREATE TABLE owner_memory_timeline (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            topic TEXT NOT NULL,
            recorded_at TEXT NOT NULL,
            normalized_rule TEXT NOT NULL,
            liked_pattern TEXT NOT NULL,
            avoided_pattern TEXT NOT NULL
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

        CREATE TABLE IF NOT EXISTS learned_procedures (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            goal_norm TEXT NOT NULL,
            goal_raw TEXT NOT NULL,
            tool_chain TEXT NOT NULL,
            plan_json TEXT NOT NULL,
            success_count INTEGER NOT NULL DEFAULT 0,
            failure_count INTEGER NOT NULL DEFAULT 0,
            avg_duration_ms INTEGER NOT NULL DEFAULT 0,
            last_note TEXT NOT NULL DEFAULT '',
            updated_at REAL NOT NULL
        );

        CREATE INDEX idx_sym_name ON symbols(name);
        CREATE INDEX idx_imp_target ON impact_edges(target_file);
        CREATE INDEX idx_imp_source ON impact_edges(source_file);
        CREATE INDEX idx_vkey_name ON value_keys(key_name);
        CREATE INDEX idx_asset_cat ON assets(category);
        CREATE INDEX idx_asset_det_cat ON assets_detailed(category);
        CREATE INDEX idx_asset_det_elem ON assets_detailed(used_in_elements);
        CREATE INDEX idx_memory_topic ON owner_memory_timeline(topic);
        CREATE INDEX idx_slider_status ON slider_audit(status);
        """
    )
    try:
        import preference_memory as _pm
        _pm.ensure_living_buckets(conn)
    except Exception:
        pass


def _audit_element_override_sliders(
    conn: sqlite3.Connection,
    lib_texts: dict[str, str] | None = None,
) -> dict:
    def _read_lib(rel: str) -> str:
        if lib_texts is not None and rel in lib_texts:
            return lib_texts[rel]
        p = ROOT / rel
        return p.read_text(encoding="utf-8", errors="ignore") if p.exists() else ""

    raw = _read_lib("lib/studio_editor/studio_models.dart")
    if not raw:
        return {"total": 0, "live": 0, "partial": 0, "unwired": 0}
    m = re.search(r"class ElementOverride\s*\{(.*?)\n\}", raw, re.S)
    if not m:
        return {"total": 0, "live": 0, "partial": 0, "unwired": 0}
    fields = re.findall(r"\bfinal\s+[\w<>?\s]+?\s+(\w+);", m.group(1))
    ctrl_raw = _read_lib("lib/studio_editor/studio_controller.dart")
    studio_widgets_raw = _read_lib("lib/studio_editor/studio_widgets.dart")
    runtime_fx_raw = _read_lib("lib/studio_editor/studio_live_fx_renderer.dart")
    runtime_renderer_raw = _read_lib("lib/studio_editor/studio_runtime_renderer.dart")
    img_fx_raw = _read_lib("lib/studio_editor/studio_image_fx.dart")

    if lib_texts is not None:
        dash_text = "\n".join(
            txt for rel, txt in lib_texts.items() if rel.startswith(("lib/screens/", "lib/widgets/"))
        )
    else:
        dash_parts = []
        for folder in ("lib/screens", "lib/widgets"):
            fp = ROOT / folder
            if fp.exists():
                for df in fp.rglob("*.dart"):
                    dash_parts.append(df.read_text(encoding="utf-8", errors="ignore"))
        dash_text = "\n".join(dash_parts)

    word_rx = re.compile(r"\b(\w+)\b")
    dot_rx = re.compile(r"\.(\w+)\b")
    m_counts = Counter(word_rx.findall(raw))
    c_counts = Counter(word_rx.findall(ctrl_raw))
    core_render_counts = Counter(dot_rx.findall(studio_widgets_raw + runtime_fx_raw + runtime_renderer_raw))
    all_render_counts = core_render_counts + Counter(dot_rx.findall(img_fx_raw + ctrl_raw))
    d_counts = Counter(dot_rx.findall(dash_text))

    rows = []
    counts = {"live": 0, "partial": 0, "unwired": 0}
    for f in fields:
        m_cnt = m_counts[f]
        c_cnt = c_counts[f]
        d_cnt = d_counts[f]
        if f in {"dx", "dy", "hidden", "locked"}:
            status = "LIVE_CORE"
            r_cnt = core_render_counts[f]
            counts["live"] += 1
        else:
            r_cnt = all_render_counts[f]
            if r_cnt >= 2 or d_cnt >= 1:
                status = "LIVE_WIRED"
                counts["live"] += 1
            elif r_cnt == 1:
                status = "PARTIAL"
                counts["partial"] += 1
            else:
                status = "UNWIRED"
                counts["unwired"] += 1
        rows.append((f, m_cnt, c_cnt, r_cnt, d_cnt, status))
    conn.executemany("INSERT OR REPLACE INTO slider_audit VALUES (?, ?, ?, ?, ?, ?)", rows)
    return {"total": len(rows), **counts}


def _index_git_history(conn: sqlite3.Connection) -> int:
    try:
        out = subprocess.check_output(
            [
                "git",
                "log",
                "-n",
                "25",
                "--name-only",
                "--date=short",
                "--pretty=format:COMMIT|%h|%ad|%s",
            ],
            cwd=str(ROOT),
            text=True,
            stderr=subprocess.DEVNULL,
        )
    except Exception:
        return 0
    rows = []
    cur_sha = cur_dt = cur_subj = None
    cur_files: list[str] = []
    for line in out.splitlines():
        if line.startswith("COMMIT|"):
            if cur_sha is not None:
                rows.append((cur_sha, cur_dt, cur_subj, ", ".join(cur_files[:10])))
            parts = line.split("|", 3)
            if len(parts) == 4:
                _, cur_sha, cur_dt, cur_subj = parts
                cur_files = []
            else:
                cur_sha = None
        elif cur_sha is not None and line.strip():
            cur_files.append(line.strip())
    if cur_sha is not None:
        rows.append((cur_sha, cur_dt, cur_subj, ", ".join(cur_files[:10])))
    conn.executemany("INSERT OR REPLACE INTO git_history VALUES (?, ?, ?, ?)", rows)
    return len(rows)


_UI_ELEMENT_TOKENS = (
    "PassFrame:Gloss",
    "PassFrame",
    "CheckIn:Art",
    "CheckIn",
    "Freeze:Art",
    "Freeze",
    "Hero:Art",
    "Attend:Art",
    "Attend",
    "Attendance",
    "Workout:Art",
    "Workout",
    "PayKPI:Offer",
    "PayKPI",
    "Pay+Promo",
    "PromoGfx",
    "KPIStats:StageBg",
    "KPIStats",
    "KPI",
    "Portrait:Plate",
    "Portrait:Art",
    "Portrait",
    "Profile",
    "Membership",
    "Progress",
    "Payment",
    "TopActionRow",
    "BellBadge",
    "PlanPill",
    "StatusPill",
    "Spark",
    "Body",
)
_ELEM_TOKEN_RX = re.compile(
    r"(?<![A-Za-z0-9_:])(" + "|".join(re.escape(t) for t in _UI_ELEMENT_TOKENS) + r")(?![A-Za-z0-9_:])"
)
_ASSET_LITERAL_RX = re.compile(r"['\"](assets/[^'\"]+\.(?:png|jpe?g|webp|svg|riv|json))['\"]")


def _scan_design_json_assets(
    json_path: Path,
    source_label: str,
    elem_map: dict[str, set[str]],
    purpose_map: dict[str, list[str]],
) -> None:
    if not json_path.exists():
        return
    try:
        data = json.loads(json_path.read_text(encoding="utf-8", errors="ignore"))
    except Exception:
        return
    if not isinstance(data, dict):
        return

    def _add(asset_p: str, elem: str, note: str) -> None:
        if not isinstance(asset_p, str) or not asset_p.startswith("assets/"):
            return
        elem_map.setdefault(asset_p, set()).add(elem)
        purpose_map.setdefault(asset_p, []).append(note)

    elements = data.get("elements")
    if isinstance(elements, dict):
        for elem_id, cfg in elements.items():
            if not isinstance(cfg, dict):
                continue
            for key in ("bgImageSource", "imageSource", "asset", "src"):
                val = cfg.get(key)
                if isinstance(val, str) and val.startswith("assets/"):
                    _add(val, elem_id, f"{source_label} {key} on {elem_id}")
    for list_key in ("extraImages", "layers", "shapes"):
        items = data.get(list_key)
        if isinstance(items, list):
            for idx, item in enumerate(items):
                if not isinstance(item, dict):
                    continue
                label = str(item.get("id") or item.get("label") or f"{list_key}[{idx}]")
                for key in ("bgImageSource", "imageSource", "source", "asset"):
                    val = item.get(key)
                    if isinstance(val, str) and val.startswith("assets/"):
                        _add(val, label, f"{source_label} {list_key} -> {label}")


def _infer_asset_fallback(rel: str, cat: str) -> tuple[list[str], str]:
    low = rel.lower()
    name = Path(rel).stem.replace("_", " ").strip()
    elems: list[str] = []
    notes: list[str] = []
    if low.startswith("assets/studio_reference_themes/"):
        if "/b51_" in low:
            elems.extend(["Ref51Catalog", "StudioThemes"])
            notes.append(f"Ref-51 Studio theme board ({Path(rel).stem})")
        elif "/ref_kit_" in low:
            elems.extend(["RefKitsPanel", "StudioThemes"])
            pretty = Path(rel).stem.replace("ref_kit_", "").replace("_", " ")
            notes.append(f"Studio reference kit visual: {pretty}")
        elif "shades" in low:
            elems.extend(["ShadeCatalog", "StudioThemes"])
            notes.append(f"Studio shade palette sheet: {name}")
        else:
            elems.extend(["ThemeBoard", "StudioThemes"])
            notes.append(f"Studio reference board: {name}")
        return elems, "; ".join(notes)

    if low.startswith("assets/design_system/"):
        return ["DesignSystem", "StudioTheme"], f"Design system spec: {name}"
    if low.startswith("assets/fonts/") or low.endswith(".ttf"):
        return ["Typography", "DashboardFonts"], f"Bundled font asset: {Path(rel).name}"
    if low == "assets/studio_default_design.json":
        return ["StudioDesignSpec", "PassFrame", "CheckIn"], "Bundled default Studio DESIGN_IR spec"
    if low == "assets/owner_snapshot_spec.json":
        return ["OwnerSnapshotSpec", "CheckIn", "Freeze", "PromoGfx"], "Owner Studio snapshot DESIGN_IR override spec"

    rules = [
        (("pass_frame", "passframe", "top_pass", "gold_plan", "gold_profile", "member_card/"), ["PassFrame"], "Member pass frame/header visual"),
        (("spark",), ["Spark", "PassFrame"], "Spark membership tag shell"),
        (("checkin", "biometric", "fingerprint"), ["CheckIn"], "Daily gym Check-In card artwork"),
        (("freeze", "snowflake", "ice_mountain", "ice_cubes"), ["Freeze"], "Membership Freeze card artwork"),
        (("ashwani", "hero", "portrait", "bodybuilder", "gold_plate", "gold_photo_backplate"), ["Hero:Art", "Portrait"], "Member portrait / hero avatar artwork"),
        (("attend", "sneaker", "calendar", "protinex"), ["Attend:Art", "KPI"], "Attendance KPI tile artwork"),
        (("workout", "dumbbell", "creatine"), ["Workout:Art", "KPI"], "Workout KPI tile artwork"),
        (("torso", "fat_loss", "fatloss", "athlete_female"), ["Body", "KPI"], "Body & physique KPI tile artwork"),
        (("sbi", "upi", "payment", "camel"), ["PayKPI", "Pay+Promo"], "Payment KPI / sponsor strip artwork"),
        (("whey", "protein", "milkshake", "campaign", "banner", "blinkit", "zomato", "amazon", "flipkart", "eggs", "treat", "yogurt", "hydration", "litchi", "beauty"), ["PromoGfx", "Pay+Promo"], "Sponsored offer / nutrition promo artwork"),
        (("owner_reference_batch",), ["OwnerRefBatch", "StudioUploads"], "Owner reference batch image for Studio cutout/overlay"),
        (("shared_vault",), ["SharedVault", "StudioUploads"], "Shared phone vault image synced for Studio tray"),
        (("studio_cutout", "cutout", "nobg"), ["StudioOverlayArt", "CanvasLayer"], "Transparent cutout graphic for Studio canvas"),
    ]
    for keys, e_list, desc in rules:
        if any(k in low for k in keys):
            for e in e_list:
                if e not in elems:
                    elems.append(e)
            if desc not in notes:
                notes.append(desc)
    if not elems:
        elems.append("StudioUploads" if cat in ("cutout_png", "shared_vault") else "DashboardAsset")
        notes.append(f"{cat.replace('_', ' ')}: {name}")
    return elems, "; ".join(notes)


def _build_assets_detailed(
    conn: sqlite3.Connection,
    asset_rows: list[tuple[str, str, str, float]],
    lib_texts: dict[str, str],
) -> list[tuple[str, str, str, float, str, str]]:
    elem_map: dict[str, set[str]] = {}
    purpose_map: dict[str, list[str]] = {}

    def _record(asset_p: str, elems: list[str] | set[str], note: str | None = None) -> None:
        s = elem_map.setdefault(asset_p, set())
        s.update(e for e in elems if e)
        if note:
            lst = purpose_map.setdefault(asset_p, [])
            if note not in lst:
                lst.append(note)

    # 1. Owner asset library catalog (exact purpose + bestFor)
    owner_lib_txt = lib_texts.get("lib/studio_editor/owner_asset_library.dart", "")
    if owner_lib_txt:
        spec_rx = re.compile(
            r"OwnerAssetSpec\(\s*asset:\s*'([^']+)'(.*?)\n\s*\),",
            re.S,
        )
        for m in spec_rx.finditer(owner_lib_txt):
            ap = m.group(1)
            body = m.group(2)
            name_m = re.search(r"name:\s*'([^']+)'", body)
            purp_m = re.search(r"purpose:\s*'([^']+)'", body)
            best_m = re.search(r"bestFor:\s*\[([^\]]+)\]", body)
            best_for = re.findall(r"'([^']+)'", best_m.group(1)) if best_m else []
            note = f"{name_m.group(1)}: {purp_m.group(1)}" if (name_m and purp_m) else (purp_m.group(1) if purp_m else None)
            _record(ap, best_for, note)

    # 2. Ref-51 catalog mappings for assets/studio_reference_themes/
    ref51_txt = lib_texts.get("lib/studio_editor/ref_51_catalog.dart", "")
    if ref51_txt:
        ref_rx = re.compile(
            r"title:\s*'([^']+)'.*?subtitle:\s*'([^']+)'.*?assetPath:\s*'(assets/studio_reference_themes/[^']+)'",
            re.S,
        )
        for m in ref_rx.finditer(ref51_txt):
            title, subtitle, ap = m.group(1), m.group(2), m.group(3)
            _record(ap, ["Ref51Catalog", "StudioThemes"], f"Ref51 '{title}': {subtitle}")

    # 3. Scan all lib/ files for asset references & surrounding widget/element context
    for rel, raw in lib_texts.items():
        if "assets/" not in raw:
            continue
        lines = raw.splitlines()
        is_campaigns = rel == "lib/data/dashboard_campaigns.dart"
        is_models = rel == "lib/studio_editor/studio_models.dart"
        is_store = rel == "lib/widgets/gym_store_discovery.dart"
        is_pass = rel == "lib/widgets/member_pass_widgets.dart"
        is_dash = rel == "lib/screens/member_dashboard_screen.dart"

        for idx, line in enumerate(lines):
            if "assets/" not in line:
                continue
            matches = _ASSET_LITERAL_RX.findall(line)
            if not matches:
                continue
            win = "\n".join(lines[max(0, idx - 14) : min(len(lines), idx + 6)])
            found_elems = set(_ELEM_TOKEN_RX.findall(win))
            if "label: 'Attendance'" in win or "metric-attendance" in win:
                found_elems.update(["Attend:Art", "KPI"])
            if "label: 'Workout'" in win or "metric-workout" in win:
                found_elems.update(["Workout:Art", "KPI"])
            if "label: 'Payment'" in win or "metric-payment" in win:
                found_elems.update(["PayKPI", "KPI"])
            if "label: 'Body'" in win or "metric-body" in win:
                found_elems.update(["Body", "KPI"])
            if "ashwani_hero_cutout" in line or "Portrait:Art" in win:
                found_elems.add("Hero:Art")
            if is_pass and not found_elems:
                found_elems.add("PassFrame")
            if is_campaigns:
                found_elems.add("CampaignBanner")
                if "KPI" in win or "attendance" in win.lower() or "workout" in win.lower() or "payment" in win.lower():
                    found_elems.add("KPI")
            if is_store:
                found_elems.add("GymStore")
            if is_models and "kBundledStudioAssets" in win:
                found_elems.add("StudioAssetTray")
            if is_dash and not found_elems:
                found_elems.add("MemberDashboard")

            short_file = Path(rel).name
            title_m = re.search(r"title:\s*'([^']+)'", win)
            note = (
                f"{short_file}: campaign '{title_m.group(1)}'"
                if (is_campaigns and title_m)
                else f"Referenced in {short_file}"
            )
            for ap in matches:
                _record(ap, found_elems or {"DartAssetRef"}, note)

    # 4. Scan assets/studio_default_design.json (+ owner_snapshot_spec.json)
    _scan_design_json_assets(
        ROOT / "assets" / "studio_default_design.json",
        "studio_default_design.json",
        elem_map,
        purpose_map,
    )
    _scan_design_json_assets(
        ROOT / "assets" / "owner_snapshot_spec.json",
        "owner_snapshot_spec.json",
        elem_map,
        purpose_map,
    )

    priority_order = [
        "PassFrame",
        "PassFrame:Gloss",
        "CheckIn",
        "CheckIn:Art",
        "Freeze",
        "Freeze:Art",
        "Hero:Art",
        "Portrait",
        "Portrait:Plate",
        "Portrait:Art",
        "Attend:Art",
        "Attend",
        "Workout:Art",
        "Workout",
        "PayKPI",
        "Pay+Promo",
        "PromoGfx",
        "KPI",
        "KPIStats",
        "Body",
        "Spark",
    ]
    prio_rank = {k: i for i, k in enumerate(priority_order)}

    detailed_rows: list[tuple[str, str, str, float, str, str]] = []
    for path, cat, fname, size_kb in asset_rows:
        elems = set(elem_map.get(path, set()))
        notes = list(purpose_map.get(path, []))
        fb_elems, fb_note = _infer_asset_fallback(path, cat)
        if not elems:
            elems.update(fb_elems)
        elif path.startswith("assets/studio_reference_themes/"):
            elems.update(fb_elems)
        if not notes:
            notes.append(fb_note)
        elif len(notes) == 1 and notes[0].startswith("Referenced in "):
            notes.append(fb_note)

        ordered_elems = sorted(elems, key=lambda x: (prio_rank.get(x, 999), x))
        used_str = ", ".join(ordered_elems[:8])
        purpose_str = " | ".join(notes)[:240]
        detailed_rows.append((path, cat, fname, size_kb, used_str, purpose_str))

    conn.executemany(
        "INSERT OR REPLACE INTO assets_detailed VALUES (?, ?, ?, ?, ?, ?)",
        detailed_rows,
    )
    return detailed_rows


def _seed_owner_memory_timeline(conn: sqlite3.Connection) -> int:
    rows: list[tuple[str, str, str, str, str]] = []
    now_date = time.strftime("%Y-%m-%d")

    prof_path = ROOT / "docs" / "AI_HARNESS_PROFILE.json"
    if prof_path.exists():
        try:
            prof = json.loads(prof_path.read_text(encoding="utf-8", errors="ignore"))
            prefs = prof.get("owner_preferences", {})
            pref_map = {
                "language": (
                    "Hindi (Devanagari) + beginner-friendly teacher & senior-engineer clarity",
                    "Jargon-only English walls without step-by-step reasoning",
                ),
                "primary_studio_benchmark": (
                    "Canva clean white/pearl panels, #00C4CC->#7D2AE8 CTAs, right rail, #8B3DFF selection handles, Liquid Glass",
                    "40-button dark blocking modals covering upper dashboard cards",
                ),
                "architecture_rule": (
                    "Modular feature folders under lib/studio_editor/features/<feature>/",
                    "Dumping new UI into 28k-line monoliths (studio_widgets.dart / studio_controller.dart)",
                ),
                "device_and_ci_rule": (
                    "Fast local dart format + flutter analyze; full flutter test & APK build on GitHub Actions CI + Shizuku/termux-open",
                    "Running full flutter test or release APK builds on phone CPU",
                ),
                "multi_agent_rule": (
                    "Parallel subagents with non-overlapping feature folders + SQLite repo index",
                    "Overlapping file edits or full-file raw scans",
                ),
            }
            for topic, rule in prefs.items():
                liked, avoided = pref_map.get(
                    topic,
                    (str(rule), "Violating owner harness preference"),
                )
                rows.append((f"pref:{topic}", now_date, str(rule), liked, avoided))

            for inv in prof.get("learned_invariants", []):
                rows.append(
                    (
                        "ui_invariant",
                        now_date,
                        str(inv),
                        "Preserve widget test keys, hit-testing SizedBox.expand(), and clean timer disposal",
                        "Breaking existing ValueKeys, loose 0x0 Stacks, or uncancelled timers",
                    )
                )

            for entry in prof.get("reinforcement_log", [])[-12:]:
                if not isinstance(entry, dict):
                    continue
                note = str(entry.get("note", "")).strip()
                ts = str(entry.get("ts", now_date)).strip()
                kind = str(entry.get("kind", "preference")).strip()
                if note:
                    rows.append(
                        (
                            f"reinforce:{kind}",
                            ts,
                            note,
                            "Canva-first clean trays, live dp inspection, modular split",
                            "Blocking overlays or unverified edits",
                        )
                    )
        except Exception:
            pass

    worklog_path = ROOT / "docs" / "AI_WORK_LOG.md"
    if worklog_path.exists():
        try:
            tail_lines = worklog_path.read_text(encoding="utf-8", errors="ignore").splitlines()[-80:]
            seen_rules: set[str] = set()
            for line in reversed(tail_lines):
                m = re.match(r"^- \[([^\]]+)\]\s*(.+)$", line)
                if not m:
                    continue
                ts = m.group(1).strip()
                body = m.group(2).strip()
                sum_m = re.search(r"summary:\s*([^|]+)", body)
                kind_m = re.search(r"kind:\s*([^|]+)", body)
                summary = sum_m.group(1).strip() if sum_m else body[:160]
                kind = kind_m.group(1).strip() if kind_m else "worklog"
                low = summary.lower()
                if kind == "CI" and "failed: failure" in low and len(seen_rules) >= 2:
                    continue
                if "canva" in low or "liquid glass" in low or "tray" in low:
                    topic = "studio_canva_ux"
                    liked = "Canva-style clean focused tray + Liquid Glass dock + non-blocking bottom properties"
                    avoided = "Opaque multi-row bottom panels obscuring dashboard PassFrame/KPI cards"
                elif "agentruntime" in low or "8766" in low or "badgym" in low:
                    topic = "agent_runtime_and_versioning"
                    liked = "Build-first launcher name (e.g. 279 BADGYM) + loopback AgentRuntime :8766 live inspection"
                    avoided = "Blind edits without live dp rects or ambiguous launcher version badges"
                elif "install_failed_user_restricted" in low or "apk" in low:
                    topic = "device_apk_staging"
                    liked = "Single /sdcard/Download/BADGYM_APP/bad-gym-latest.apk with SHA-256 verification + termux-open"
                    avoided = "Looping pm install retries or uninstalling installed app on MIUI restriction"
                else:
                    topic = f"worklog:{kind.lower()}"
                    liked = "CI-verified widget tests + clean modular feature isolation"
                    avoided = "Unverified claims or local heavy phone builds"
                key = f"{topic}:{summary[:60]}"
                if key in seen_rules:
                    continue
                seen_rules.add(key)
                rows.append((topic, ts, summary[:220], liked, avoided))
                if len(seen_rules) >= 12:
                    break
        except Exception:
            pass

    if rows:
        conn.executemany(
            "INSERT INTO owner_memory_timeline(topic, recorded_at, normalized_rule, liked_pattern, avoided_pattern) VALUES (?, ?, ?, ?, ?)",
            rows,
        )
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
    lib_texts: dict[str, str] = {}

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
            if rel.startswith("lib/"):
                lib_texts[rel] = raw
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
                    sline = line.lstrip()
                    if sline.startswith(("import ", "export ", "part ")):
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
                    if "ValueKey" in line:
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
    detailed_rows = _build_assets_detailed(conn, asset_rows, lib_texts)
    memory_cnt = _seed_owner_memory_timeline(conn)
    audit_stats = _audit_element_override_sliders(conn, lib_texts)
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
    core_ui_tokens = (
        "PassFrame",
        "CheckIn",
        "Freeze",
        "Hero:Art",
        "Attend:Art",
        "Workout:Art",
        "PayKPI",
        "Pay+Promo",
        "PromoGfx",
        "KPI",
        "Body",
        "Spark",
    )
    top_asset_mappings = []
    for path, cat, _fname, _sz, elems, purpose in detailed_rows:
        if any(tok in elems for tok in core_ui_tokens):
            top_asset_mappings.append(
                {
                    "path": path,
                    "category": cat,
                    "used_in_elements": elems,
                    "ui_purpose": purpose,
                }
            )
            if len(top_asset_mappings) >= 25:
                break

    summary = {
        "generated_at_epoch": int(time.time()),
        "files_indexed": len(file_rows),
        "symbols_indexed": len(sym_rows),
        "impact_edges_indexed": len(edge_rows),
        "value_keys_indexed": len(vkey_rows),
        "assets_indexed": len(asset_rows),
        "assets_detailed_indexed": len(detailed_rows),
        "owner_memory_entries": memory_cnt,
        "git_commits_indexed": git_cnt,
        "slider_audit": {**audit_stats, "unwired": unwired_list, "partial": partial_list},
        "top_asset_mappings": top_asset_mappings,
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


def ensure_learned_table(conn: sqlite3.Connection) -> None:
    conn.execute(
        """
        CREATE TABLE IF NOT EXISTS learned_procedures (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            goal_norm TEXT NOT NULL,
            goal_raw TEXT NOT NULL,
            tool_chain TEXT NOT NULL,
            plan_json TEXT NOT NULL,
            success_count INTEGER NOT NULL DEFAULT 0,
            failure_count INTEGER NOT NULL DEFAULT 0,
            avg_duration_ms INTEGER NOT NULL DEFAULT 0,
            last_note TEXT NOT NULL DEFAULT '',
            updated_at REAL NOT NULL
        )
        """
    )


def record_procedure_outcome(
    goal: str,
    *,
    tool_chain: str,
    plan_json: str,
    ok: bool,
    duration_ms: int = 0,
    note: str = "",
) -> dict:
    DB_PATH.parent.mkdir(parents=True, exist_ok=True)
    norm = re.sub(r"\s+", " ", goal.strip().lower())[:180]
    now = time.time()
    with sqlite3.connect(DB_PATH) as conn:
        ensure_learned_table(conn)
        row = conn.execute(
            "SELECT id, success_count, failure_count, avg_duration_ms FROM learned_procedures WHERE goal_norm = ?",
            (norm,),
        ).fetchone()
        if row:
            pid, succ, fail, avg_ms = row
            succ_n = succ + (1 if ok else 0)
            fail_n = fail + (0 if ok else 1)
            total = max(1, succ_n + fail_n)
            new_avg = int(((avg_ms * max(0, total - 1)) + duration_ms) / total)
            conn.execute(
                """
                UPDATE learned_procedures
                SET goal_raw=?, tool_chain=?, plan_json=?, success_count=?, failure_count=?, avg_duration_ms=?, last_note=?, updated_at=?
                WHERE id=?
                """,
                (goal[:240], tool_chain[:240], plan_json[:2000], succ_n, fail_n, new_avg, note[:240], now, pid),
            )
            return {"ok": True, "id": pid, "successCount": succ_n, "failureCount": fail_n, "avgDurationMs": new_avg}
        cur = conn.execute(
            """
            INSERT INTO learned_procedures (goal_norm, goal_raw, tool_chain, plan_json, success_count, failure_count, avg_duration_ms, last_note, updated_at)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
            """,
            (norm, goal[:240], tool_chain[:240], plan_json[:2000], 1 if ok else 0, 0 if ok else 1, duration_ms, note[:240], now),
        )
        return {"ok": True, "id": cur.lastrowid, "successCount": 1 if ok else 0, "failureCount": 0 if ok else 1, "avgDurationMs": duration_ms}


def find_learned_procedures(goal: str, limit: int = 5) -> list[dict]:
    if not DB_PATH.exists():
        return []
    tokens = [t for t in re.findall(r"[a-z0-9_]+", goal.lower()) if len(t) >= 3]
    with sqlite3.connect(DB_PATH) as conn:
        ensure_learned_table(conn)
        conn.row_factory = sqlite3.Row
        rows = conn.execute(
            "SELECT * FROM learned_procedures ORDER BY success_count DESC, updated_at DESC LIMIT 40"
        ).fetchall()
    scored = []
    for r in rows:
        item = dict(r)
        hay = f"{item['goal_norm']} {item['tool_chain']} {item['last_note']}"
        overlap = sum(1 for t in tokens if t in hay)
        if not tokens or overlap > 0:
            score = overlap * 10 + item["success_count"] * 2 - item["failure_count"]
            item["matchScore"] = score
            scored.append(item)
    scored.sort(key=lambda x: x["matchScore"], reverse=True)
    return scored[:limit]


def query_assets(term: str) -> None:
    if not DB_PATH.exists():
        build_db()
    conn = sqlite3.connect(DB_PATH)
    like = f"%{term}%"
    print(f"=== ASSETS matching '{term}' ===")
    for r in conn.execute(
        "SELECT category, path, size_kb FROM assets WHERE path LIKE ? OR category LIKE ? LIMIT 25",
        (like, like),
    ):
        print(f"  [{r[0]}] {r[1]} ({r[2]} KB)")

    print(f"=== ASSETS DETAILED matching '{term}' ===")
    for r in conn.execute(
        "SELECT category, path, size_kb, used_in_elements, ui_purpose FROM assets_detailed "
        "WHERE path LIKE ? OR category LIKE ? OR filename LIKE ? OR used_in_elements LIKE ? OR ui_purpose LIKE ? LIMIT 25",
        (like, like, like, like, like),
    ):
        print(f"  [{r[0]}] {r[1]} ({r[2]} KB) | elements: {r[3]} | purpose: {r[4]}")
    conn.close()


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--build", action="store_true")
    ap.add_argument("--query", help="Search files, symbols, and ValueKeys")
    ap.add_argument("--impact", help="Show cross-file dependency / blast radius")
    ap.add_argument("--asset", help="Search categorized assets & cutouts")
    ap.add_argument("--recall", help="Recall learned successful procedure plans")
    args = ap.parse_args()

    if args.build or (not args.query and not args.impact and not args.asset and not args.recall):
        s = build_db()
        print(json.dumps(s, indent=2))
    if args.query:
        query_term(args.query)
    if args.impact:
        query_impact(args.impact)
    if args.asset:
        query_assets(args.asset)
    if args.recall:
        print(json.dumps({"ok": True, "procedures": find_learned_procedures(args.recall)}, indent=2))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
