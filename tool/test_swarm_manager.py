#!/usr/bin/env python3
"""Unit tests for BAD GYM Ultra-Swarm Manager Engine (tool/swarm_manager.py)."""

import sqlite3
import tempfile
import unittest
from pathlib import Path

import sys
sys.path.insert(0, str(Path(__file__).resolve().parent))
import swarm_manager as sm  # noqa: E402


class SwarmManagerTest(unittest.TestCase):
    def setUp(self) -> None:
        self.tmp = tempfile.TemporaryDirectory()
        self.conn = sqlite3.connect(Path(self.tmp.name) / "swarm_test.db")
        sm.CHECKPOINT_DIR = Path(self.tmp.name) / "checkpoints"
        sm.DRIVE_MANIFEST_OUT = Path(self.tmp.name) / "drive_manifest.json"
        sm.seed_swarm(self.conn)

    def tearDown(self) -> None:
        self.conn.close()
        self.tmp.cleanup()

    def test_seeds_1000_plus_dormant_bots(self) -> None:
        status = sm.get_swarm_status(self.conn)
        self.assertGreaterEqual(status["total_bots"], 1000)
        self.assertEqual(status["dormant_bots"], status["total_bots"])
        self.assertEqual(status["active_bots"], 0)
        self.assertEqual(len(status["provider_slots"]), 7)

    def test_pinterest_dag_wakes_and_returns_all_bots_to_dormant(self) -> None:
        res = sm.wake_swarm_for_goal(self.conn, "Pinterest Liquid Glass design extract")
        self.assertTrue(res["ok"])
        self.assertEqual(res["bots_woken_and_slept"], 6)
        for rep in res["reports"]:
            self.assertEqual(rep["final_state"], "DORMANT")
            self.assertIn("why_woken", rep["identity"])
        status = sm.get_swarm_status(self.conn)
        self.assertEqual(status["active_bots"], 0)

    def test_multi_account_failover_hands_off_with_checkpoints(self) -> None:
        res = sm.simulate_failover_demo(self.conn)
        self.assertTrue(res["ok"])
        self.assertEqual(res["provider_used"], "local_zero_token")
        handed_from = [h["from_slot"] for h in res["handoffs"]]
        self.assertEqual(
            handed_from,
            ["antigem_slot_1", "antigem_slot_2", "antigem_slot_3", "openrouter_pool"],
        )
        self.assertTrue(Path(res["checkpoint"]).exists())

        # Verify coding tasks DO failover through opencode_pool too
        def _code_fail(slot_id: str, _cp: dict) -> tuple[bool, str, float]:
            if slot_id != "local_zero_token":
                return False, f"busy:{slot_id}", 5.0
            return True, "local ok", 100.0

        code_res = sm.execute_with_failover(self.conn, "sim_code_001", "Draft Dart widget", "code", _code_fail)
        self.assertTrue(code_res["ok"])
        self.assertIn("opencode_pool", [h["from_slot"] for h in code_res["handoffs"]])

    def test_taste_feedback_and_drive_manifest(self) -> None:
        sm.record_taste_feedback(self.conn, "pin_001", "apply", ["liquid_glass", "emerald"])
        r2 = sm.record_taste_feedback(self.conn, "pin_002", "skip", ["dark_clutter"])
        weights = {x["tag"]: x["weight"] for x in r2["top_preferences"]}
        self.assertGreater(weights["liquid_glass"], 0)
        self.assertLess(weights["dark_clutter"], 0)

        mf = sm.export_drive_manifest(self.conn)
        self.assertTrue(mf["ok"])
        self.assertEqual(mf["manifest"]["drive_target_folder"], "/MyDrive/BADGYM_AI_MEMORY/")


if __name__ == "__main__":
    unittest.main()
