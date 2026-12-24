#!/usr/bin/env python3
"""Append a redacted, cross-agent BAD GYM work event and refresh its snapshot.

Usage example:
  python3 tool/ai_worklog.py --actor Codex --model unavailable \
    --kind validation --summary 'Studio widget suite started' \
    --command 'flutter test test/layout_debug_inspector_test.dart' \
    --result '78 cases observed; final process summary pending'

Never pass credentials or private user data. The script redacts common inline
secret assignments, serializes concurrent writers, and updates the top-level
living-context snapshot along with the append-only ledger.
"""

from __future__ import annotations

import argparse
import fcntl
import os
import re
from datetime import datetime
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
LOG = ROOT / "docs" / "AI_WORK_LOG.md"
LIVING = ROOT / "docs" / "AI_LIVING_CONTEXT.md"
START = "<!-- AI_WORKLOG_LATEST -->"
END = "<!-- /AI_WORKLOG_LATEST -->"
SECRET = re.compile(
    r"(?i)(\b(?:api[_-]?key|access[_-]?token|auth(?:orization)?|password|"
    r"passwd|secret|private[_-]?key)\b\s*(?:=|:)\s*)([^\s,;]+)"
)


def clean(value: str) -> str:
    value = SECRET.sub(r"\1[REDACTED]", value.strip())
    return value.replace("\r", " ").replace("\n", " ")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--actor", required=True, help="AI/tool/agent label")
    parser.add_argument("--model", required=True, help="Actual model, or 'not exposed'")
    parser.add_argument("--kind", required=True, help="user-request, edit, command, test, CI, device, handoff")
    parser.add_argument("--summary", required=True)
    parser.add_argument("--command", default="")
    parser.add_argument("--files", default="")
    parser.add_argument("--result", default="")
    parser.add_argument("--device", default="not checked")
    args = parser.parse_args()

    stamp = datetime.now().astimezone().strftime("%Y-%m-%d %H:%M:%S %Z")
    fields = [
        f"actor: {clean(args.actor)}; model: {clean(args.model)}; kind: {clean(args.kind)}",
        f"summary: {clean(args.summary)}",
    ]
    if args.command:
        fields.append(f"command: `{clean(args.command)}`")
    if args.files:
        fields.append(f"files: {clean(args.files)}")
    if args.result:
        fields.append(f"result: {clean(args.result)}")
    if args.device:
        fields.append(f"device: {clean(args.device)}")
    record = f"\n- [{stamp}] " + " | ".join(fields) + "\n"

    LOG.parent.mkdir(parents=True, exist_ok=True)
    with LOG.open("a+", encoding="utf-8") as stream:
        fcntl.flock(stream.fileno(), fcntl.LOCK_EX)
        stream.seek(0, os.SEEK_END)
        if stream.tell() == 0:
            stream.write(
                "# BAD GYM cross-agent work log\n\n"
                "Append-only operational ledger. Newest entries are at the bottom. "
                "For full chat transcripts, use the originating chat; this file "
                "stores actionable summaries and verifiable repository/device evidence.\n"
            )
        stream.write(record)
        stream.flush()
        os.fsync(stream.fileno())

    if LIVING.exists():
        raw = LIVING.read_text(encoding="utf-8")
        latest = (
            f"{START}\n"
            f"- Last work-log update: {stamp}\n"
            f"- Full append-only record: `docs/AI_WORK_LOG.md`\n"
            f"- Latest event: {clean(args.kind)} — {clean(args.summary)}\n"
            f"- The chat runtime cannot expose other chats or every tool/model "
            f"invocation automatically; agents append events with `python3 "
            f"tool/ai_worklog.py ...` after each meaningful action and at handoff.\n"
            f"{END}"
        )
        if START in raw and END in raw:
            before, rest = raw.split(START, 1)
            _, after = rest.split(END, 1)
            updated = before.rstrip() + "\n" + latest + after
        else:
            updated = raw.replace(
                "## 3. Recent Live Milestones (Auto-Updated)",
                "## 3. Recent Live Milestones (Auto-Updated)\n\n" + latest,
                1,
            )
        LIVING.write_text(updated, encoding="utf-8")
    print(f"Logged {stamp} -> {LOG.relative_to(ROOT)}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
