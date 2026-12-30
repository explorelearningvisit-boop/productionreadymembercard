#!/usr/bin/env python3
"""Unit tests for tool/ai_council.py persistent threads, rollover & fallback."""
from __future__ import annotations

import json
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import ai_council as ac  # noqa: E402


class AICouncilTests(unittest.TestCase):
    def test_parse_codex_jsonl_extracts_thread_and_tokens(self) -> None:
        raw = "\n".join(
            [
                json.dumps({"type": "thread.started", "thread_id": "01999999-aaaa-7bbb-8ccc-123456789abc"}),
                json.dumps({"type": "item.completed", "item": {"type": "agent_message", "text": '{"status":"DONE","final_answer":"ok"}'}}),
                json.dumps({"type": "turn.completed", "usage": {"input_tokens": 1200, "cached_input_tokens": 900, "output_tokens": 45}}),
            ]
        )
        parsed = ac.parse_codex_jsonl(raw)
        self.assertEqual(parsed["thread_id"], "01999999-aaaa-7bbb-8ccc-123456789abc")
        self.assertEqual(parsed["input_tokens"], 1200)
        self.assertEqual(parsed["cached_tokens"], 900)
        self.assertIn('"DONE"', parsed["text"])

    def test_build_codex_resume_command(self) -> None:
        cmd, env = ac.build_agent_cmd(
            "codex",
            "Next turn",
            model="gpt-6-luna",
            codex_profile_path="/tmp/c1",
            resume_thread_id="tid-123",
            json_events=True,
        )
        self.assertEqual(
            cmd,
            ["codex", "exec", "resume", "--skip-git-repo-check", "--json", "-c", 'model="gpt-6-luna"', "tid-123", "Next turn"],
        )
        self.assertEqual(env["CODEX_HOME"], "/tmp/c1")

    def test_thread_rollover_trigger(self) -> None:
        self.assertFalse(ac.needs_thread_rollover({"turns": 5, "input_tokens": 12000}))
        self.assertTrue(ac.needs_thread_rollover({"turns": 24, "input_tokens": 5000}))
        self.assertTrue(ac.needs_thread_rollover({"turns": 3, "input_tokens": 91000}))

    def test_two_way_loop_and_quota_fallback_to_luna(self) -> None:
        calls: list[str] = []

        def fake_runner(agent: str, prompt: str, **kwargs):
            calls.append(agent)
            if agent == "codex" and len([c for c in calls if c == "codex"]) == 1:
                return (
                    "ok",
                    10,
                    json.dumps(
                        {
                            "status": "CONTINUE",
                            "thought": "Ask agy first",
                            "assignments": [{"worker": "agy", "model": "gemini-4-hydrogen", "effort": "high", "task": "Edit glow"}],
                        }
                    ),
                    "tid-999",
                )
            if agent == "agy":
                return "quota_cooldown", 5, "429 resource_exhausted", ""
            if agent == "codex" and "TASK FROM HEAD:" in prompt:
                return "ok", 14, "Done via gpt-6-luna fallback", "tid-fb"
            self.assertIn("Done via gpt-6-luna fallback", prompt)
            return "ok", 9, json.dumps({"status": "DONE", "final_answer": "Completed cleanly", "assignments": []}), "tid-999"

        res = ac.run_council(
            "Test quota fallback",
            head="codex",
            workers=["agy", "local"],
            max_rounds=3,
            live=True,
            agent_url="http://127.0.0.1:1",
            runner=fake_runner,
        )
        self.assertEqual(res["thread_id"], "tid-999")
        self.assertEqual(calls, ["codex", "agy", "codex", "codex"])
        self.assertIn("Completed cleanly", res["final_answer"])
        fallback_turn = next(m for m in res["messages"] if m["role"] == "worker")
        self.assertEqual(fallback_turn["speaker"], "agy->codex(gpt-6-luna)")
        self.assertEqual(fallback_turn["model"], "gpt-6-luna")

    def test_dry_run_never_loops(self) -> None:
        res = ac.run_council("Plan check", head="codex", workers=["agy"], max_rounds=3, live=False, agent_url="http://127.0.0.1:1")
        self.assertEqual(res["mode"], "dry_run")
        self.assertEqual(res["rounds_used"], 2)

    def test_failed_worker_keeps_session_partial_even_if_head_says_done(self) -> None:
        def fake_runner(agent: str, prompt: str, **kwargs):
            if agent == "codex" and "SHARED CONVERSATION SO FAR" in prompt:
                if "(none yet" in prompt:
                    return "ok", 1, json.dumps({
                        "status": "CONTINUE",
                        "assignments": [{"worker": "agy", "task": "Inspect the image path"}],
                    }), "tid-partial"
                return "ok", 1, json.dumps({
                    "status": "DONE",
                    "final_answer": "Everything is complete.",
                    "assignments": [],
                }), "tid-partial"
            return "error", 1, "worker process failed", ""

        res = ac.run_council(
            "Check worker failure handling",
            head="codex",
            workers=["agy"],
            max_rounds=2,
            live=True,
            agent_url="http://127.0.0.1:1",
            runner=fake_runner,
        )
        self.assertFalse(res["ok"])
        self.assertEqual(res["state"], "partial")
        self.assertIn("agy (error) did not complete", res["final_answer"])


if __name__ == "__main__":
    unittest.main()
