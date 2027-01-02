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
import re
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
        "skills_first_rule": "Read docs/SKILLS_INTENT_MAP.md FIRST and load matching .agents/skills/<skill>/SKILL.md before making creative, UI, motion, 3D, parallax, or asset decisions",
        "primary_studio_benchmark": "Canva exact visual language (clean white/pearl panels, #00C4CC->#7D2AE8 CTAs, right vertical icon rail, top contextual bar, zoomable mobile/tablet/desktop artboard, upload progress bar, violet #8B3DFF selection handles) fused with Figma/Framer/Spline/Adobe XD + Google Stitch",
        "architecture_rule": "Modular feature folders under lib/studio_editor/features/<feature>/; never dump new UI into 28k-line monoliths",
        "device_and_ci_rule": "Never run full flutter test or release APK builds on phone CPU; use fast dart format + flutter analyze locally and GitHub Actions CI + Shizuku/ADB for APK install & screenshot QA",
        "multi_agent_rule": "Delegate independent research, architecture docs, and verification to parallel subagents with non-overlapping file ownership"
    },
    "feature_routing": {
        "canva_shell": {
            "keywords": [
                "canva", "toolbar", "rail", "topbar", "contextual", "resize",
                "artboard", "clean", "tray", "focused", "dock", "liquid", "glass"
            ],
            "primary_files": [
                "lib/studio_editor/features/canva_shell/canva_focused_tray.dart",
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
            "keywords": [
                "embedded agent", "self-test", "dp-edit", "8766", "inspect",
                "agent runtime", "agent", "live", "runtime"
            ],
            "primary_files": [
                "lib/studio_editor/features/agent_runtime/agent_live_runtime.dart",
                "lib/studio_editor/features/agent_runtime/",
                "tool/agent_app_ctl.py"
            ],
            "test_files": ["test/canva_studio_bar_test.dart"]
        },
        "creative_3d_skills": {
            "keywords": [
                "design", "ui", "ux", "polish", "unslop", "awwwards", "parallax",
                "3d", "scroll", "scrolltide", "sprite", "voxel", "pixel",
                "visualize", "explainer", "diagram", "motion", "spring",
                "animation", "shorts", "caption", "video", "poster", "logo",
                "theme", "color", "creative", "nano banana", "nb3"
            ],
            "primary_files": [
                "docs/SKILLS_INTENT_MAP.md",
                ".agents/skills/antialgorithm/SKILL.md",
                ".agents/skills/unslop/SKILL.md",
                ".agents/skills/awwwards-motionsites/SKILL.md",
                ".agents/skills/nano-banana-parallax/SKILL.md",
                ".agents/skills/research-visuals/SKILL.md",
                ".agents/skills/scrolltide-ai-studio/SKILL.md",
                ".agents/skills/sprite-stacking/SKILL.md",
                ".agents/skills/visualize/SKILL.md",
                ".agents/skills/flutter-motion-engineering/SKILL.md",
                ".agents/skills/flutter-ui-performance-engineering/SKILL.md"
            ],
            "test_files": []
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
    prof = json.loads(json.dumps(DEFAULT_PROFILE))
    if PROFILE_PATH.exists():
        try:
            disk = json.loads(PROFILE_PATH.read_text(encoding="utf-8"))
            if isinstance(disk, dict):
                if isinstance(disk.get("owner_preferences"), dict):
                    prof["owner_preferences"].update(disk["owner_preferences"])
                if isinstance(disk.get("learned_invariants"), list):
                    for inv in disk["learned_invariants"]:
                        if inv not in prof["learned_invariants"]:
                            prof["learned_invariants"].append(inv)
                if isinstance(disk.get("reinforcement_log"), list):
                    prof["reinforcement_log"] = disk["reinforcement_log"]
                if isinstance(disk.get("feature_routing"), dict):
                    for area, info in disk["feature_routing"].items():
                        if area not in prof["feature_routing"]:
                            prof["feature_routing"][area] = info
                        elif isinstance(info, dict):
                            dst = prof["feature_routing"][area]
                            for k in info.get("keywords", []):
                                if k not in dst["keywords"]:
                                    dst["keywords"].append(k)
                            for f in info.get("primary_files", []):
                                if f not in dst["primary_files"]:
                                    dst["primary_files"].append(f)
                            for t in info.get("test_files", []):
                                if t not in dst["test_files"]:
                                    dst["test_files"].append(t)
        except Exception:
            pass
    return prof


def save_profile(prof: dict) -> None:
    PROFILE_PATH.parent.mkdir(parents=True, exist_ok=True)
    PROFILE_PATH.write_text(json.dumps(prof, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")


def _table_exists(conn: sqlite3.Connection, table_name: str) -> bool:
    row = conn.execute(
        "SELECT 1 FROM sqlite_master WHERE type='table' AND name=?",
        (table_name,),
    ).fetchone()
    return row is not None


def _load_owner_memory_timeline(conn: sqlite3.Connection | None) -> list[dict]:
    if conn is None or not _table_exists(conn, "owner_memory_timeline"):
        return []
    return [
        {
            "id": r[0],
            "topic": r[1],
            "recorded_at": r[2],
            "normalized_rule": r[3],
            "liked_pattern": r[4],
            "avoided_pattern": r[5],
        }
        for r in conn.execute(
            "SELECT id, topic, recorded_at, normalized_rule, liked_pattern, avoided_pattern "
            "FROM owner_memory_timeline ORDER BY id ASC"
        )
    ]


def _prompt_tokens(prompt: str) -> list[str]:
    stop = {"and", "the", "for", "with", "from", "into", "onto", "this", "that", "clean", "image", "photo"}
    raw = re.findall(r"[a-z0-9_:+\-]+", prompt.lower())
    out: list[str] = []
    for t in raw:
        if len(t) >= 3 and t not in stop and t not in out:
            out.append(t)
    return out


def get_memory_snapshot() -> dict:
    prof = load_profile()
    timeline: list[dict] = []
    if DB_PATH.exists():
        conn = sqlite3.connect(DB_PATH)
        timeline = _load_owner_memory_timeline(conn)
        conn.close()
    return {
        "owner_preferences": prof.get("owner_preferences", {}),
        "owner_memory_timeline": timeline,
    }


def route_prompt(prompt: str) -> dict:
    prof = load_profile()
    low = prompt.lower()
    db_weight_by_area: dict[str, float] = {}
    matched_skills: list[dict] = []
    active_guard_rules: list[dict] = []
    if DB_PATH.exists():
        wconn = sqlite3.connect(DB_PATH)
        try:
            if _table_exists(wconn, "routing_weights"):
                for area, wt in wconn.execute(
                    "SELECT area, AVG(weight) FROM routing_weights GROUP BY area"
                ):
                    db_weight_by_area[str(area)] = float(wt or 1.0)
            if _table_exists(wconn, "skill_catalog"):
                wconn.row_factory = sqlite3.Row
                for row in wconn.execute(
                    "SELECT skill_id, title, feature_area, tool_chain, confidence, success_count "
                    "FROM skill_catalog WHERE status='active' ORDER BY confidence DESC, success_count DESC LIMIT 6"
                ):
                    if row["feature_area"] in low or any(w in low for w in str(row["title"]).lower().split()[:3]):
                        matched_skills.append(dict(row))
            if _table_exists(wconn, "learned_guard_rules"):
                wconn.row_factory = sqlite3.Row
                for row in wconn.execute(
                    "SELECT rule_id, category, target_pattern, severity, origin_bug "
                    "FROM learned_guard_rules WHERE active=1 ORDER BY hits_prevented DESC LIMIT 8"
                ):
                    active_guard_rules.append(dict(row))
        finally:
            wconn.close()

    matches = []
    for area, info in prof.get("feature_routing", {}).items():
        base_score = sum(1 for kw in info.get("keywords", []) if kw in low)
        if base_score > 0:
            score = round(base_score * db_weight_by_area.get(area, 1.0), 3)
            matches.append((score, area, info))
    matches.sort(key=lambda x: -x[0])

    tokens = _prompt_tokens(prompt)
    db_hits: list[dict] = []
    seen_paths: set[str] = set()
    asset_hits: list[dict] = []
    timeline: list[dict] = []

    if DB_PATH.exists():
        conn = sqlite3.connect(DB_PATH)
        if _table_exists(conn, "files"):
            for token in [t for t in tokens if len(t) >= 4][:6]:
                like = f"%{token}%"
                for r in conn.execute(
                    "SELECT path, feature_area, line_count FROM files WHERE path LIKE ? OR feature_area LIKE ? ORDER BY line_count ASC LIMIT 4",
                    (like, like),
                ):
                    if r[0] not in seen_paths:
                        seen_paths.add(r[0])
                        db_hits.append({"path": r[0], "area": r[1], "lines": r[2]})

        if _table_exists(conn, "assets_detailed") and tokens:
            asset_stop = {"canva", "tray", "focused", "studio", "shell"}
            asset_tokens = [t for t in tokens if t not in asset_stop] or tokens
            scored_assets = []
            for path, cat, fname, size_kb, used_in, purpose in conn.execute(
                "SELECT path, category, filename, size_kb, used_in_elements, ui_purpose FROM assets_detailed"
            ):
                elem_parts = [p.strip().lower() for p in re.split(r"[,|]+", used_in) if p.strip()]
                used_low = used_in.lower()
                path_low = path.lower()
                fname_low = fname.lower()
                purp_low = purpose.lower()
                score = 0
                for tok in asset_tokens:
                    if any(ep == tok or tok in ep.split(":") for ep in elem_parts):
                        score += 8
                    elif re.search(rf"\b{re.escape(tok)}\b", used_low):
                        score += 5
                    if re.search(rf"(?:^|[/_.-]){re.escape(tok)}(?:$|[/_.-])", path_low) or tok in fname_low:
                        score += 3
                    if re.search(rf"\b{re.escape(tok)}\b", purp_low):
                        score += 2
                    if tok in cat.lower():
                        score += 1
                if score > 0:
                    scored_assets.append(
                        (
                            score,
                            {
                                "path": path,
                                "category": cat,
                                "size_kb": size_kb,
                                "used_in_elements": used_in,
                                "ui_purpose": purpose,
                            },
                        )
                    )
            scored_assets.sort(key=lambda x: (-x[0], x[1]["path"]))
            asset_hits = [item[1] for item in scored_assets[:8]]

        timeline = _load_owner_memory_timeline(conn)
        conn.close()

    scored_rules = []
    for entry in timeline:
        blob = f"{entry['topic']} {entry['normalized_rule']} {entry['liked_pattern']} {entry['avoided_pattern']}".lower()
        score = sum(2 for tok in tokens if tok in blob)
        if entry["topic"].startswith(("pref:", "studio_", "agent_")):
            score += 1
        scored_rules.append((score, entry))
    scored_rules.sort(key=lambda x: (-x[0], x[1]["id"]))
    normalized_rules = [
        {
            "topic": r[1]["topic"],
            "recorded_at": r[1]["recorded_at"],
            "normalized_rule": r[1]["normalized_rule"],
            "liked_pattern": r[1]["liked_pattern"],
            "avoided_pattern": r[1]["avoided_pattern"],
        }
        for r in scored_rules[:8]
    ]
    if not normalized_rules:
        normalized_rules = [
            {"topic": f"pref:{k}", "normalized_rule": v}
            for k, v in prof.get("owner_preferences", {}).items()
        ]

    return {
        "prompt": prompt,
        "skills_intent_map": "docs/SKILLS_INTENT_MAP.md",
        "recommended_features": [{"area": m[1], **m[2]} for m in matches[:3]],
        "matched_skills": matched_skills,
        "active_guard_rules": active_guard_rules,
        "db_quick_files": db_hits[:8],
        "matching_assets_detailed": asset_hits,
        "normalized_owner_rules": normalized_rules,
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


reinforce_profile = reinforce


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--init", action="store_true")
    ap.add_argument("--route", help="Route a user request to exact feature folders & files")
    ap.add_argument("--memory", action="store_true", help="Print owner_memory_timeline and owner_preferences")
    ap.add_argument("--reinforce-kind", default="preference")
    ap.add_argument("--reinforce-note", help="Append learned user preference or bug invariant")
    ap.add_argument("--evolve-json", help="Record verified outcome or regression via skill_evolution_engine")
    args = ap.parse_args()

    if args.init or not PROFILE_PATH.exists():
        save_profile(load_profile())
        print(f"Initialized {PROFILE_PATH}")
    if args.reinforce_note:
        reinforce(args.reinforce_kind, args.reinforce_note)
        print(f"Reinforced [{args.reinforce_kind}]: {args.reinforce_note}")
    if args.evolve_json:
        import skill_evolution_engine as _see
        print(json.dumps(_see.record_and_evolve(json.loads(args.evolve_json)), indent=2, ensure_ascii=False))
    if args.route and args.memory:
        payload = route_prompt(args.route)
        mem = get_memory_snapshot()
        payload["owner_preferences"] = mem["owner_preferences"]
        payload["owner_memory_timeline"] = mem["owner_memory_timeline"]
        print(json.dumps(payload, indent=2, ensure_ascii=False))
    elif args.route:
        print(json.dumps(route_prompt(args.route), indent=2, ensure_ascii=False))
    elif args.memory:
        print(json.dumps(get_memory_snapshot(), indent=2, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
