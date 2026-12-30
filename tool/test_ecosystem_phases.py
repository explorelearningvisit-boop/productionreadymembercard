#!/usr/bin/env python3
"""Unit tests for Tool Registry, Sandbox Tool Runner & Region Vision Diff."""
from __future__ import annotations

import json
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import ai_repo_db as ard  # noqa: E402
import autonomous_ecosystem_runner as aer  # noqa: E402
import sandbox_tool_runner as strun  # noqa: E402
import tool_registry as tr  # noqa: E402
import vision_region_diff as vrd  # noqa: E402


class EcosystemPhasesTests(unittest.TestCase):
    def test_tool_registry_sync_and_search(self) -> None:
        sync_res = tr.sync_registry()
        self.assertTrue(sync_res["ok"])
        self.assertGreaterEqual(sync_res["registered"], 8)
        hits = tr.search_tools("spatial")
        self.assertTrue(any(h["name"] == "ui_spatial_graph" for h in hits))

    def test_sandbox_blocks_proprietary_and_unsafe_code(self) -> None:
        prop = strun.validate_in_sandbox(
            name="bad_prop",
            code="def run(): return 1\n",
            test_code="import unittest\nclass T(unittest.TestCase):\n def test_x(self): pass\n",
            license_id="Proprietary",
        )
        self.assertFalse(prop["ok"])
        self.assertEqual(prop["stage"], "license")

        unsafe = strun.validate_in_sandbox(
            name="bad_eval",
            code="def run(x): return eval(x)\n",
            test_code="import unittest\nclass T(unittest.TestCase):\n def test_x(self): pass\n",
            license_id="MIT",
        )
        self.assertFalse(unsafe["ok"])
        self.assertEqual(unsafe["stage"], "security_scan")

    def test_sandbox_validates_mit_tool_and_requires_approval_when_privileged(self) -> None:
        good_code = "def add(a, b):\n    return a + b\n"
        good_test = (
            "import unittest, sandbox_probe\n"
            "class T(unittest.TestCase):\n"
            "    def test_add(self):\n"
            "        self.assertEqual(sandbox_probe.add(2, 3), 5)\n"
        )
        res = strun.validate_in_sandbox(
            name="sandbox_probe",
            code=good_code,
            test_code=good_test,
            license_id="MIT",
            permissions="privileged",
            owner_approved=False,
        )
        self.assertTrue(res["ok"])
        self.assertFalse(res["registry"]["approved"])
        self.assertEqual(res["registry"]["status"], "pending_approval")

    def test_vision_region_crop_and_diff(self) -> None:
        if not vrd.HAS_PIL:
            self.skipTest("Pillow not available")
        from PIL import Image  # type: ignore

        with tempfile.TemporaryDirectory() as td:
            p1 = Path(td) / "full.png"
            c1 = Path(td) / "crop1.png"
            c2 = Path(td) / "crop2.png"
            Image.new("RGBA", (300, 600), (10, 20, 30, 255)).save(p1)
            crop_rep = vrd.crop_region(p1, c1, x=10, y=20, w=30, h=40, dpr=2.0, pad_dp=0)
            self.assertTrue(crop_rep["ok"])
            self.assertEqual(crop_rep["crop_size"], [60, 80])

            Image.new("RGBA", (60, 80), (240, 20, 30, 255)).save(c2)
            diff_rep = vrd.compare_regions(c1, c2)
            self.assertTrue(diff_rep["changed"])
            self.assertGreater(diff_rep["mean_channel_delta"], 50.0)

    def test_autonomous_ecosystem_dry_run_and_sqlite_learning(self) -> None:
        res = aer.run_autonomous_goal("Refine PassFrame contrast and 360dp fit", dry_run=True)
        self.assertTrue(res["ok"])
        self.assertGreaterEqual(res["plan"]["availableToolCount"], 8)
        recalled = ard.find_learned_procedures("PassFrame contrast", limit=3)
        self.assertTrue(any("passframe" in item["goal_norm"] for item in recalled))


if __name__ == "__main__":
    unittest.main()
