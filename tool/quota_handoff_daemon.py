#!/usr/bin/env python3
"""Zero-Token Quota Handoff Checkpoint & Termux Wakeup Daemon.

Sanctioned multi-agent continuity manager:
- Saves compact session checkpoints (`.antigem/swarm_checkpoints/LIVE_HANDOFF.json`)
  before context fills or when Antigravity quota drops <= 10%.
- Never bypasses Google OAuth/account locks; instead notifies the user via
  `termux-notification` when an account swap or quota reset is ready (>= 50%),
  and routes background continuation tasks to healthy Codex / OpenCode / OpenRouter
  models per `docs/MODEL_ROUTING_POLICY.json`.
"""
from __future__ import annotations

import argparse
import json
import shutil
import subprocess
import sys
import time
from pathlib import Path
from typing import Any

REPO_ROOT = Path(__file__).resolve().parents[1]
TOOL_DIR = Path(__file__).resolve().parent
if str(TOOL_DIR) not in sys.path:
    sys.path.insert(0, str(TOOL_DIR))

import provider_quota_guard as pqg  # noqa: E402

HANDOFF_PATH = REPO_ROOT / ".antigem" / "swarm_checkpoints" / "LIVE_HANDOFF.json"


def _git_head() -> str:
    try:
        return subprocess.check_output(
            ["git", "log", "-n", "1", "--oneline"],
            cwd=REPO_ROOT,
            stderr=subprocess.DEVNULL,
            text=True,
        ).strip()
    except Exception:
        return "unknown"


def save_handoff(
    *,
    goal: str,
    completed: list[str],
    next_steps: list[str],
    active_account: str = "",
    active_chat_note: str = "",
) -> dict[str, Any]:
    HANDOFF_PATH.parent.mkdir(parents=True, exist_ok=True)
    route = pqg.select_best_provider("code_fix")
    payload = {
        "savedAtUtc": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()),
        "gitHead": _git_head(),
        "goal": goal,
        "completed": completed[-8:],
        "nextSteps": next_steps[:8],
        "activeAccount": active_account,
        "activeChatNote": active_chat_note,
        "recommendedFallback": {
            "provider": route.get("selectedProvider"),
            "agent": route.get("selectedAgent"),
            "model": route.get("selectedModel"),
            "handoffRequired": route.get("handoffRequired", False),
        },
    }
    HANDOFF_PATH.write_text(json.dumps(payload, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    return payload


def load_handoff() -> dict[str, Any]:
    if not HANDOFF_PATH.exists():
        return {"ok": False, "message": "No LIVE_HANDOFF.json saved yet"}
    return json.loads(HANDOFF_PATH.read_text(encoding="utf-8"))


def check_handoff_status() -> dict[str, Any]:
    matrix = pqg.get_health_matrix()
    rows = {r["providerId"]: r for r in (matrix.get("providers") or [])}
    agy = rows.get("antigem_gemini") or {}
    agy_pct = float(agy.get("pctRemaining") or 0.0)
    needs_handoff = agy_pct <= 30.0

    best_code = pqg.select_best_provider("code_fix")
    best_vision = pqg.select_best_provider("vision_inspect")
    best_think = pqg.select_best_provider("deep_thinking")
    return {
        "ok": True,
        "antigravityPct": agy_pct,
        "handoffRequired": needs_handoff,
        "readyForResume": agy_pct >= 50.0,
        "nextRoutes": {
            "deep_thinking": best_think.get("selectedModel"),
            "code_fix": best_code.get("selectedModel"),
            "vision_inspect": best_vision.get("selectedModel"),
        },
        "handoffFile": str(HANDOFF_PATH.relative_to(REPO_ROOT)),
    }


def _notify_termux(title: str, content: str) -> None:
    notif = shutil.which("termux-notification")
    if notif:
        try:
            subprocess.run(
                [notif, "--id", "badgym_quota_watch", "--title", title, "--content", content],
                stdin=subprocess.DEVNULL,
                capture_output=True,
                timeout=5,
            )
            return
        except Exception:
            pass
    ws_db = REPO_ROOT / ".workstation" / "workstation.db"
    if ws_db.exists():
        try:
            import sqlite3
            with sqlite3.connect(str(ws_db), timeout=5) as conn:
                conn.execute(
                    "INSERT INTO events (ts, category, level, message) VALUES (?, ?, ?, ?)",
                    (time.time(), "quota_handoff", "warn", f"{title}: {content}"[:280]),
                )
                conn.commit()
        except Exception:
            pass


def watch_loop(*, interval_sec: int = 60, max_cycles: int = 120) -> int:
    """Zero-token Termux loop watching quota matrix & alerting when >=50% or <=10%."""
    for _ in range(max_cycles):
        status = check_handoff_status()
        if status["handoffRequired"]:
            _notify_termux(
                "BAD GYM Quota <=30%",
                f"Switch Antigravity account in UI or continue on {status['nextRoutes']['code_fix']}",
            )
        elif status["readyForResume"] and HANDOFF_PATH.exists():
            _notify_termux(
                "BAD GYM Antigravity Ready (>=50%)",
                f"Quota {status['antigravityPct']}% ready — resume from LIVE_HANDOFF.json",
            )
            return 0
        time.sleep(max(5, interval_sec))
    return 0


def main() -> int:
    ap = argparse.ArgumentParser(description="Sanctioned Quota Handoff & Termux Wakeup")
    ap.add_argument("--status", action="store_true")
    ap.add_argument("--load", action="store_true")
    ap.add_argument("--save", action="store_true")
    ap.add_argument("--goal", default="")
    ap.add_argument("--completed", action="append", default=[])
    ap.add_argument("--next", dest="next_steps", action="append", default=[])
    ap.add_argument("--account", default="")
    ap.add_argument("--watch", action="store_true")
    ap.add_argument("--interval", type=int, default=60)
    ap.add_argument("--max-cycles", type=int, default=120)
    args = ap.parse_args()

    if args.save:
        print(
            json.dumps(
                save_handoff(
                    goal=args.goal or "Active BAD GYM task",
                    completed=args.completed,
                    next_steps=args.next_steps,
                    active_account=args.account,
                ),
                indent=2,
                ensure_ascii=False,
            )
        )
        return 0
    if args.load:
        print(json.dumps(load_handoff(), indent=2, ensure_ascii=False))
        return 0
    if args.watch:
        return watch_loop(interval_sec=args.interval, max_cycles=args.max_cycles)
    print(json.dumps(check_handoff_status(), indent=2, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
