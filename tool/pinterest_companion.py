#!/usr/bin/env python3
"""Phase 4 Opt-In Pinterest & Asset Inbox Companion for BAD GYM Studio.

Safely scans user-owned image folders (never hidden screen scraping or
unauthorized spying), deduplicates via SHA-256, scores candidates against
Ashwani's learned `owner_taste_weights` in `.antigem/repo_knowledge.db`,
and writes compact Hindi choice-chip suggestions to
`.antigem/pinterest_companion_feed.json`.

Usage:
  python3 tool/pinterest_companion.py --scan
  python3 tool/pinterest_companion.py --scan --limit 15
"""
from __future__ import annotations

import argparse
import hashlib
import json
import re
import sqlite3
import sys
import time
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parent.parent
if str(REPO_ROOT / "tool") not in sys.path:
    sys.path.insert(0, str(REPO_ROOT / "tool"))

import swarm_manager as sm  # noqa: E402

DEFAULT_WATCH_DIRS = [
    Path("/sdcard/Pictures/Pinterest"),
    Path("/sdcard/Download/BADGYM_ASSETS_INBOX/drop_here"),
    Path("/sdcard/Download/BADGYM_ASSETS_INBOX/gallery_selected"),
    Path("/sdcard/Download/BADGYM_ASSETS_INBOX/shared_vault"),
]
IMAGE_EXTS = {".png", ".jpg", ".jpeg", ".webp"}
FEED_PATH = REPO_ROOT / ".antigem" / "pinterest_companion_feed.json"

KNOWN_TAG_KEYWORDS = {
    "glass": "liquid_glass",
    "liquid": "liquid_glass",
    "frost": "frosted_glass",
    "canva": "canva_shell",
    "card": "card_ui",
    "neon": "neon_accent",
    "lime": "electric_lime",
    "emerald": "emerald",
    "pearl": "pearl",
    "gold": "gold_plan",
    "dark": "graphite_dark",
    "graphite": "graphite_dark",
    "gym": "gym_brand",
    "fitness": "gym_brand",
    "dumbbell": "workout_asset",
    "barbell": "workout_asset",
    "creatine": "sponsor_art",
    "protein": "sponsor_art",
    "badge": "badge_ui",
    "icon": "icon_pack",
    "banner": "banner_ui",
    "gradient": "gradient_fx",
    "3d": "cutout_3d",
    "pin": "pinterest_ref",
}


def infer_tags(path: Path) -> list[str]:
    tokens = re.split(r"[^a-z0-9]+", path.stem.lower())
    tags: set[str] = set()
    parent_l = path.parent.name.lower()
    if "pinterest" in parent_l:
        tags.add("pinterest_ref")
    if "shared_vault" in parent_l or "gallery_selected" in parent_l:
        tags.add("vault_curated")
    for tok in tokens:
        if not tok or tok.isdigit():
            continue
        if tok in KNOWN_TAG_KEYWORDS:
            tags.add(KNOWN_TAG_KEYWORDS[tok])
            continue
        # Skip random hex hashes / timestamps (e.g. MD5/UUID fragments containing "3d")
        if len(tok) >= 8 and re.fullmatch(r"[0-9a-f]+", tok):
            continue
        if len(tok) >= 4:
            for kw, mapped in KNOWN_TAG_KEYWORDS.items():
                if len(kw) >= 4 and kw in tok:
                    tags.add(mapped)
    if not tags:
        tags.add("design_ref")
    return sorted(tags)


def sha256_short(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as fh:
        for chunk in iter(lambda: fh.read(65536), b""):
            h.update(chunk)
    return h.hexdigest()[:16]


def load_taste_weights(conn: sqlite3.Connection) -> dict[str, float]:
    sm.init_swarm_schema(conn)
    rows = conn.execute("SELECT tag, weight FROM owner_taste_weights").fetchall()
    return {str(r[0]): float(r[1]) for r in rows}


def score_tags(tags: list[str], weights: dict[str, float]) -> float:
    return round(sum(weights.get(t, 0.25) for t in tags), 2)


def _hindi_suggestion(tags: list[str]) -> str:
    if "cutout_3d" in tags or "workout_asset" in tags or "sponsor_art" in tags:
        return "AI बैकग्राउंड कटआउट करके 3D कार्ड में लगाएँ?"
    if "liquid_glass" in tags or "frosted_glass" in tags:
        return "Liquid Glass पैलेट और ब्लर रेसिपी एक्सट्रैक्ट करें?"
    if "pinterest_ref" in tags:
        return "इस Pinterest रेफ़रेंस से कलर + एसेट पैक निकालें?"
    return "Studio के Elements / Vault में जोड़ें या स्किप करें?"


def scan_companion_folders(
    conn: sqlite3.Connection,
    watch_dirs: list[Path] | None = None,
    *,
    limit: int = 20,
    write_feed: bool = True,
) -> dict:
    dirs = watch_dirs if watch_dirs is not None else DEFAULT_WATCH_DIRS
    weights = load_taste_weights(conn)
    seen_sha: set[str] = set()
    candidates: list[dict] = []
    scanned_dirs: list[str] = []
    duplicates_skipped = 0

    for d in dirs:
        if not d.is_dir():
            continue
        scanned_dirs.append(str(d))
        try:
            entries = sorted(
                (p for p in d.iterdir() if p.is_file() and p.suffix.lower() in IMAGE_EXTS),
                key=lambda p: p.stat().st_mtime,
                reverse=True,
            )
        except OSError:
            continue
        for p in entries[:60]:
            try:
                digest = sha256_short(p)
                size_kb = round(p.stat().st_size / 1024.0, 1)
                mtime = int(p.stat().st_mtime)
            except OSError:
                continue
            if digest in seen_sha:
                duplicates_skipped += 1
                continue
            seen_sha.add(digest)
            tags = infer_tags(p)
            score = score_tags(tags, weights)
            candidates.append(
                {
                    "sha16": digest,
                    "name": p.name,
                    "path": str(p),
                    "folder": p.parent.name,
                    "size_kb": size_kb,
                    "mtime": mtime,
                    "tags": tags,
                    "taste_score": score,
                    "prompt_hi": _hindi_suggestion(tags),
                }
            )

    candidates.sort(key=lambda c: (c["taste_score"], c["mtime"]), reverse=True)
    top = candidates[:limit]
    payload = {
        "updated_at": time.strftime("%Y-%m-%d %H:%M:%S IST"),
        "mode": "opt_in_folder_watch",
        "scanned_dirs": scanned_dirs,
        "unique_assets": len(candidates),
        "duplicates_skipped": duplicates_skipped,
        "items": top,
    }
    if write_feed:
        FEED_PATH.parent.mkdir(parents=True, exist_ok=True)
        FEED_PATH.write_text(json.dumps(payload, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    return payload


def main() -> int:
    parser = argparse.ArgumentParser(description="BAD GYM Phase 4 Opt-In Pinterest Companion")
    parser.add_argument("--scan", action="store_true", help="Scan user-owned inbox/Pinterest folders")
    parser.add_argument("--limit", type=int, default=20, help="Max ranked suggestions to output")
    args = parser.parse_args()

    sm.DB_PATH.parent.mkdir(parents=True, exist_ok=True)
    conn = sqlite3.connect(sm.DB_PATH)
    try:
        res = scan_companion_folders(conn, limit=args.limit, write_feed=True)
        print(json.dumps(res, indent=2, ensure_ascii=False))
        return 0
    finally:
        conn.close()


if __name__ == "__main__":
    raise SystemExit(main())
