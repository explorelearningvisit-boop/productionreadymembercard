#!/usr/bin/env python3
"""Compacts growing context logs and audits Tier 1/2 byte budgets.

Prevents context overflow across sessions:
- Audits Tier 1/2 docs so total active boot docs stay tiny (< 32 KB).
- When `--compact` is passed and `docs/AI_WORK_LOG.md` exceeds `--keep` bullets,
  moves older bullets cleanly into `docs/archive/AI_WORK_LOG_ARCHIVE.md`.
"""

from __future__ import annotations

import argparse
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
WORKLOG = ROOT / "docs" / "AI_WORK_LOG.md"
ARCHIVE = ROOT / "docs" / "archive" / "AI_WORK_LOG_ARCHIVE.md"

TIER1_DOCS = [
    "docs/AI_LIVING_CONTEXT.md",
    "docs/AI_WORK_LOG.md",
    "docs/AI_DISTILLED_KNOWLEDGE.md",
    "docs/AI_CODE_INDEX.md",
    "docs/LOW_TOKEN_AGENT_PLAYBOOK.md",
    "docs/LIVE_TOOL_EXTRACTION_LEDGER.md",
]


def compact_worklog(keep: int) -> str:
    if not WORKLOG.exists():
        return "AI_WORK_LOG.md missing."
    lines = WORKLOG.read_text(encoding="utf-8", errors="ignore").splitlines()
    header: list[str] = []
    entries: list[str] = []
    for ln in lines:
        if ln.strip().startswith("- ["):
            entries.append(ln)
        elif not entries:
            header.append(ln)
    if len(entries) <= keep:
        return f"No compaction needed ({len(entries)} entries <= keep={keep})."

    archived = entries[:-keep]
    kept = entries[-keep:]
    ARCHIVE.parent.mkdir(parents=True, exist_ok=True)
    existing = ARCHIVE.read_text(encoding="utf-8") if ARCHIVE.exists() else "# BAD GYM Work Log Archive\n\n"
    ARCHIVE.write_text(existing.rstrip() + "\n" + "\n".join(archived) + "\n", encoding="utf-8")
    WORKLOG.write_text("\n".join(header).rstrip() + "\n" + "\n".join(kept) + "\n", encoding="utf-8")
    return f"Archived {len(archived)} older entries -> {ARCHIVE.relative_to(ROOT)}; kept latest {len(kept)}."


def report_budget() -> None:
    print("=== Context Memory Budget ===")
    total = 0
    for rel in TIER1_DOCS:
        p = ROOT / rel
        sz = p.stat().st_size if p.exists() else 0
        total += sz
        status = "OK" if sz < 12000 else "HEAVY"
        print(f"  {rel:40s} {sz:6d} B  [{status}]")
    print(f"  TOTAL ACTIVE BOOT MEMORY: {total} B (~{total // 4} tokens)")


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--compact", action="store_true", help="Archive older AI_WORK_LOG bullets")
    parser.add_argument("--keep", type=int, default=25, help="Bullets to retain in AI_WORK_LOG.md")
    args = parser.parse_args()
    if args.compact:
        print(compact_worklog(args.keep))
    report_budget()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
