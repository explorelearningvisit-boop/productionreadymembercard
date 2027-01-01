#!/usr/bin/env python3
"""Unified SQLite Local Brain & Daily Incremental On-Device Trainer for BAD GYM.

Uses the shared `.antigem/repo_knowledge.db` SQLite database (via `studio_learning_db.DB_PATH`)
to provide sub-5ms zero-token lookups over studio elements, files, vault assets, and
online n-gram action weights, plus bounded self-healing on cache miss and SFT JSONL logging.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import os
import re
import sqlite3
import struct
import sys
import time
from pathlib import Path
from typing import Any

TOOL_DIR = Path(__file__).resolve().parent
if str(TOOL_DIR) not in sys.path:
    sys.path.insert(0, str(TOOL_DIR))

import studio_learning_db as sldb  # noqa: E402

REPO_ROOT = Path(__file__).resolve().parent.parent
DB_PATH: Path = sldb.DB_PATH
SFT_JSONL_PATH: Path = Path.home() / ".antigem" / "datasets" / "badgym_sft_daily.jsonl"

BOUNDED_SCAN_ROOTS: tuple[Path, ...] = (
    REPO_ROOT / "lib" / "studio_editor",
    REPO_ROOT / "assets" / "material_pack" / "inbox" / "PulseVault",
    Path("/sdcard/Download/BADGYM_ASSETS_INBOX/shared_vault"),
)

MAX_SCAN_FILES = 300
MAX_SCAN_SECONDS = 1.5
L2_DECAY = 0.985
WEIGHT_CAP = 5.0
LEARNING_RATE = 0.5

CORE_ELEMENTS: list[tuple[str, str, str, str, str]] = [
    ("PassFrame", "container", "Style", "lib/screens/member_dashboard_screen.dart", "Primary member pass frame glass surface"),
    ("CheckIn", "button", "Style", "lib/screens/member_dashboard_screen.dart", "Check-in action tile and icon surface"),
    ("Freeze", "button", "Style", "lib/screens/member_dashboard_screen.dart", "Freeze preview action tile"),
    ("Pay+Promo", "container", "Style", "lib/screens/member_dashboard_screen.dart", "Payment and promo row container"),
    ("Pay+Promo:Label", "text", "Text", "lib/screens/member_dashboard_screen.dart", "Payment promo text label"),
    ("PayKPI", "card", "Style", "lib/screens/member_dashboard_screen.dart", "Payment KPI stat card"),
    ("Attend", "card", "Style", "lib/screens/member_dashboard_screen.dart", "Attendance KPI stat card"),
    ("Workout", "card", "Style", "lib/screens/member_dashboard_screen.dart", "Workout KPI stat card"),
    ("Body", "card", "Style", "lib/screens/member_dashboard_screen.dart", "Body metrics KPI stat card"),
    ("GoldPlan", "card", "Style", "lib/screens/member_dashboard_screen.dart", "Gold membership plan highlight plate"),
    ("Info:Name", "text", "Text", "lib/screens/member_dashboard_screen.dart", "Member display name text"),
    ("CanvaBar", "toolbar", "Layout", "lib/studio_editor/features/canva_shell/canva_contextual_bar.dart", "Contextual studio top action bar"),
    ("RightRail", "toolbar", "Layout", "lib/studio_editor/features/canva_shell/canva_studio_bar.dart", "Studio right tool navigation rail"),
    ("DragBar", "toolbar", "Layout", "lib/studio_editor/features/canva_shell/studio_chrome_geometry.dart", "Bottom studio drag dock handle"),
    ("Viewport", "canvas", "Canvas", "lib/studio_editor/features/spatial_stage/canvas_coordinate_mapper.dart", "Studio spatial viewport canvas"),
]

# Complete core element -> exact Dart source map for sub-5ms 0-token lookups
ELEMENT_SOURCE_CATALOG: list[tuple[str, str, str, str, float, str]] = [
    ("CheckIn", "lib/widgets/member_pass_widgets.dart", "L1360-1470", "Primary biometric Check-In card", 12.0, "Never cover with TopBar"),
    ("CheckIn:Title", "lib/widgets/member_pass_widgets.dart", "L1369-1465", "CHECK-IN headline", 16.0, "Maintain >=4.5:1 contrast"),
    ("Freeze", "lib/widgets/member_pass_widgets.dart", "L1475-1620", "Pause membership Freeze action tile", 11.0, "Never cover with TopBar"),
    ("Freeze:Date", "lib/widgets/member_pass_widgets.dart", "L1540-1590", "Freeze date subtitle", 10.0, "Legible on glass surface"),
    ("PassFrame", "lib/widgets/member_pass_widgets.dart", "L3300-3460", "Outer member pass card frame", 12.0, "Preserve 360dp padding"),
    ("Info:Name", "lib/widgets/member_pass_widgets.dart", "L3470-3525", "Member full name headline", 15.0, "Clear vertical gap below"),
    ("Info:Badge", "lib/widgets/member_pass_widgets.dart", "L3573-3605", "Member ID pill (BG215)", 10.5, "Min 10.5sp for legibility"),
    ("Info:Age", "lib/widgets/member_pass_widgets.dart", "L3625-3655", "Member age label", 10.5, "Min 10.5sp for legibility"),
    ("Info:Gender", "lib/widgets/member_pass_widgets.dart", "L3675-3705", "Member gender label", 10.5, "Min 10.5sp for legibility"),
    ("PlanPill", "lib/widgets/member_pass_widgets.dart", "L3720-3810", "Gold Plan crown CTA pill", 11.0, "Protect from PromoGfx art"),
    ("StatusPill", "lib/widgets/member_pass_widgets.dart", "L3525-3555", "Active membership status pill", 10.0, "Clear PromoGfx right edge"),
    ("BellBadge", "lib/widgets/member_pass_widgets.dart", "L3410-3465", "Notification bell & counter", 10.0, "Keep clear of RightRail"),
    ("Pay+Promo", "lib/widgets/member_pass_widgets.dart", "L4595-4720", "Payment due + sponsor promo banner", 12.0, "Keep inside PassFrame bounds"),
    ("Pay+Promo:Label", "lib/widgets/member_pass_widgets.dart", "L4912-4955", "Payment status header label", 10.2, "Contrast >=4.5:1"),
    ("Pay+Promo:Sub", "lib/widgets/member_pass_widgets.dart", "L5071-5135", "Payment date / days remaining pill", 9.6, "Backplate scrim required"),
    ("PromoGfx", "lib/widgets/member_pass_widgets.dart", "L5660-5715", "Sponsored creatine/offer cutout image", 0.0, "Contain max 72dp right pocket"),
    ("Progress", "lib/widgets/member_pass_widgets.dart", "L5735-5970", "Membership progress card row", 11.0, "Keep 1.5dp rim + bar clear"),
    ("Progress:Pct", "lib/widgets/member_pass_widgets.dart", "L5974-6010", "Completion percentage metric", 12.0, "Keep clear of RightRail"),
    ("Attend", "lib/widgets/dashboard_primitives.dart", "L490-690", "Attendance % KPI tile", 10.5, "No sibling overlap"),
    ("Workout", "lib/widgets/dashboard_primitives.dart", "L490-690", "Workout duration KPI tile", 10.5, "No sibling overlap"),
    ("PayKPI", "lib/widgets/dashboard_primitives.dart", "L490-690", "Payment due KPI tile", 10.5, "Decouple Val and Due tags"),
    ("PayKPI:Val", "lib/widgets/dashboard_primitives.dart", "L548-570", "Payment amount figure", 14.0, "Must not overlap PayKPI:Due"),
    ("PayKPI:Due", "lib/widgets/dashboard_primitives.dart", "L571-595", "Payment Due suffix tag", 9.0, "Side-by-side spacing >=4dp"),
    ("Body", "lib/widgets/dashboard_primitives.dart", "L490-690", "Body weight metric KPI tile", 10.5, "Keep clear of RightRail"),
]

_SECRET_PATTERNS = (
    re.compile(r"\bsk-[A-Za-z0-9_-]{12,}\b"),
    re.compile(r"\bAIza[0-9A-Za-z_-]{20,}\b"),
    re.compile(r"\bgh[pousr]_[A-Za-z0-9]{16,}\b"),
    re.compile(r"\bxox[baprs]-[0-9A-Za-z-]{10,}\b"),
    re.compile(r"-----BEGIN [A-Z ]*PRIVATE KEY-----"),
    re.compile(r"(?i)\b(?:bearer|api[_-]?key|secret|password|session_token)\s*[:=]\s*['\"]?[A-Za-z0-9._-]{8,}"),
)

_ELEMENT_ID_RE = re.compile(
    r"""(?:registerElement|overrideFor|selectElement|ValueKey<String>|elementId\s*:)\(\s*['"]([A-Za-z0-9_+.:-]{2,48})['"]"""
)


def ensure_brain_tables(conn: sqlite3.Connection) -> None:
    conn.executescript(
        """
        CREATE TABLE IF NOT EXISTS brain_file_map (
            path TEXT PRIMARY KEY,
            feature_area TEXT NOT NULL DEFAULT 'general',
            lines INTEGER NOT NULL DEFAULT 0,
            sha256 TEXT NOT NULL DEFAULT '',
            updated_at REAL NOT NULL
        );

        CREATE TABLE IF NOT EXISTS brain_element_map (
            element_id TEXT PRIMARY KEY,
            kind TEXT NOT NULL DEFAULT 'widget',
            control_tab TEXT NOT NULL DEFAULT 'Style',
            target_file TEXT NOT NULL DEFAULT '',
            notes TEXT NOT NULL DEFAULT '',
            updated_at REAL NOT NULL
        );

        CREATE TABLE IF NOT EXISTS brain_asset_index (
            asset_id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            path TEXT NOT NULL,
            width INTEGER NOT NULL DEFAULT 0,
            height INTEGER NOT NULL DEFAULT 0,
            aspect_ratio REAL NOT NULL DEFAULT 1.0,
            has_alpha INTEGER NOT NULL DEFAULT 0,
            tags TEXT NOT NULL DEFAULT '',
            sha256 TEXT NOT NULL DEFAULT ''
        );

        CREATE TABLE IF NOT EXISTS brain_intent_examples (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            prompt_norm TEXT NOT NULL,
            target_element TEXT NOT NULL,
            action_op TEXT NOT NULL,
            params_json TEXT NOT NULL,
            reward REAL NOT NULL,
            model_id TEXT NOT NULL DEFAULT 'local',
            ts REAL NOT NULL
        );

        CREATE TABLE IF NOT EXISTS brain_ngram_weights (
            feature_key TEXT PRIMARY KEY,
            target_op TEXT NOT NULL,
            weight REAL NOT NULL,
            updates INTEGER NOT NULL DEFAULT 1,
            updated_at REAL NOT NULL
        );

        CREATE TABLE IF NOT EXISTS brain_cache_miss (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            query TEXT NOT NULL,
            kind TEXT NOT NULL DEFAULT 'all',
            resolved_path TEXT NOT NULL DEFAULT '',
            healed_at REAL NOT NULL
        );

        CREATE TABLE IF NOT EXISTS brain_element_source_map (
            element_id TEXT PRIMARY KEY,
            source_file TEXT NOT NULL,
            line_hint TEXT NOT NULL,
            role_summary TEXT NOT NULL,
            min_font_sp REAL NOT NULL DEFAULT 10.0,
            safe_rule TEXT NOT NULL DEFAULT '',
            updated_at REAL NOT NULL
        );
        """
    )


def _normalize_text(text: str) -> str:
    return " ".join(re.findall(r"[a-z0-9_+.:-]+", (text or "").lower()))


def _extract_ngrams(text: str) -> list[str]:
    tokens = re.findall(r"[a-z0-9_+.:-]+", (text or "").lower())
    seen: set[str] = set()
    out: list[str] = []
    for tok in tokens:
        if len(tok) >= 2 and tok not in seen:
            seen.add(tok)
            out.append(tok)
    for i in range(len(tokens) - 1):
        bg = f"{tokens[i]} {tokens[i + 1]}"
        if bg not in seen:
            seen.add(bg)
            out.append(bg)
    return out[:64]


def _contains_secret(text: str) -> bool:
    if not text:
        return False
    return any(pat.search(text) for pat in _SECRET_PATTERNS)


def _sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as fh:
        while True:
            chunk = fh.read(65536)
            if not chunk:
                break
            h.update(chunk)
    return h.hexdigest()


def _probe_image_meta(path: Path) -> tuple[int, int, int]:
    """Returns (width, height, has_alpha) without failing when PIL is absent."""
    try:
        from PIL import Image

        with Image.open(path) as im:
            w, h = im.size
            has_alpha = 1 if ("A" in im.getbands() or im.info.get("transparency") is not None) else 0
            return int(w), int(h), has_alpha
    except Exception:
        pass
    try:
        head = path.read_bytes()[:32]
        if len(head) >= 26 and head[:8] == b"\x89PNG\r\n\x1a\n" and head[12:16] == b"IHDR":
            w, h = struct.unpack(">II", head[16:24])
            color_type = head[25]
            has_alpha = 1 if color_type in (4, 6) else 0
            return int(w), int(h), has_alpha
    except Exception:
        pass
    return 0, 0, 0


def _classify_feature_area(path_str: str) -> str:
    low = path_str.lower()
    if "canva_shell" in low:
        return "canva_shell"
    if "agent_runtime" in low:
        return "agent_runtime"
    if "orchestrator" in low:
        return "orchestrator"
    if "runtime_ui_schema" in low:
        return "runtime_ui_schema"
    if "multi_cursor" in low:
        return "multi_cursor_stage"
    if "spatial_stage" in low:
        return "spatial_stage"
    if "vision_screencast" in low:
        return "vision_screencast"
    if "pulsevault" in low or "shared_vault" in low:
        return "assets_vault"
    if "studio_editor" in low:
        return "studio_editor"
    return "general"


def _iter_bounded_files(
    roots: tuple[Path, ...],
    *,
    max_files: int = MAX_SCAN_FILES,
    max_seconds: float = MAX_SCAN_SECONDS,
) -> list[Path]:
    deadline = time.monotonic() + max_seconds
    collected: list[Path] = []
    allowed_exts = {".dart", ".png", ".webp", ".jpg", ".jpeg", ".json"}
    for root in roots:
        if time.monotonic() > deadline or len(collected) >= max_files:
            break
        if not root.exists() or root.is_symlink() or not root.is_dir():
            continue
        for dirpath, dirnames, filenames in os.walk(root, followlinks=False):
            if time.monotonic() > deadline or len(collected) >= max_files:
                break
            dp = Path(dirpath)
            dirnames[:] = sorted(
                d for d in dirnames
                if not d.startswith(".") and not (dp / d).is_symlink()
            )
            for fname in sorted(filenames):
                if time.monotonic() > deadline or len(collected) >= max_files:
                    break
                fp = dp / fname
                if fp.is_symlink() or fp.suffix.lower() not in allowed_exts:
                    continue
                collected.append(fp)
    return collected


def _seed_core_elements(conn: sqlite3.Connection, now: float) -> None:
    for eid, kind, tab, tfile, notes in CORE_ELEMENTS:
        conn.execute(
            """
            INSERT INTO brain_element_map(element_id, kind, control_tab, target_file, notes, updated_at)
            VALUES (?, ?, ?, ?, ?, ?)
            ON CONFLICT(element_id) DO NOTHING
            """,
            (eid, kind, tab, tfile, notes, now),
        )
    for eid, sfile, lhint, summary, min_sp, rule in ELEMENT_SOURCE_CATALOG:
        conn.execute(
            """
            INSERT INTO brain_element_map(element_id, kind, control_tab, target_file, notes, updated_at)
            VALUES (?, 'widget', 'Style', ?, ?, ?)
            ON CONFLICT(element_id) DO NOTHING
            """,
            (eid, sfile, summary, now),
        )
        conn.execute(
            """
            INSERT INTO brain_element_source_map(element_id, source_file, line_hint, role_summary, min_font_sp, safe_rule, updated_at)
            VALUES (?, ?, ?, ?, ?, ?, ?)
            ON CONFLICT(element_id) DO UPDATE SET
                source_file=excluded.source_file,
                line_hint=excluded.line_hint,
                role_summary=excluded.role_summary,
                min_font_sp=excluded.min_font_sp,
                safe_rule=excluded.safe_rule,
                updated_at=excluded.updated_at
            """,
            (eid, sfile, lhint, summary, min_sp, rule, now),
        )


def _upsert_scanned_files(
    conn: sqlite3.Connection,
    files: list[Path],
    *,
    now: float,
) -> list[str]:
    existing_shas = {
        row[0]: row[1]
        for row in conn.execute("SELECT path, sha256 FROM brain_file_map").fetchall()
    }
    existing_asset_shas = {
        row[0]: row[1]
        for row in conn.execute("SELECT path, sha256 FROM brain_asset_index").fetchall()
    }
    touched_paths: list[str] = []
    for fp in files:
        try:
            rel = str(fp.relative_to(REPO_ROOT))
        except ValueError:
            rel = str(fp)
        try:
            sha = _sha256_file(fp)
        except OSError:
            continue

        ext = fp.suffix.lower()
        if ext in (".png", ".webp", ".jpg", ".jpeg"):
            if existing_asset_shas.get(rel) == sha:
                continue
            w, h, has_alpha = _probe_image_meta(fp)
            ar = round((w / h), 3) if (w > 0 and h > 0) else 1.0
            tags = ",".join(sorted(set(re.findall(r"[a-z0-9]+", fp.stem.lower()))))
            asset_id = hashlib.sha1(rel.encode("utf-8")).hexdigest()[:16]
            conn.execute(
                """
                INSERT INTO brain_asset_index(asset_id, name, path, width, height, aspect_ratio, has_alpha, tags, sha256)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
                ON CONFLICT(asset_id) DO UPDATE SET
                    name=excluded.name,
                    path=excluded.path,
                    width=excluded.width,
                    height=excluded.height,
                    aspect_ratio=excluded.aspect_ratio,
                    has_alpha=excluded.has_alpha,
                    tags=excluded.tags,
                    sha256=excluded.sha256
                """,
                (asset_id, fp.name, rel, w, h, ar, has_alpha, tags, sha),
            )
            touched_paths.append(rel)
            continue

        if existing_shas.get(rel) == sha:
            continue
        try:
            text = fp.read_text(encoding="utf-8", errors="replace")
        except OSError:
            continue
        lines = text.count("\n") + (1 if text else 0)
        area = _classify_feature_area(rel)
        conn.execute(
            """
            INSERT INTO brain_file_map(path, feature_area, lines, sha256, updated_at)
            VALUES (?, ?, ?, ?, ?)
            ON CONFLICT(path) DO UPDATE SET
                feature_area=excluded.feature_area,
                lines=excluded.lines,
                sha256=excluded.sha256,
                updated_at=excluded.updated_at
            """,
            (rel, area, lines, sha, now),
        )
        touched_paths.append(rel)
        if ext == ".dart":
            for match in _ELEMENT_ID_RE.findall(text):
                conn.execute(
                    """
                    INSERT INTO brain_element_map(element_id, kind, control_tab, target_file, notes, updated_at)
                    VALUES (?, 'widget', 'Style', ?, 'Indexed from studio_editor', ?)
                    ON CONFLICT(element_id) DO NOTHING
                    """,
                    (match, rel, now),
                )
    return touched_paths


def build_local_brain(roots: tuple[Path, ...] | None = None) -> dict[str, Any]:
    """Builds/refreshes the unified SQLite Local Brain tables in a single transaction."""
    t0 = time.perf_counter()
    DB_PATH.parent.mkdir(parents=True, exist_ok=True)
    now = time.time()
    scan_roots = roots if roots is not None else BOUNDED_SCAN_ROOTS
    files = _iter_bounded_files(scan_roots)

    with sqlite3.connect(DB_PATH) as conn:
        ensure_brain_tables(conn)
        _seed_core_elements(conn, now)
        touched = _upsert_scanned_files(conn, files, now=now)
        conn.commit()
        counts = {
            "files": conn.execute("SELECT COUNT(*) FROM brain_file_map").fetchone()[0],
            "elements": conn.execute("SELECT COUNT(*) FROM brain_element_map").fetchone()[0],
            "assets": conn.execute("SELECT COUNT(*) FROM brain_asset_index").fetchone()[0],
            "examples": conn.execute("SELECT COUNT(*) FROM brain_intent_examples").fetchone()[0],
            "weights": conn.execute("SELECT COUNT(*) FROM brain_ngram_weights").fetchone()[0],
        }
    return {
        "ok": True,
        "dbPath": str(DB_PATH),
        "scannedFiles": len(files),
        "upserted": len(touched),
        "counts": counts,
        "elapsedMs": round((time.perf_counter() - t0) * 1000.0, 2),
    }


def _run_lookup_queries(
    conn: sqlite3.Connection,
    query: str,
    kind: str,
    limit: int,
) -> tuple[list[dict[str, Any]], list[dict[str, Any]], list[dict[str, Any]], list[dict[str, Any]], dict[str, float]]:
    conn.row_factory = sqlite3.Row
    tokens = [t for t in re.findall(r"[a-z0-9_+.:-]+", (query or "").lower()) if len(t) >= 2]
    if not tokens and query.strip():
        tokens = [query.strip().lower()]

    elements: list[dict[str, Any]] = []
    assets: list[dict[str, Any]] = []
    files: list[dict[str, Any]] = []
    examples: list[dict[str, Any]] = []
    op_scores: dict[str, float] = {}

    def _score_row(haystack: str) -> int:
        low = haystack.lower()
        return sum(2 if tok in low.split() else (1 if tok in low else 0) for tok in tokens)

    if kind in ("all", "element", "elements"):
        rows = conn.execute("SELECT * FROM brain_element_map").fetchall()
        scored = []
        for r in rows:
            s = _score_row(f"{r['element_id']} {r['kind']} {r['control_tab']} {r['target_file']} {r['notes']}")
            if s > 0:
                d = dict(r)
                d["score"] = s
                scored.append(d)
        scored.sort(key=lambda x: (-x["score"], x["element_id"]))
        elements = scored[:limit]

    if kind in ("all", "asset", "assets"):
        rows = conn.execute("SELECT * FROM brain_asset_index").fetchall()
        scored = []
        for r in rows:
            s = _score_row(f"{r['name']} {r['path']} {r['tags']}")
            if s > 0:
                d = dict(r)
                d["score"] = s
                scored.append(d)
        scored.sort(key=lambda x: (-x["score"], x["name"]))
        assets = scored[:limit]

    if kind in ("all", "file", "files"):
        rows = conn.execute("SELECT * FROM brain_file_map").fetchall()
        scored = []
        for r in rows:
            s = _score_row(f"{r['path']} {r['feature_area']}")
            if s > 0:
                d = dict(r)
                d["score"] = s
                scored.append(d)
        scored.sort(key=lambda x: (-x["score"], x["path"]))
        files = scored[:limit]

    if tokens:
        rows = conn.execute(
            "SELECT * FROM brain_intent_examples WHERE reward > 0 ORDER BY reward DESC, id DESC LIMIT 60"
        ).fetchall()
        scored_ex = []
        for r in rows:
            s = _score_row(f"{r['prompt_norm']} {r['target_element']} {r['action_op']}")
            if s > 0:
                d = dict(r)
                d["score"] = s
                scored_ex.append(d)
        scored_ex.sort(key=lambda x: (-x["score"], -float(x["reward"])))
        examples = scored_ex[:limit]

        ngrams = set(_extract_ngrams(query))
        if ngrams:
            for r in conn.execute("SELECT feature_key, target_op, weight FROM brain_ngram_weights").fetchall():
                fk = str(r["feature_key"])
                gram = fk.split("::", 1)[0]
                if gram in ngrams:
                    op = str(r["target_op"])
                    op_scores[op] = round(op_scores.get(op, 0.0) + float(r["weight"]), 4)

    return elements, assets, files, examples, op_scores


def _self_heal_on_miss(
    conn: sqlite3.Connection,
    query: str,
    kind: str,
    *,
    roots: tuple[Path, ...] | None = None,
) -> list[str]:
    """Bounded scan + single-transaction upsert when `query_local_brain` finds 0 matches."""
    now = time.time()
    scan_roots = roots if roots is not None else BOUNDED_SCAN_ROOTS
    files = _iter_bounded_files(scan_roots, max_files=MAX_SCAN_FILES, max_seconds=MAX_SCAN_SECONDS)
    _seed_core_elements(conn, now)
    touched = _upsert_scanned_files(conn, files, now=now)
    tokens = [t for t in re.findall(r"[a-z0-9_+.:-]+", (query or "").lower()) if len(t) >= 2]
    matched_path = ""
    for tp in touched:
        low = tp.lower()
        if any(tok in low for tok in tokens):
            matched_path = tp
            break
    if not matched_path and touched:
        matched_path = touched[0]
    conn.execute(
        "INSERT INTO brain_cache_miss(query, kind, resolved_path, healed_at) VALUES (?, ?, ?, ?)",
        (query[:200], kind, matched_path[:300], now),
    )
    conn.commit()
    return touched


def query_local_brain(
    query: str,
    kind: str = "all",
    limit: int = 5,
    *,
    roots: tuple[Path, ...] | None = None,
) -> dict[str, Any]:
    """Queries the SQLite Local Brain (<5ms on hit) with bounded self-healing on cache miss."""
    t0 = time.perf_counter()
    clean_q = (query or "").strip()
    lim = max(1, min(50, int(limit)))
    DB_PATH.parent.mkdir(parents=True, exist_ok=True)
    healed = False

    with sqlite3.connect(DB_PATH) as conn:
        ensure_brain_tables(conn)
        elements, assets, files, examples, op_scores = _run_lookup_queries(conn, clean_q, kind, lim)
        tokens = [t for t in re.findall(r"[a-z0-9_+.:-]+", clean_q.lower()) if len(t) >= 2]
        src_rows = conn.execute("SELECT * FROM brain_element_source_map").fetchall()
        scored_src = []
        for r in src_rows:
            hay = f"{r['element_id']} {r['source_file']} {r['role_summary']} {r['safe_rule']}".lower()
            sc = sum(2 if t == str(r["element_id"]).lower() else (1 if t in hay else 0) for t in tokens)
            if sc > 0 or not tokens:
                d = dict(r)
                d["score"] = sc
                scored_src.append(d)
        scored_src.sort(key=lambda x: (-x["score"], x["element_id"]))
        element_sources = scored_src[:lim]
        if clean_q and not (elements or assets or files or examples or element_sources):
            _self_heal_on_miss(conn, clean_q, kind, roots=roots)
            healed = True
            elements, assets, files, examples, op_scores = _run_lookup_queries(conn, clean_q, kind, lim)

    predicted_op = max(op_scores, key=lambda k: op_scores[k]) if op_scores else None
    return {
        "ok": True,
        "query": clean_q,
        "kind": kind,
        "healed": healed,
        "elapsedMs": round((time.perf_counter() - t0) * 1000.0, 3),
        "elements": elements,
        "elementSources": element_sources,
        "assets": assets,
        "files": files,
        "examples": examples,
        "predictedOp": predicted_op,
        "opScores": op_scores,
    }


def train_from_event(
    prompt: str,
    target_element: str,
    action_op: str,
    params: dict[str, Any] | None = None,
    contrast_before: float = 0.0,
    contrast_after: float = 0.0,
    overlaps_before: int = 0,
    overlaps_after: int = 0,
    rolled_back: bool = False,
    model_id: str = "local",
) -> dict[str, Any]:
    """Updates online n-gram weights with L2 decay, logs intent example, and exports safe SFT JSONL."""
    now = time.time()
    prompt_norm = _normalize_text(prompt)
    clean_target = (target_element or "PassFrame").strip()
    clean_op = (action_op or "dp_edit").strip()
    params_dict = dict(params or {})
    params_json = json.dumps(params_dict, ensure_ascii=False, sort_keys=True)

    if rolled_back or int(overlaps_after) > int(overlaps_before):
        reward = -1.0
    elif float(contrast_before) > 0.0 and float(contrast_after) < float(contrast_before) - 0.15:
        reward = -0.75
    elif (
        float(contrast_after) > float(contrast_before) + 0.05
        or int(overlaps_after) < int(overlaps_before)
        or (int(overlaps_after) == 0 and not rolled_back)
    ):
        reward = 1.0
    else:
        reward = 0.25
    reward = max(-1.0, min(1.0, float(reward)))

    DB_PATH.parent.mkdir(parents=True, exist_ok=True)
    grams = _extract_ngrams(f"{prompt_norm} {clean_target.lower()}")
    updated_weights: list[dict[str, Any]] = []

    with sqlite3.connect(DB_PATH) as conn:
        ensure_brain_tables(conn)
        conn.execute(
            """
            INSERT INTO brain_intent_examples(prompt_norm, target_element, action_op, params_json, reward, model_id, ts)
            VALUES (?, ?, ?, ?, ?, ?, ?)
            """,
            (prompt_norm[:400], clean_target[:80], clean_op[:64], params_json[:1200], reward, str(model_id)[:64], now),
        )
        for gram in grams:
            fkey = f"{gram}::{clean_op}"
            row = conn.execute(
                "SELECT weight, updates FROM brain_ngram_weights WHERE feature_key = ?",
                (fkey,),
            ).fetchone()
            prev_w = float(row[0]) if row else 0.0
            prev_u = int(row[1]) if row else 0
            new_w = round(max(-WEIGHT_CAP, min(WEIGHT_CAP, prev_w * L2_DECAY + LEARNING_RATE * reward)), 6)
            new_u = prev_u + 1
            conn.execute(
                """
                INSERT INTO brain_ngram_weights(feature_key, target_op, weight, updates, updated_at)
                VALUES (?, ?, ?, ?, ?)
                ON CONFLICT(feature_key) DO UPDATE SET
                    target_op=excluded.target_op,
                    weight=excluded.weight,
                    updates=excluded.updates,
                    updated_at=excluded.updated_at
                """,
                (fkey, clean_op, new_w, new_u, now),
            )
            updated_weights.append({"featureKey": fkey, "weight": new_w, "updates": new_u})
        conn.commit()

    sft_exported = False
    secret_blocked = _contains_secret(prompt) or _contains_secret(params_json)
    if not secret_blocked:
        SFT_JSONL_PATH.parent.mkdir(parents=True, exist_ok=True)
        record = {
            "messages": [
                {"role": "system", "content": "BAD GYM Studio UI Local Brain SFT"},
                {"role": "user", "content": f"Goal: {prompt.strip()} | Target: {clean_target}"},
                {"role": "assistant", "content": json.dumps({"action_op": clean_op, "target": clean_target, "params": params_dict}, ensure_ascii=False)},
            ],
            "reward": reward,
            "model_id": str(model_id),
            "ts": round(now, 3),
        }
        with SFT_JSONL_PATH.open("a", encoding="utf-8") as fh:
            fh.write(json.dumps(record, ensure_ascii=False) + "\n")
        sft_exported = True

    return {
        "ok": True,
        "reward": reward,
        "targetElement": clean_target,
        "actionOp": clean_op,
        "updatedWeightsCount": len(updated_weights),
        "sftExported": sft_exported,
        "secretBlocked": secret_blocked,
        "sftPath": str(SFT_JSONL_PATH),
    }


def get_train_stats() -> dict[str, Any]:
    """Returns summary counts and top n-gram weights from the Local Brain DB."""
    if not DB_PATH.exists():
        return {
            "ok": True,
            "dbExists": False,
            "dbPath": str(DB_PATH),
            "counts": {"files": 0, "elements": 0, "assets": 0, "examples": 0, "weights": 0, "cacheMisses": 0},
            "topWeights": [],
            "sftPath": str(SFT_JSONL_PATH),
            "sftLines": 0,
        }
    with sqlite3.connect(DB_PATH) as conn:
        ensure_brain_tables(conn)
        conn.row_factory = sqlite3.Row
        counts = {
            "files": conn.execute("SELECT COUNT(*) FROM brain_file_map").fetchone()[0],
            "elements": conn.execute("SELECT COUNT(*) FROM brain_element_map").fetchone()[0],
            "assets": conn.execute("SELECT COUNT(*) FROM brain_asset_index").fetchone()[0],
            "examples": conn.execute("SELECT COUNT(*) FROM brain_intent_examples").fetchone()[0],
            "weights": conn.execute("SELECT COUNT(*) FROM brain_ngram_weights").fetchone()[0],
            "cacheMisses": conn.execute("SELECT COUNT(*) FROM brain_cache_miss").fetchone()[0],
        }
        top_weights = [
            dict(r)
            for r in conn.execute(
                "SELECT feature_key, target_op, weight, updates FROM brain_ngram_weights ORDER BY ABS(weight) DESC, updates DESC LIMIT 12"
            ).fetchall()
        ]
        avg_row = conn.execute("SELECT AVG(reward) FROM brain_intent_examples").fetchone()
        avg_reward = round(float(avg_row[0]), 4) if avg_row and avg_row[0] is not None else 0.0

    sft_lines = 0
    if SFT_JSONL_PATH.exists():
        try:
            with SFT_JSONL_PATH.open("r", encoding="utf-8", errors="replace") as fh:
                sft_lines = sum(1 for _ in fh)
        except OSError:
            sft_lines = 0

    return {
        "ok": True,
        "dbExists": True,
        "dbPath": str(DB_PATH),
        "counts": counts,
        "avgReward": avg_reward,
        "topWeights": top_weights,
        "sftPath": str(SFT_JSONL_PATH),
        "sftLines": sft_lines,
    }


def main() -> int:
    ap = argparse.ArgumentParser(description="BAD GYM Unified SQLite Local Brain & Daily Incremental Trainer")
    ap.add_argument("--build", action="store_true", help="Build/refresh local brain tables")
    ap.add_argument("--query", default="", help="Query local brain (<5ms, self-heals on miss)")
    ap.add_argument("--kind", default="all", help="Query filter: all|element|asset|file")
    ap.add_argument("--limit", type=int, default=5, help="Max results per category")
    ap.add_argument("--train-stats", action="store_true", help="Print local brain & trainer statistics")
    args = ap.parse_args()

    if args.build:
        print(json.dumps(build_local_brain(), indent=2, ensure_ascii=False))
        return 0
    if args.query:
        print(json.dumps(query_local_brain(args.query, kind=args.kind, limit=args.limit), indent=2, ensure_ascii=False))
        return 0
    if args.train_stats:
        print(json.dumps(get_train_stats(), indent=2, ensure_ascii=False))
        return 0
    ap.print_help()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
