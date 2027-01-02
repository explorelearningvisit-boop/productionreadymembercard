#!/usr/bin/env python3
"""Compact cross-tool context synchronizer for BAD GYM.

Run `python3 tool/ai_context_sync.py` at the start of any AI session to get a
verified snapshot of git state, pubspec version/dependencies, staged phone APK,
recent cross-agent ledger events, redesign stage status, and the Tier 1/2/3
reading order without scanning bulky archive files.
"""

from __future__ import annotations

import re
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
PUBSPEC = ROOT / "pubspec.yaml"
WORKLOG = ROOT / "docs" / "AI_WORK_LOG.md"
PLAN = ROOT / "docs" / "ECOSYSTEM_REDESIGN_PLAN.md"
MATRIX = ROOT / "docs" / "PROVIDER_HEALTH_MATRIX.json"
BUILD_INFO = Path("/sdcard/Download/BADGYM_APP/BUILD_INFO.txt")


def run(cmd: list[str]) -> str:
    try:
        out = subprocess.check_output(cmd, cwd=ROOT, stderr=subprocess.DEVNULL, text=True)
        return out.strip()
    except Exception:
        return "unavailable"


def parse_pubspec() -> tuple[str, list[str]]:
    if not PUBSPEC.exists():
        return ("unknown", [])
    text = PUBSPEC.read_text(encoding="utf-8", errors="ignore")
    ver_match = re.search(r"^version:\s*(\S+)", text, re.MULTILINE)
    version = ver_match.group(1) if ver_match else "unknown"
    deps: list[str] = []
    in_deps = False
    for line in text.splitlines():
        if re.match(r"^dependencies:\s*$", line):
            in_deps = True
            continue
        if in_deps:
            if line and not line.startswith(" "):
                break
            m = re.match(r"^  ([a-zA-Z0-9_]+):\s*", line)
            if m and m.group(1) != "flutter":
                deps.append(m.group(1))
    return (version, deps)


def tail_worklog(limit: int = 5) -> list[str]:
    if not WORKLOG.exists():
        return ["(docs/AI_WORK_LOG.md missing)"]
    entries = [ln.strip() for ln in WORKLOG.read_text(encoding="utf-8", errors="ignore").splitlines() if ln.strip().startswith("- [")]
    return entries[-limit:] if entries else ["(no entries yet)"]


def plan_stages() -> list[str]:
    if not PLAN.exists():
        return ["(docs/ECOSYSTEM_REDESIGN_PLAN.md missing)"]
    lines = PLAN.read_text(encoding="utf-8", errors="ignore").splitlines()
    phases = [ln.strip() for ln in lines if re.match(r"^###\s+(?:P\d+|Stage)\b|^-\s+\[[ xX~]\]", ln.strip())]
    return phases[:18]


def main() -> int:
    branch = run(["git", "branch", "--show-current"])
    head = run(["git", "log", "-n", "1", "--oneline"])
    dirty = run(["git", "status", "--short"])
    dirty_count = len([ln for ln in dirty.splitlines() if ln.strip()]) if dirty != "unavailable" else -1
    version, deps = parse_pubspec()

    print("=== BAD GYM AI CONTEXT SYNC ===")
    print(f"Branch: {branch}")
    print(f"HEAD: {head}")
    print(f"Dirty files: {dirty_count}")
    print(f"pubspec version: {version}")
    print(f"Key deps ({len(deps)}): {', '.join(deps)}")

    if BUILD_INFO.exists():
        info = " | ".join(ln.strip() for ln in BUILD_INFO.read_text(encoding="utf-8", errors="ignore").splitlines() if ln.strip())
        print(f"Phone APK staged: {info}")
    else:
        print("Phone APK staged: none at /sdcard/Download/BADGYM_APP/BUILD_INFO.txt")

    print("\n--- Latest Work Log Entries (docs/AI_WORK_LOG.md) ---")
    for entry in tail_worklog(5):
        print(entry[:260] + ("..." if len(entry) > 260 else ""))

    print("\n--- Redesign Plan Stages (docs/ECOSYSTEM_REDESIGN_PLAN.md) ---")
    for st in plan_stages():
        print(st)

    if MATRIX.exists():
        try:
            import json
            mdata = json.loads(MATRIX.read_text(encoding="utf-8"))
            summary = [
                f"{p.get('providerId')}={p.get('status')}({p.get('pctRemaining')}%)"
                for p in (mdata.get("providers") or [])
            ]
            print(f"\n--- Provider Quotas ({mdata.get('updatedAtUtc', '')}) ---\n" + " | ".join(summary))
        except Exception:
            pass

    try:
        import quota_handoff_daemon as qhd
        bloat = qhd.inspect_session_bloat()
        if bloat.get("rotateRecommended"):
            kb = int(bloat.get("activeTranscriptBytes", 0) // 1024)
            imgs = int(bloat.get("imageAttachmentCount", 0))
            print(
                f"\n[QUOTA GUARD: {bloat.get('status')}] Active transcript={kb} KB, images={imgs}, "
                f"skills={bloat.get('skillCount', 0)}. Open a fresh Flash/OpenCode chat from LIVE_HANDOFF.json!"
            )
    except Exception:
        pass

    print(
        "\n--- Layered Reading Order (Do NOT read archives first) ---\n"
        "0. MANDATORY FAST BOOT: Read `docs/AI_BOOT_CHEATSHEET.md` (<2 KB) + `docs/SKILLS_INTENT_MAP.md` FIRST -> "
        "open matching `.agents/skills/<skill>/SKILL.md` (17 skills installed). Full manual: `docs/AI_MASTER_OPERATING_SYSTEM.md`.\n"
        "1. Tier 1 (Latest): docs/AI_LIVING_CONTEXT.md, docs/AI_CODE_INDEX.md, "
        "docs/LOW_TOKEN_AGENT_PLAYBOOK.md, docs/AI_WORK_LOG.md (tail), "
        "DESIGN.md (top 2026-12-24), docs/ECOSYSTEM_REDESIGN_PLAN.md\n"
        "2. Tier 2 (Distilled): docs/AI_DISTILLED_KNOWLEDGE.md\n"
        "3. Symbol Jump (Zero-Token): `python3 tool/ai_symbol_index.py --find <name>` & "
        "`python3 tool/ai_context_compactor.py --compact`\n"
        "4. CI Wait Rule: run `bash tool/ci_watch_and_stage.sh <run_id>` (zero LLM polling)"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
