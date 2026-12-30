#!/usr/bin/env python3
"""Unit tests for tool/ai_council.py (zero network, zero LLM quota)."""
from __future__ import annotations

import json
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import ai_council as ac  # noqa: E402


class AICouncilTests(unittest.TestCase):
    def test_two_way_head_worker_loop_stops_on_done(self) -> None:
        calls: list[tuple[str, str]] = []

        def fake_runner(agent: str, prompt: str, **kwargs) -> tuple[str, int, str]:
            calls.append((agent, prompt))
            if agent == "codex" and len([c for c in calls if c[0] == "codex"]) == 1:
                return (
                    "ok",
                    12,
                    json.dumps(
                        {
                            "status": "CONTINUE",
                            "thought": "Ask agy to inspect version",
                            "assignments": [{"worker": "agy", "model": "gemini-4-hydrogen", "effort": "high", "task": "Check version"}],
                        }
                    ),
                )
            if agent == "agy":
                return "ok", 18, "Version is 1.0.5+286 (verified)."
            self.assertIn("Version is 1.0.5+286", prompt)
            return (
                "ok",
                9,
                json.dumps(
                    {
                        "status": "DONE",
                        "thought": "Verified by agy",
                        "final_answer": "All clear: 1.0.5+286 confirmed automatically.",
                        "assignments": [],
                    }
                ),
            )

        res = ac.run_council(
            "Verify current version automatically",
            head="codex",
            workers=["agy", "opencode"],
            max_rounds=4,
            live=True,
            agent_url="http://127.0.0.1:1",
            runner=fake_runner,
        )
        self.assertTrue(res["ok"])
        self.assertEqual(res["rounds_used"], 2)
        self.assertEqual([c[0] for c in calls], ["codex", "agy", "codex"])
        self.assertIn("1.0.5+286", res["final_answer"])

    def test_parse_head_decision_rejects_disallowed_worker(self) -> None:
        raw = '{"status":"CONTINUE","assignments":[{"worker":"hacker","task":"bad"},{"worker":"opencode","task":"good"}]}'
        d = ac.parse_head_decision(raw, ["agy", "opencode"])
        self.assertEqual(len(d["assignments"]), 1)
        self.assertEqual(d["assignments"][0]["worker"], "opencode")

    def test_dry_run_never_loops_past_two_turns(self) -> None:
        res = ac.run_council("Plan check", head="codex", workers=["agy"], max_rounds=3, live=False, agent_url="http://127.0.0.1:1")
        self.assertEqual(res["mode"], "dry_run")
        self.assertEqual(res["rounds_used"], 2)
        self.assertEqual(len(res["messages"]), 3)


if __name__ == "__main__":
    unittest.main()
