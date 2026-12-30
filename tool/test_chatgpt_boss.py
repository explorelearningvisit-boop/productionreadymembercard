#!/usr/bin/env python3
"""Unit tests for tool/chatgpt_boss.py (zero network, zero LLM quota)."""
from __future__ import annotations

import tempfile
import unittest
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent))
import chatgpt_boss as cb  # noqa: E402


class ChatGPTBossTests(unittest.TestCase):
    def test_parse_fenced_plan_from_prose(self) -> None:
        raw = """
Sure! Here is the plan for your team:
```json
{
  "summary": "Polish PassFrame glow and verify contrast",
  "tasks": [
    {"id": "t1", "title": "Route symbols", "worker": "local", "effort": "low", "goal": "route PassFrame"},
    {"id": "t2", "title": "Update glow", "worker": "agy", "model": "gemini-4-hydrogen", "effort": "high", "role": "ux", "goal": "tune border"}
  ]
}
```
Let me know once workers finish!
"""
        summary, tasks = cb.parse_mission_plan(raw)
        self.assertEqual(summary, "Polish PassFrame glow and verify contrast")
        self.assertEqual(len(tasks), 2)
        self.assertEqual(tasks[1].worker, "agy")
        self.assertEqual(tasks[1].model, "gemini-4-hydrogen")
        self.assertEqual(tasks[1].effort, "high")

    def test_rejects_unknown_worker(self) -> None:
        with self.assertRaises(ValueError):
            cb.parse_mission_plan({"summary": "bad", "tasks": [{"worker": "evil_shell", "goal": "rm -rf"}]})

    def test_build_worker_command_flags(self) -> None:
        t_agy = cb.MissionTask("1", "UX", "agy", "fix layout", model="gemini-4-hydrogen", effort="xhigh")
        cmd_agy, _ = cb.build_worker_command(t_agy, timeout_s=90)
        self.assertEqual(cmd_agy, ["agy", "--print", "--print-timeout=90s", "--model", "gemini-4-hydrogen", "--effort", "xhigh", "fix layout"])

        t_oc = cb.MissionTask("2", "Copy", "opencode", "tighten copy", model="muse-ember-1.1-free")
        cmd_oc, _ = cb.build_worker_command(t_oc)
        self.assertEqual(cmd_oc, ["opencode", "run", "--model", "muse-ember-1.1-free", "tighten copy"])

        t_cx = cb.MissionTask("3", "Plan", "codex", "review diff", model="o3")
        cmd_cx, env_cx = cb.build_worker_command(t_cx, codex_profile={"slot": "codex#2", "path": "/tmp/codex2"})
        self.assertEqual(cmd_cx, ["codex", "exec", "-c", 'model="o3"', "review diff"])
        self.assertEqual(env_cx["CODEX_HOME"], "/tmp/codex2")

    def test_discover_codex_profiles(self) -> None:
        with tempfile.TemporaryDirectory() as td:
            home = Path(td)
            (home / ".codex").mkdir()
            (home / ".codex-acc2").mkdir()
            (home / ".codex-acc2" / "config.toml").write_text("model = 'o3'\n", encoding="utf-8")
            profiles = cb.discover_codex_profiles(home)
            self.assertEqual(len(profiles), 2)
            self.assertEqual(profiles[0]["slot"], "codex#1")
            self.assertEqual(profiles[1]["slot"], "codex#2")
            self.assertTrue(profiles[1]["configured"])

    def test_dry_run_mission_and_feedback_report(self) -> None:
        plan = {
            "summary": "Check PassFrame across 3 workers",
            "tasks": [
                {"id": "a", "title": "Route", "worker": "local", "goal": "find PassFrame"},
                {"id": "b", "title": "Design", "worker": "agy", "model": "gemini-4-hydrogen", "effort": "high", "goal": "polish"},
                {"id": "c", "title": "Alt copy", "worker": "opencode", "model": "muse-ember-1.1-free", "goal": "rewrite"},
            ],
        }
        report = cb.execute_mission("check", plan_text=plan, live=False, agent_url="http://127.0.0.1:1")
        self.assertTrue(report["ok"])
        self.assertEqual(report["mode"], "dry_run")
        self.assertEqual(len(report["results"]), 3)
        self.assertIn("agy:gemini-4-hydrogen", report["feedback_markdown"])


if __name__ == "__main__":
    unittest.main()
