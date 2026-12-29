#!/usr/bin/env python3
"""
Bi-directional Cloud <-> Mobile AntiGem Handoff Ledger.

Records which environment (phone or codespace) executed last, active branch/SHA,
active conversation ID, summary, and next steps into docs/CLOUD_MOBILE_HANDOFF.json
so the other environment resumes seamlessly without losing context or draining mobile data.
"""
from __future__ import annotations

import argparse
import json
import subprocess
from datetime import datetime, timezone
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
HANDOFF_FILE = ROOT / "docs" / "CLOUD_MOBILE_HANDOFF.json"


def git_out(*args: str) -> str:
    res = subprocess.run(["git", *args], cwd=ROOT, text=True, capture_output=True)
    return res.stdout.strip() if res.returncode == 0 else ""


def load_handoff() -> dict:
    if HANDOFF_FILE.exists():
        try:
            return json.loads(HANDOFF_FILE.read_text(encoding="utf-8"))
        except Exception:
            pass
    return {}


def main() -> int:
    p = argparse.ArgumentParser()
    p.add_argument("--source", choices=["phone", "codespace"], required=True)
    p.add_argument("--conversation-id", default="")
    p.add_argument("--summary", default="")
    p.add_argument("--next-steps", default="")
    p.add_argument("--reason", default="checkpoint")
    p.add_argument("--push", action="store_true")
    args = p.parse_args()

    prev = load_handoff()
    data = {
        "schema": 1,
        "last_executor": args.source,
        "updated_at_utc": datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
        "branch": git_out("branch", "--show-current") or prev.get("branch", "grok/purple-neon-member-dashboard"),
        "head_sha": git_out("rev-parse", "--short", "HEAD") or prev.get("head_sha", ""),
        "conversation_id": args.conversation_id or prev.get("conversation_id", ""),
        "summary": args.summary or prev.get("summary", ""),
        "next_steps": args.next_steps or prev.get("next_steps", ""),
        "reason": args.reason,
        "execution_policy": {
            "phone_prompt": "execute_on_phone_unless_cloud_requested",
            "cloud_prompt": "execute_on_codespace_only",
            "mobile_data_guard": "never_auto_pull_heavy_cloud_dbs_on_metered_data",
        },
    }
    HANDOFF_FILE.parent.mkdir(parents=True, exist_ok=True)
    HANDOFF_FILE.write_text(json.dumps(data, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print(json.dumps({"ok": True, "handoff": str(HANDOFF_FILE), "last_executor": data["last_executor"], "head_sha": data["head_sha"]}))

    if args.push:
        subprocess.run(["git", "add", str(HANDOFF_FILE.relative_to(ROOT))], cwd=ROOT, check=False)
        st = git_out("status", "--porcelain", str(HANDOFF_FILE.relative_to(ROOT)))
        if st:
            subprocess.run(
                ["git", "commit", "-m", f"chore(handoff): {args.source} checkpoint ({args.reason}) [skip ci]"],
                cwd=ROOT,
                check=False,
            )
            subprocess.run(["git", "push", "origin", data["branch"]], cwd=ROOT, check=False)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
