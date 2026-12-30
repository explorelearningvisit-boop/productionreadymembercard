#!/usr/bin/env python3
"""Unit tests for on-demand Hygiene Guard Bot (<0.1s, 0 tokens)."""
from __future__ import annotations

import sys
import tempfile
import unittest
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(REPO_ROOT / "tool"))

import hygiene_guard as hg  # noqa: E402


class HygieneGuardTest(unittest.TestCase):
    def test_detects_and_cleans_only_safe_caches(self) -> None:
        with tempfile.TemporaryDirectory() as td:
            root = Path(td) / "repo"
            tmp = Path(td) / "tmp"
            app = Path(td) / "app"
            (root / "build").mkdir(parents=True)
            tmp.mkdir()
            app.mkdir()

            (root / "build" / "big.bin").write_bytes(b"X" * 1024 * 1024)
            (tmp / "flutter_tools.ABC").mkdir()
            (tmp / "flutter_tools.ABC" / "cache.bin").write_bytes(b"Y" * 1024 * 1024)
            keep_file = tmp / "important_user_note.txt"
            keep_file.write_text("do not delete")

            a1 = hg.audit_hygiene(repo_root=root, app_dir=app, tmp_dir=tmp, db_path=root / "none.db")
            self.assertGreater(a1["workspace_build_mb"], 0.9)
            self.assertGreater(a1["tmp_bloat_mb"], 0.9)

            res = hg.clean_safe_caches(repo_root=root, tmp_dir=tmp)
            self.assertTrue(res["ok"])
            self.assertFalse((root / "build").exists())
            self.assertFalse((tmp / "flutter_tools.ABC").exists())
            self.assertTrue(keep_file.exists())


if __name__ == "__main__":
    unittest.main()
