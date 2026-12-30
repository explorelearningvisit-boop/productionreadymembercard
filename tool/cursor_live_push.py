#!/usr/bin/env python3
"""Push real multi-cursor AI agent events onto the live `283 BADGYM` canvas (`:8766`).

Lets any authorized AI agent (`AGY#1`, `Claude`, `Codex`, `OpenCode`, `0-Tok`,
or `tool/swarm_manager.py`) visibly wake, glide, announce dynamic intentions,
hand off to sibling bots, pause, park, and sleep on the real phone screen.

Usage:
  python3 tool/cursor_live_push.py --bot-id agy_gfx --role graphic --slot AGY#1 --intent "Cropping H2R cutout" --target Attend --phase mutating
  python3 tool/cursor_live_push.py --swarm-demo
"""
from __future__ import annotations

import argparse
import json
import time
import urllib.error
import urllib.request

DEFAULT_AGENT_URL = "http://127.0.0.1:8766"


def push_cursor_event(payload: dict, base_url: str = DEFAULT_AGENT_URL) -> dict:
    url = f"{base_url.rstrip('/')}/agent/cursor-event"
    req = urllib.request.Request(
        url,
        data=json.dumps(payload).encode("utf-8"),
        headers={"Content-Type": "application/json"},
        method="POST",
    )
    try:
        with urllib.request.urlopen(req, timeout=4) as resp:
            return json.loads(resp.read().decode("utf-8"))
    except urllib.error.URLError as exc:
        return {"ok": False, "error": f"App :8766 unreachable: {exc}"}


def run_multi_model_handoff_demo(base_url: str = DEFAULT_AGENT_URL) -> list[dict]:
    steps = [
        {"botId": "agy_pin", "role": "pin", "modelSlot": "AGY#1", "intent": "Reading H2R poster DNA", "target": "Attend", "phase": "inspecting", "ttlSec": 10},
        {"botId": "claude_pal", "role": "palette", "modelSlot": "Claude", "intent": "Sampling emerald glass tint", "target": "CheckIn", "phase": "inspecting", "ttlSec": 10},
        {"botId": "codex_str", "role": "stroke", "modelSlot": "Codex", "intent": "Border 1.0 -> 2.0dp", "target": "PassFrame", "phase": "mutating", "ttlSec": 10},
        {"botId": "oc_lay", "role": "layout", "modelSlot": "OpenCode", "intent": "Checking 360dp collision", "target": "Workout", "phase": "verifying", "ttlSec": 10},
    ]
    out = []
    for s in steps:
        out.append(push_cursor_event(s, base_url=base_url))
        time.sleep(0.35)
    return out


def main() -> int:
    parser = argparse.ArgumentParser(description="Push live AI cursor events to 283 BADGYM :8766")
    parser.add_argument("--url", default=DEFAULT_AGENT_URL)
    parser.add_argument("--bot-id", default="cli_bot_01")
    parser.add_argument("--role", default="manager")
    parser.add_argument("--slot", default="AGY#1")
    parser.add_argument("--intent", default="Analyzing dashboard")
    parser.add_argument("--detail", default="")
    parser.add_argument("--target", default="PassFrame")
    parser.add_argument("--phase", default="inspecting")
    parser.add_argument("--handoff-to", default="")
    parser.add_argument("--message", default="")
    parser.add_argument("--ttl", type=float, default=8.0)
    parser.add_argument("--swarm-demo", action="store_true")
    args = parser.parse_args()

    if args.swarm_demo:
        print(json.dumps(run_multi_model_handoff_demo(args.url), indent=2))
        return 0

    payload = {
        "botId": args.bot_id,
        "role": args.role,
        "modelSlot": args.slot,
        "intent": args.intent,
        "detail": args.detail,
        "target": args.target,
        "phase": args.phase,
        "ttlSec": args.ttl,
    }
    if args.handoff_to:
        payload["handoffTo"] = args.handoff_to
    if args.message:
        payload["message"] = args.message

    res = push_cursor_event(payload, base_url=args.url)
    print(json.dumps(res, indent=2))
    return 0 if res.get("ok") else 1


if __name__ == "__main__":
    raise SystemExit(main())
