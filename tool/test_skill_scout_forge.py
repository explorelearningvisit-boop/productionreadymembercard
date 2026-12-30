#!/usr/bin/env python3
"""Unit tests for Phase 5 license-checked SkillScout & Blueprint Forge."""
from __future__ import annotations

import sys
import unittest
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(REPO_ROOT / "tool"))

import skill_scout_forge as ssf  # noqa: E402


class SkillScoutForgeTest(unittest.TestCase):
    def test_blocks_proprietary_and_missing_license(self) -> None:
        r1 = ssf.draft_feature_blueprint(
            name="paid_clone",
            license_id="Proprietary",
            source="paid-site",
            summary="Should block",
            write_file=False,
        )
        self.assertFalse(r1["ok"])
        self.assertTrue(r1.get("blocked_by_license"))

        r2 = ssf.draft_feature_blueprint(
            name="no_lic",
            license_id="",
            source="unknown",
            summary="Should block",
            write_file=False,
        )
        self.assertFalse(r2["ok"])

    def test_allows_mit_and_enforces_feature_folder(self) -> None:
        res = ssf.draft_feature_blueprint(
            name="liquid_scrub_bar",
            license_id="MIT",
            source="oss-flutter-motion",
            summary="Smooth scrub gesture rail",
            write_file=False,
        )
        self.assertTrue(res["ok"])
        self.assertEqual(res["target_dir"], "lib/studio_editor/features/liquid_scrub_bar")
        self.assertEqual(res["widget_class"], "LiquidScrubBarCard")
        self.assertFalse(res["monoliths_touched"])
        self.assertEqual(res["status"], "DRAFT_AWAITING_OWNER_APPROVAL")

    def test_rejects_bad_folder_name(self) -> None:
        res = ssf.draft_feature_blueprint(
            name="../escape",
            license_id="MIT",
            source="bad",
            summary="Should reject traversal",
            write_file=False,
        )
        self.assertFalse(res["ok"])


if __name__ == "__main__":
    unittest.main()
