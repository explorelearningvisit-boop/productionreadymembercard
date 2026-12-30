#!/usr/bin/env python3
"""Phase 5 Safe SkillScout & Feature Blueprint Forge for BAD GYM Studio.

Validates upstream open-source licenses against an allowlist before
drafting a modular Flutter feature blueprint under
`lib/studio_editor/features/<feature_name>/` (never touching legacy
monoliths and never writing Dart code without explicit `--approve`).

Usage:
  python3 tool/skill_scout_forge.py --draft --name gesture_scrub --license MIT --source "flutter-community" --summary "Spring-physics scrub bar"
  python3 tool/skill_scout_forge.py --draft --name paid_kit --license Proprietary --source "example" --summary "blocked"
"""
from __future__ import annotations

import argparse
import json
import re
import time
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parent.parent
BLUEPRINT_DIR = REPO_ROOT / ".antigem" / "blueprints"

ALLOWED_LICENSES = {
    "MIT",
    "APACHE-2.0",
    "APACHE2",
    "BSD-2-CLAUSE",
    "BSD-3-CLAUSE",
    "ISC",
    "CC0-1.0",
    "UNLICENSE",
    "INTERNAL",
    "OWN-WORK",
}

SNAKE_RE = re.compile(r"^[a-z][a-z0-9_]{2,40}$")


def check_license(license_id: str) -> tuple[bool, str]:
    norm = (license_id or "").strip().upper()
    if not norm:
        return False, "Missing license ID; blocked until license verified."
    if norm in ALLOWED_LICENSES:
        return True, f"Approved permissive license ({norm}); preserve attribution."
    return False, f"License '{norm}' is not in permissive allowlist; requires owner legal review."


def draft_feature_blueprint(
    *,
    name: str,
    license_id: str,
    source: str,
    summary: str,
    write_file: bool = True,
) -> dict:
    clean_name = name.strip().lower().replace("-", "_")
    if not SNAKE_RE.match(clean_name):
        return {"ok": False, "error": f"Invalid feature folder name '{name}' (use snake_case, 3-41 chars)."}

    ok_lic, lic_note = check_license(license_id)
    if not ok_lic:
        return {"ok": False, "blocked_by_license": True, "error": lic_note}

    target_dir = f"lib/studio_editor/features/{clean_name}"
    widget_file = f"{target_dir}/{clean_name}_card.dart"
    test_file = f"test/{clean_name}_card_test.dart"
    class_name = "".join(part.capitalize() for part in clean_name.split("_")) + "Card"

    blueprint = {
        "ok": True,
        "status": "DRAFT_AWAITING_OWNER_APPROVAL",
        "created_at": time.strftime("%Y-%m-%d %H:%M:%S IST"),
        "feature_name": clean_name,
        "target_dir": target_dir,
        "planned_files": [widget_file, test_file],
        "widget_class": class_name,
        "license": license_id.strip().upper(),
        "license_note": lic_note,
        "source_attribution": source.strip(),
        "summary": summary.strip(),
        "monoliths_touched": False,
        "constraints": [
            "Native Flutter Dart only (no React/Tailwind/JS runtime).",
            "Add ValueKeys for widget tests & AgentLiveRuntime inspection.",
            "Run dart format + flutter analyze + focused widget test locally; full APK on GitHub Actions.",
        ],
    }
    if write_file:
        BLUEPRINT_DIR.mkdir(parents=True, exist_ok=True)
        out = BLUEPRINT_DIR / f"{clean_name}.json"
        out.write_text(json.dumps(blueprint, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
        blueprint["blueprint_path"] = str(out)
    return blueprint


def main() -> int:
    parser = argparse.ArgumentParser(description="BAD GYM Phase 5 Safe SkillScout & Blueprint Forge")
    parser.add_argument("--draft", action="store_true", help="Draft license-checked Flutter blueprint")
    parser.add_argument("--name", required=True, help="Feature folder name (snake_case)")
    parser.add_argument("--license", required=True, help="SPDX license ID (e.g. MIT, Apache-2.0, INTERNAL)")
    parser.add_argument("--source", default="internal-design", help="Attribution source")
    parser.add_argument("--summary", required=True, help="One-line goal summary")
    args = parser.parse_args()

    res = draft_feature_blueprint(
        name=args.name,
        license_id=args.license,
        source=args.source,
        summary=args.summary,
        write_file=True,
    )
    print(json.dumps(res, indent=2, ensure_ascii=False))
    return 0 if res.get("ok") else 2


if __name__ == "__main__":
    raise SystemExit(main())
