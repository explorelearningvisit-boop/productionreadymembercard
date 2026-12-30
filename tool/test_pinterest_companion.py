#!/usr/bin/env python3
"""Unit tests for Phase 4 opt-in Pinterest & Inbox Companion (<0.2s, 0 tokens)."""
from __future__ import annotations

import sqlite3
import sys
import tempfile
import unittest
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(REPO_ROOT / "tool"))

import pinterest_companion as pc  # noqa: E402
import swarm_manager as sm  # noqa: E402


class PinterestCompanionTest(unittest.TestCase):
    def test_dedup_and_taste_ranking(self) -> None:
        with tempfile.TemporaryDirectory() as td:
            root = Path(td)
            pin_dir = root / "Pinterest"
            inbox_dir = root / "drop_here"
            pin_dir.mkdir()
            inbox_dir.mkdir()

            f1 = pin_dir / "liquid_glass_card_ui.png"
            f2 = inbox_dir / "plain_photo.jpg"
            dup = inbox_dir / "copy_of_glass.png"
            f1.write_bytes(b"PNGDATA_GLASS_UNIQUE")
            dup.write_bytes(b"PNGDATA_GLASS_UNIQUE")
            f2.write_bytes(b"JPGDATA_PLAIN_UNIQUE")

            conn = sqlite3.connect(":memory:")
            try:
                sm.record_taste_feedback(conn, "ref1", "love", ["liquid_glass", "pinterest_ref"])
                res = pc.scan_companion_folders(
                    conn,
                    watch_dirs=[pin_dir, inbox_dir],
                    limit=10,
                    write_feed=False,
                )
            finally:
                conn.close()

            self.assertEqual(res["unique_assets"], 2)
            self.assertEqual(res["duplicates_skipped"], 1)
            self.assertEqual(res["items"][0]["name"], "liquid_glass_card_ui.png")
            self.assertGreater(res["items"][0]["taste_score"], res["items"][1]["taste_score"])
            self.assertIn("Liquid Glass", res["items"][0]["prompt_hi"])

    def test_hex_hash_does_not_false_match_3d(self) -> None:
        tags = pc.infer_tags(Path("/tmp/shared_vault/1798214439443_72983d42a0abdb49572019d229f9f0f6.jpg"))
        self.assertNotIn("cutout_3d", tags)
        self.assertIn("vault_curated", tags)
        self.assertIn("cutout_3d", pc.infer_tags(Path("/tmp/drop_here/dumbbell_3d_render.png")))


if __name__ == "__main__":
    unittest.main()
