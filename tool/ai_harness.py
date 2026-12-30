#!/usr/bin/env python3
"""Self-Optimizing AI Engineering Harness (DeepSeek-Harness style) for BAD GYM.

Continuously maintains personalized owner preferences, feature-to-file routing weights,
recurring test/UI invariants, and multi-agent task specs in `docs/AI_HARNESS_PROFILE.json`
plus `.antigem/repo_knowledge.db`, so every future AI agent boots with minimum context
reads and maximum precision.
"""

from __future__ import annotations

import argparse
import json
import sqlite3
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
PROFILE_PATH = ROOT / "docs" / "AI_HARNESS_PROFILE.json"
DB_PATH = ROOT / ".antigem" / "repo_knowledge.db"

DEFAULT_PROFILE = {
    "schema_version": 1,
    "owner_preferences": {
        "language": "Hindi (Devanagari) + beginner-friendly teacher & senior-engineer explanations",
        "primary_studio_benchmark": "Canva exact visual language (clean white/pearl panels, #00C4CC->#7D2AE8 CTAs, right vertical icon rail, top contextual bar, zoomable mobile/tablet/desktop artboard, upload progress bar, violet #8B3DFF selection handles) fused with Figma/Framer/Spline/Adobe XD + Google Stitch",
        "architecture_rule": "Modular feature folders under lib/studio_editor/features/<feature>/; never dump new UI into 28k-line monoliths",
        "device_and_ci_rule": "Never run full flutter test or release APK builds on phone CPU; use fast dart format + flutter analyze locally and GitHub Actions CI + Shizuku/ADB for APK install & screenshot QA",
        "multi_agent_rule": "Delegate independent research, architecture docs, and verification to parallel subagents with non-overlapping file ownership"
    },
    "feature_routing": {
        "canva_shell": {
            "keywords": ["canva", "toolbar", "rail", "topbar", "contextual", "resize", "artboard"],
            "primary_files": [
                "lib/studio_editor/features/canva_shell/",
                "lib/studio_editor/canva_studio_bar.dart"
            ],
            "test_files": ["test/canva_studio_bar_test.dart"]
        },
        "uploads_assets": {
            "keywords": ["upload", "progress", "gallery", "vault", "asset", "png", "inbox"],
            "primary_files": [
                "lib/studio_editor/features/uploads_assets/",
                "lib/studio_editor/owner_asset_library.dart"
            ],
            "test_files": ["test/layout_debug_inspector_test.dart", "test/canva_studio_bar_test.dart"]
        },
        "layers_position": {
            "keywords": ["layer", "layers", "position", "arrange", "align", "overlap", "forward", "back"],
            "primary_files": [
                "lib/studio_editor/features/layers_position/",
                "lib/studio_editor/studio_controller.dart"
            ],
            "test_files": ["test/canva_studio_bar_test.dart", "test/layout_debug_inspector_test.dart"]
        },
        "image_editing": {
            "keywords": ["eraser", "cutout", "bg remover", "filter", "adjust", "contrast", "crop", "flip"],
            "primary_files": [
                "lib/studio_editor/image_studio_editor.dart",
                "lib/studio_editor/studio_image_fx.dart"
            ],
            "test_files": ["test/layout_debug_inspector_test.dart"]
        },
        "ai_stitch": {
            "keywords": ["stitch", "copilot", "ai", "voice", "agent", "mcp", "codex", "opencode"],
            "primary_files": [
                "lib/studio_editor/features/ai_stitch/",
                "lib/studio_editor/studio_ai_copilot.dart",
                "tool/studio_bridge_server.py"
            ],
            "test_files": ["test/layout_debug_inspector_test.dart"]
        },
        "pinterest_ai": {
            "keywords": ["pinterest", "pin", "extract", "superimpose", "cutout", "reconstruct", "variation"],
            "primary_files": [
                "lib/studio_editor/features/pinterest_ai/",
                "lib/studio_editor/mlkit_subject_segmenter.dart",
                "tool/studio_bridge_server.py"
            ],
            "test_files": ["test/canva_studio_bar_test.dart"]
        },
        "agent_runtime": {
            "keywords": ["embedded agent", "self-test", "dp-edit", "8766", "inspect", "agent runtime"],
            "primary_files": [
                "lib/studio_editor/features/agent_runtime/",
                "tool/agent_app_ctl.py"
            ],
            "test_files": ["test/canva_studio_bar_test.dart"]
        }
    },
    "learned_invariants": [
        "Never place Positioned-only children inside loose Scaffold.body Stack without SizedBox.expand() in tests or Flutter sizes Stack to 0x0 and skips hit-testing.",
        "Never create uncancelled Future.delayed timers in ChangeNotifier controllers or widget tests fail !timersPending.",
        "Keep unique text labels for legacy ValueKey/find.text('Grid'|'Box'|'Layers'|'Tune') asserts (findsOneWidget).",
        "Auto-hide right-edge vertical rail when !ctrl.editMode so Tap-mode prototype gestures hit right-side dashboard cards.",
        "Hide top-right corner version pill when Studio CanvaTopWorkspaceBar is open so Done button never overlaps."
    ],
    "reinforcement_log": []
}


def load_profile() -> dict:
    if PROFILE_PATH.exists():
        try:
            return json.loads(PROFILE_PATH.read_text(encoding="utf-8"))
        except Exception:
            pass
    return json.loads(json.dumps(DEFAULT_PROFILE))


def save_profile(prof: dict) -> None:
    PROFILE_PATH.parent.mkdir(parents=True, exist_ok=True)
    PROFILE_PATH.write_text(json.dumps(prof, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")


def route_prompt(prompt: str) -> dict:
    prof = load_profile()
    low = prompt.lower()
    matches = []
    for area, info in prof.get("feature_routing", {}).items():
        score = sum(1 for kw in info.get("keywords", []) if kw in low)
        if score > 0:
            matches.append((score, area, info))
    matches.sort(key=lambda x: -x[0])

    db_hits = []
    if DB_PATH.exists():
        conn = sqlite3.connect(DB_PATH)
        for token in [t for t in low.replace("/", " ").split() if len(t) >= 4][:4]:
            like = f"%{token}%"
            for r in conn.execute(
                "SELECT path, feature_area, line_count FROM files WHERE path LIKE ? OR feature_area LIKE ? ORDER BY line_count ASC LIMIT 4",
                (like, like),
            ):
                db_hits.append({"path": r[0], "area": r[1], "lines": r[2]})
        conn.close()

    return {
        "prompt": prompt,
        "recommended_features": [{"area": m[1], **m[2]} for m in matches[:3]],
        "db_quick_files": db_hits[:6],
        "invariants_to_respect": prof.get("learned_invariants", []),
    }


def reinforce(kind: str, note: str) -> dict:
    prof = load_profile()
    if kind == "invariant" and note not in prof["learned_invariants"]:
        prof["learned_invariants"].append(note)
    prof.setdefault("reinforcement_log", []).append(
        {"ts": time.strftime("%Y-%m-%d %H:%M:%S IST"), "kind": kind, "note": note}
    )
    prof["reinforcement_log"] = prof["reinforcement_log"][-40:]
    save_profile(prof)
    return prof


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--init", action="store_true")
    ap.add_argument("--route", help="Route a user request to exact feature folders & files")
    ap.add_argument("--reinforce-kind", default="preference")
    ap.add_argument("--reinforce-note", help="Append learned user preference or bug invariant")
    args = ap.parse_args()

    if args.init or not PROFILE_PATH.exists():
        save_profile(load_profile())
        print(f"Initialized {PROFILE_PATH}")
    if args.reinforce_note:
        reinforce(args.reinforce_kind, args.reinforce_note)
        print(f"Reinforced [{args.reinforce_kind}]: {args.reinforce_note}")
    if args.route:
        print(json.dumps(route_prompt(args.route), indent=2, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
