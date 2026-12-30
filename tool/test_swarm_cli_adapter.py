#!/usr/bin/env python3
"""Unit tests for Phase 3 authorized multi-CLI adapter (zero tokens, <1s)."""
from __future__ import annotations

import sqlite3
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(REPO_ROOT / "tool"))

import swarm_cli_adapter as sca  # noqa: E402
import swarm_manager as sm  # noqa: E402


class SwarmCliAdapterTest(unittest.TestCase):
    def setUp(self) -> None:
        self._tmp = tempfile.TemporaryDirectory()
        self._orig_cp = sm.CHECKPOINT_DIR
        sm.CHECKPOINT_DIR = Path(self._tmp.name) / "cp"
        self.conn = sqlite3.connect(":memory:")
        sm.init_swarm_schema(self.conn)
        sm.seed_swarm(self.conn)

    def tearDown(self) -> None:
        self.conn.close()
        sm.CHECKPOINT_DIR = self._orig_cp
        self._tmp.cleanup()

    def test_probe_never_crashes_and_local_ready(self) -> None:
        probes = {p.slot_id: p for p in sca.probe_adapters()}
        self.assertIn("local_zero_token", probes)
        self.assertTrue(probes["local_zero_token"].ready)
        self.assertIn("antigem_slot_1", probes)
        self.assertIn("opencode_pool", probes)

    def test_quota_error_classifier(self) -> None:
        self.assertTrue(sca.is_quota_or_limit_error("HTTP 429 Too Many Requests"))
        self.assertTrue(sca.is_quota_or_limit_error("RESOURCE_EXHAUSTED: quota exceeded"))
        self.assertTrue(sca.is_quota_or_limit_error("Insufficient credit balance"))
        self.assertFalse(sca.is_quota_or_limit_error("ok: audited 5 widgets"))

    def test_live_failover_rotates_on_429_to_local_zero_token(self) -> None:
        fake_probes = [
            sca.AdapterProbe("antigem_slot_1", "agy", True, True, True, "ok"),
            sca.AdapterProbe("antigem_slot_2", "claude", True, True, True, "ok"),
            sca.AdapterProbe("antigem_slot_3", "codex", True, False, False, "missing"),
            sca.AdapterProbe("opencode_pool", "opencode", True, True, True, "ok"),
            sca.AdapterProbe("openrouter_pool", "env:OPENROUTER_API_KEY", False, False, False, "unset"),
            sca.AdapterProbe("colab_gpu", "colab", True, False, False, "unset"),
            sca.AdapterProbe("local_zero_token", "python3 tool/ai_harness.py", True, True, True, "ok"),
        ]
        calls: list[str] = []

        def fake_subproc(cmd, **_kwargs):
            calls.append(cmd[0])
            if cmd[0] == "agy":
                return subprocess.CompletedProcess(cmd, 1, "", "429 rate limit reached")
            if cmd[0] == "claude":
                return subprocess.CompletedProcess(cmd, 1, "", "insufficient credit")
            if cmd[0] == "opencode":
                return subprocess.CompletedProcess(cmd, 0, "ok: opencode completed", "")
            return subprocess.CompletedProcess(cmd, 0, "ok", "")

        runner = sca.build_cli_runner(
            live=True,
            timeout_s=15,
            probes=fake_probes,
            subproc_fn=fake_subproc,
        )
        res = sm.execute_with_failover(
            self.conn,
            "t_cli_failover",
            "canva rail contrast",
            "code",
            runner,
        )
        self.assertTrue(res["ok"])
        self.assertEqual(res["provider_used"], "opencode_pool")
        self.assertEqual(calls, ["agy", "claude", "opencode"])
        self.assertEqual(len(res["handoffs"]), 3)  # agy + claude + codex not ready

    def test_dry_run_verifies_without_spawning_external_cli(self) -> None:
        fake_probes = [
            sca.AdapterProbe("antigem_slot_1", "agy", True, True, True, "ok"),
            sca.AdapterProbe("local_zero_token", "python3 tool/ai_harness.py", True, True, True, "ok"),
        ]
        spawned = False

        def fail_if_called(*_a, **_kw):
            nonlocal spawned
            spawned = True
            raise AssertionError("Must not invoke external CLI in dry-run")

        runner = sca.build_cli_runner(live=False, probes=fake_probes, subproc_fn=fail_if_called)
        res = sm.execute_with_failover(
            self.conn,
            "t_dry",
            "studio button spacing",
            "code",
            runner,
        )
        self.assertTrue(res["ok"])
        self.assertFalse(spawned)
        self.assertEqual(res["provider_used"], "antigem_slot_1")


if __name__ == "__main__":
    unittest.main()
