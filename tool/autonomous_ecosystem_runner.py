#!/usr/bin/env python3
"""Autonomous Ecosystem Coordinator connecting SQLite Knowledge Graph,
Tool Registry, In-App Master Orchestrator (:8766), Visual Diff & Region Diff.
"""
from __future__ import annotations

import argparse
import json
import sys
import time
import urllib.request
from pathlib import Path
from typing import Any

TOOL_DIR = Path(__file__).resolve().parent
if str(TOOL_DIR) not in sys.path:
    sys.path.insert(0, str(TOOL_DIR))

import ai_repo_db as repo_db  # noqa: E402
import tool_registry  # noqa: E402

DEFAULT_AGENT = "http://127.0.0.1:8766"


def _http_json(base: str, method: str, path: str, body: dict[str, Any] | None = None) -> dict[str, Any]:
    data = json.dumps(body).encode("utf-8") if body is not None else None
    headers = {"Content-Type": "application/json"} if body is not None else {}
    req = urllib.request.Request(f"{base.rstrip('/')}{path}", data=data, headers=headers, method=method)
    with urllib.request.urlopen(req, timeout=12) as resp:
        return json.loads(resp.read().decode("utf-8"))


def plan_autonomous_goal(goal: str) -> dict[str, Any]:
    tools = tool_registry.search_tools("")
    prior = repo_db.find_learned_procedures(goal, limit=3)
    lower = goal.lower()
    chosen_tools = ["ai_repo_db", "agent_live_runtime", "vision_region_diff"]
    if "contrast" in lower or "style" in lower or "audit" in lower:
        chosen_tools.append("studio_value_auditor")
    return {
        "goal": goal,
        "availableToolCount": len(tools),
        "recalledMemories": len(prior),
        "chosenTools": chosen_tools,
        "priorBestPlan": prior[0]["plan_json"] if prior else None,
    }


def run_autonomous_goal(
    goal: str,
    *,
    agent_url: str = DEFAULT_AGENT,
    dry_run: bool = False,
) -> dict[str, Any]:
    t0 = time.monotonic()
    plan = plan_autonomous_goal(goal)
    if dry_run:
        duration_ms = int((time.monotonic() - t0) * 1000)
        learned = repo_db.record_procedure_outcome(
            goal,
            tool_chain=",".join(plan["chosenTools"]),
            plan_json=json.dumps(plan),
            ok=True,
            duration_ms=duration_ms,
            note="dry_run verified",
        )
        return {"ok": True, "mode": "dry_run", "plan": plan, "learned": learned}

    try:
        health = _http_json(agent_url, "GET", "/agent/health")
        orch_before = _http_json(agent_url, "GET", "/agent/orchestrator")
        run_res = _http_json(
            agent_url,
            "POST",
            "/agent/orchestrator/run",
            {"goal": goal, "stepDelayMs": 140},
        )
        duration_ms = int((time.monotonic() - t0) * 1000)
        ok = bool(run_res.get("ok"))
        learned = repo_db.record_procedure_outcome(
            goal,
            tool_chain=",".join(plan["chosenTools"]),
            plan_json=json.dumps({"tasks": plan["chosenTools"], "diffs": list((run_res.get("diffs") or {}).keys())}),
            ok=ok,
            duration_ms=duration_ms,
            note=str(run_res.get("summary") or ""),
        )
        return {
            "ok": ok,
            "mode": "live",
            "app": health.get("app"),
            "online": orch_before.get("online"),
            "run": run_res,
            "learned": learned,
            "durationMs": duration_ms,
        }
    except Exception as exc:
        duration_ms = int((time.monotonic() - t0) * 1000)
        repo_db.record_procedure_outcome(
            goal,
            tool_chain=",".join(plan["chosenTools"]),
            plan_json=json.dumps(plan),
            ok=False,
            duration_ms=duration_ms,
            note=str(exc),
        )
        return {"ok": False, "mode": "live", "error": str(exc), "plan": plan}


def main() -> int:
    ap = argparse.ArgumentParser(description="Autonomous BAD GYM Ecosystem Coordinator")
    ap.add_argument("--goal", required=True)
    ap.add_argument("--agent-url", default=DEFAULT_AGENT)
    ap.add_argument("--dry-run", action="store_true")
    args = ap.parse_args()
    res = run_autonomous_goal(args.goal, agent_url=args.agent_url, dry_run=args.dry_run)
    print(json.dumps(res, indent=2))
    return 0 if res.get("ok") else 1


if __name__ == "__main__":
    raise SystemExit(main())
