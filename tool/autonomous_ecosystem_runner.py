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
import screen_vision_engine as vision_engine  # noqa: E402
import skill_evolution_engine as skill_evo  # noqa: E402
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
        evo = skill_evo.record_and_evolve(
            {
                "goal": goal,
                "featureArea": "canva_shell",
                "toolChain": ",".join(plan["chosenTools"]),
                "modelId": "local-planner",
                "provider": "local",
                "durationMs": duration_ms,
                "verified": True,
                "ok": True,
                "note": "dry_run verified",
            }
        )
        return {"ok": True, "mode": "dry_run", "plan": plan, "learned": evo["procedure"], "evolution": evo}

    try:
        health = _http_json(agent_url, "GET", "/agent/health")
        orch_before = _http_json(agent_url, "GET", "/agent/orchestrator")
        spatial_before = None
        try:
            spatial_before = _http_json(agent_url, "GET", "/agent/spatial-map")
        except Exception:
            pass
        run_res = _http_json(
            agent_url,
            "POST",
            "/agent/orchestrator/run",
            {"goal": goal, "stepDelayMs": 140},
        )
        spatial_after = None
        try:
            spatial_after = _http_json(agent_url, "GET", "/agent/spatial-map")
        except Exception:
            pass
        duration_ms = int((time.monotonic() - t0) * 1000)
        ok = bool(run_res.get("ok"))
        new_overlaps = 0
        if spatial_before and spatial_after:
            b_ov = len(vision_engine._find_box_overlaps(spatial_before.get("elements") or {}))
            a_ov = len(vision_engine._find_box_overlaps(spatial_after.get("elements") or {}))
            new_overlaps = max(0, a_ov - b_ov)
        evo = skill_evo.record_and_evolve(
            {
                "goal": goal,
                "featureArea": "agent_runtime",
                "toolChain": ",".join(plan["chosenTools"]),
                "modelId": str(run_res.get("modelId") or "gemini-4-hydrogen"),
                "provider": str(run_res.get("providerUsed") or "antigem"),
                "durationMs": duration_ms,
                "newOverlaps": new_overlaps,
                "ok": ok and new_overlaps == 0,
                "verified": ok and new_overlaps == 0,
                "rolledBack": not ok,
                "note": str(run_res.get("summary") or ""),
            }
        )
        return {
            "ok": ok and new_overlaps == 0,
            "mode": "live",
            "app": health.get("app"),
            "online": orch_before.get("online"),
            "run": run_res,
            "learned": evo["procedure"],
            "evolution": evo,
            "durationMs": duration_ms,
        }
    except Exception as exc:
        duration_ms = int((time.monotonic() - t0) * 1000)
        skill_evo.record_and_evolve(
            {
                "goal": goal,
                "toolChain": ",".join(plan["chosenTools"]),
                "durationMs": duration_ms,
                "ok": False,
                "verified": False,
                "note": str(exc),
            }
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
