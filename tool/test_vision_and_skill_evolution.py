#!/usr/bin/env python3
"""Focused regression tests for 299 BADGYM Multi-Region Vision & Self-Evolution."""
from __future__ import annotations

import json
import sqlite3
import sys
import tempfile
import unittest
from pathlib import Path

from PIL import Image, ImageDraw  # type: ignore

TOOL_DIR = Path(__file__).resolve().parent
if str(TOOL_DIR) not in sys.path:
    sys.path.insert(0, str(TOOL_DIR))

import ai_harness  # noqa: E402
import github_continuity_sync as gcs  # noqa: E402
import live_session_sync as lss  # noqa: E402
import live_vision_screencast as lvs  # noqa: E402
import screen_vision_engine as sve  # noqa: E402
import skill_evolution_engine as see  # noqa: E402


class VisionAndSelfEvolutionTests(unittest.TestCase):
    def test_grid_ssim_catches_localized_5pct_corner_defect(self) -> None:
        with tempfile.TemporaryDirectory() as td:
            p1 = Path(td) / "before.png"
            p2 = Path(td) / "after.png"
            im1 = Image.new("RGB", (320, 640), (245, 248, 252))
            im2 = im1.copy()
            # Corrupt only a 40x40 corner patch (~2.5% of pixels)
            draw = ImageDraw.Draw(im2)
            draw.rectangle([270, 10, 310, 50], fill=(220, 20, 60))
            im1.save(p1)
            im2.save(p2)

            res = sve.grid_ssim_compare(p1, p2, tile_grid=(8, 8))
            self.assertTrue(res["ok"])
            self.assertTrue(res["changed"])
            self.assertLess(res["min_tile_ssim"], 0.85)
            self.assertGreater(res["max_tile_delta"], 30.0)
            self.assertIsNotNone(res["changed_bbox"])
            self.assertGreaterEqual(len(res["failing_tiles"]), 1)

    def test_sample_box_contrast_and_spatial_map_defect_crops(self) -> None:
        with tempfile.TemporaryDirectory() as td:
            img_p = Path(td) / "screen.png"
            crop_dir = Path(td) / "crops"
            im = Image.new("RGB", (360, 720), (28, 34, 40))
            draw = ImageDraw.Draw(im)
            # Low contrast: dark slate text on dark slate bg
            draw.text((24, 120), "LOW_CONTRAST", fill=(42, 48, 56))
            # High contrast sharp white text right at border to trigger clip energy
            draw.rectangle([20, 200, 140, 224], fill=(255, 255, 255))
            draw.text((20, 200), "CLIPPED_EDGE_TEXT", fill=(10, 12, 16))
            im.save(img_p)

            smap = {
                "viewport": {"width": 360, "height": 720},
                "elements": {
                    "Pay+Promo:Label": {"x": 20, "y": 115, "w": 110, "h": 22},
                    "CardA": {"x": 10, "y": 300, "w": 100, "h": 80},
                    "CardB": {"x": 50, "y": 320, "w": 100, "h": 80},
                },
            }
            audit = sve.audit_screen_with_spatial_map(img_p, smap, out_crop_dir=crop_dir)
            self.assertTrue(audit["ok"])
            self.assertGreaterEqual(len(audit["pixelContrastFailures"]), 1)
            self.assertGreaterEqual(len(audit["geometryOverlaps"]), 1)

    def test_skill_evolution_promotion_and_guard_regression_loop(self) -> None:
        with tempfile.TemporaryDirectory() as td:
            db_file = Path(td) / "test_evo.db"
            skills_dir = Path(td) / "skills"
            orig_see_db, orig_see_sk = see.DB_PATH, see.SKILLS_DIR
            orig_pm_db = see.pref_mem.DB_PATH
            orig_rd_db = see.repo_db.DB_PATH
            orig_ah_db = ai_harness.DB_PATH
            see.DB_PATH = db_file
            see.SKILLS_DIR = skills_dir
            see.pref_mem.DB_PATH = db_file
            see.repo_db.DB_PATH = db_file
            ai_harness.DB_PATH = db_file
            try:
                # 2 verified wins promote skill -> active & populate model_perf_stats
                for i in range(2):
                    res = see.record_and_evolve(
                        {
                            "skillId": "skill_test_border_polish",
                            "goal": "Fix toolbar overlap and Polish PassFrame border",
                            "featureArea": "canva_shell",
                            "targetId": "PassFrame",
                            "modelId": "gemini-4-hydrogen",
                            "provider": "antigem",
                            "patchOp": {"op": "setStyle", "borderRadius": 20},
                            "lintBefore": 92,
                            "lintAfter": 98,
                            "newOverlaps": 0,
                            "contrastRegressions": 0,
                            "ok": True,
                        }
                    )
                    self.assertTrue(res["verifiedPass"])
                self.assertEqual(res["skillStatus"], "active")
                self.assertTrue((skills_dir / "skill_test_border_polish.json").exists())

                # Caught overlap regression creates an active guard rule
                reg = see.record_and_evolve(
                    {
                        "skillId": "skill_bad_shift",
                        "goal": "Shift card into neighbor",
                        "featureArea": "canva_shell",
                        "targetId": "Attend",
                        "patchOp": {"op": "setStyle", "dx": 90},
                        "lintBefore": 96,
                        "lintAfter": 80,
                        "newOverlaps": 1,
                        "rolledBack": True,
                        "ok": False,
                    }
                )
                self.assertFalse(reg["verifiedPass"])
                self.assertEqual(reg["createdGuardId"], "guard_overlap_attend")

                guards = see.list_guard_rules(True)
                self.assertTrue(any(g["rule_id"] == "guard_overlap_attend" for g in guards))

                routed = ai_harness.route_prompt("Fix toolbar PassFrame border")
                self.assertTrue(any(s["skill_id"] == "skill_test_border_polish" for s in routed["matched_skills"]))
                self.assertTrue(any(g["rule_id"] == "guard_overlap_attend" for g in routed["active_guard_rules"]))

                conn = sqlite3.connect(db_file)
                try:
                    perf_cnt = conn.execute("SELECT COUNT(*) FROM model_perf_stats").fetchone()[0]
                    self.assertGreaterEqual(perf_cnt, 1)
                finally:
                    conn.close()
            finally:
                see.DB_PATH = orig_see_db
                see.SKILLS_DIR = orig_see_sk
                see.pref_mem.DB_PATH = orig_pm_db
                see.repo_db.DB_PATH = orig_rd_db
                ai_harness.DB_PATH = orig_ah_db

    def test_screencast_tick_idle_gate_and_contrast_repair(self) -> None:
        import base64
        with tempfile.TemporaryDirectory() as td:
            td_p = Path(td)
            orig_prev, orig_curr, orig_crops = lvs.LAST_FRAME_PATH, lvs.CURR_FRAME_PATH, lvs.CROP_DIR
            lvs.LAST_FRAME_PATH = td_p / "prev.png"
            lvs.CURR_FRAME_PATH = td_p / "curr.png"
            lvs.CROP_DIR = td_p / "crops"
            try:
                img = Image.new("RGB", (160, 160), (24, 30, 38))
                raw_p = td_p / "sample.png"
                img.save(raw_p)
                b64 = base64.b64encode(raw_p.read_bytes()).decode("ascii")

                r1 = lvs.process_screencast_tick(
                    {
                        "active": True,
                        "director": "local_only",
                        "pngBase64": b64,
                        "spatialMap": {"viewport": {"width": 160, "height": 160}, "elements": {}},
                        "pixelAudit": {
                            "pixels": {
                                "findings": [
                                    {"elementId": "Pay+Promo:Label", "measuredContrast": 1.9, "passed": False}
                                ]
                            }
                        },
                    }
                )
                self.assertTrue(r1["ok"])
                self.assertEqual(len(r1["steps"]), 1)
                self.assertEqual(r1["steps"][0]["op"]["op"], "autoFixContrast")

                # Unchanged static second frame without defects -> watching_idle at 0 tokens
                r2 = lvs.process_screencast_tick(
                    {
                        "active": True,
                        "director": "local_only",
                        "pngBase64": b64,
                        "spatialMap": {"viewport": {"width": 160, "height": 160}, "elements": {}},
                        "pixelAudit": {"pixels": {"findings": []}},
                    }
                )
                self.assertTrue(r2["ok"])
                self.assertEqual(r2["mode"], "watching_idle")
                self.assertEqual(r2["steps"], [])
            finally:
                lvs.LAST_FRAME_PATH = orig_prev
                lvs.CURR_FRAME_PATH = orig_curr
                lvs.CROP_DIR = orig_crops

    def test_continuity_snapshot_scrubs_secrets_and_chunk_limit_supports_large_dbs(self) -> None:
        self.assertGreaterEqual(lss.MAX_BYTES, 256 * 1024 * 1024)
        self.assertEqual(gcs.scrub("Check token=abc123456789xyz live"), "Check [REDACTED] live")
        self.assertEqual(gcs.scrub("ghp_1234567890abcdef1234 secret"), "[REDACTED] secret")


if __name__ == "__main__":
    unittest.main()
