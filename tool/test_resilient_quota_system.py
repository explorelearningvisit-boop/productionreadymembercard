import json
import sys
import tempfile
import unittest
from pathlib import Path

TOOL_DIR = Path(__file__).resolve().parent
if str(TOOL_DIR) not in sys.path:
    sys.path.insert(0, str(TOOL_DIR))

import provider_quota_guard as pqg  # noqa: E402
import quota_handoff_daemon as qhd  # noqa: E402
import resilient_tool_runner as rtr  # noqa: E402
import live_session_sync as lss  # noqa: E402


class ResilientQuotaSystemTest(unittest.TestCase):
    def test_diagnose_and_run_resilient_success(self) -> None:
        code, hint = rtr.diagnose_failure("HTTP 429 free-limit reached")
        self.assertEqual(code, "rate_limit_429")
        self.assertTrue(bool(hint))

        res = rtr.run_resilient([sys.executable, "-c", "print('ok-tool')"], timeout=10)
        self.assertTrue(res["ok"])
        self.assertEqual(res["exitCode"], 0)
        self.assertIn("ok-tool", res["output"])

    def test_routing_policy_and_30pct_handoff_alert(self) -> None:
        orig_db = pqg.DB_PATH
        orig_mat = pqg.MATRIX_JSON
        orig_ckpt = pqg.SWARM_CKPT
        try:
            with tempfile.TemporaryDirectory() as td:
                td_p = Path(td)
                pqg.DB_PATH = td_p / "provider_quotas.db"
                pqg.MATRIX_JSON = td_p / "PROVIDER_HEALTH_MATRIX.json"
                pqg.SWARM_CKPT = td_p / "MODEL_SWARM_CHECKPOINT.json"

                pqg.update_live_usage(
                    antigem_5h=28.0,
                    antigem_7d=60.0,
                    antigem_account="test@example.com",
                    codex_5h=95.0,
                    codex_1d=80.0,
                )
                pqg.preflight_ping_all(allow_opencode_ping=False)

                sel_code = pqg.select_best_provider("code_fix")
                self.assertTrue(sel_code["handoffRequired"])
                self.assertEqual(sel_code["selectedProvider"], "codex")
                self.assertEqual(sel_code["selectedModel"], "gpt-6-luna")

                sel_vis = pqg.select_best_provider("vision_inspect")
                self.assertTrue(sel_vis["visionCapable"])
                self.assertEqual(sel_vis["selectedProvider"], "codex")

                sel_free = pqg.select_best_provider("fast_free")
                self.assertIn(sel_free["selectedProvider"], ("opencode_free", "local_brain"))
        finally:
            pqg.DB_PATH = orig_db
            pqg.MATRIX_JSON = orig_mat
            pqg.SWARM_CKPT = orig_ckpt

    def test_handoff_checkpoint_roundtrip(self) -> None:
        orig_handoff = qhd.HANDOFF_PATH
        try:
            with tempfile.TemporaryDirectory() as td:
                qhd.HANDOFF_PATH = Path(td) / "LIVE_HANDOFF.json"
                saved = qhd.save_handoff(
                    goal="Verify multi-agent handoff",
                    completed=["Step 1 done"],
                    next_steps=["Step 2 next"],
                    active_account="test@example.com",
                )
                self.assertEqual(saved["goal"], "Verify multi-agent handoff")
                loaded = qhd.load_handoff()
                self.assertEqual(loaded["completed"], ["Step 1 done"])
                self.assertEqual(loaded["nextSteps"], ["Step 2 next"])
                self.assertIn("model", loaded["recommendedFallback"])
        finally:
            qhd.HANDOFF_PATH = orig_handoff

    def test_session_bloat_detection(self) -> None:
        with tempfile.TemporaryDirectory() as td:
            root = Path(td)
            logs_dir = root / "conv-1" / ".system_generated" / "logs"
            uploads_dir = root / "conv-1" / ".user_uploaded"
            skills_dir = root / "skills"
            logs_dir.mkdir(parents=True)
            uploads_dir.mkdir(parents=True)
            skills_dir.mkdir(parents=True)
            for i in range(60):
                (skills_dir / f"skill-{i}").mkdir()
            (uploads_dir / "img1.jpg").write_bytes(b"x")
            transcript = logs_dir / "transcript.jsonl"
            transcript.write_bytes(b"a" * 1024)

            healthy = qhd.inspect_session_bloat(
                brain_root=root,
                skills_dir=skills_dir,
                warn_bytes=4096,
                critical_bytes=8192,
            )
            self.assertEqual(healthy["status"], "healthy")
            self.assertFalse(healthy["rotateRecommended"])

            transcript.write_bytes(b"a" * 5000)
            warn = qhd.inspect_session_bloat(
                brain_root=root,
                skills_dir=skills_dir,
                warn_bytes=4096,
                critical_bytes=8192,
            )
            self.assertEqual(warn["status"], "rotate_recommended")
            self.assertTrue(warn["rotateRecommended"])
            self.assertEqual(warn["skillCount"], 60)

            transcript.write_bytes(b"a" * 9000)
            crit = qhd.inspect_session_bloat(
                brain_root=root,
                skills_dir=skills_dir,
                warn_bytes=4096,
                critical_bytes=8192,
            )
            self.assertEqual(crit["status"], "critical_bloat")
            self.assertTrue(crit["rotateRecommended"])

            res = rtr.submit_detached_task(
                ["echo", "detached-ok"],
                cwd=root,
                endpoint="http://127.0.0.1:1/api/tasks",
                log_dir=root / "logs",
            )
            self.assertTrue(res["ok"])
            self.assertIn(res["mode"], ("tmux", "nohup"))

    def test_sync_bounds_filter_bloated_dbs(self) -> None:
        with tempfile.TemporaryDirectory() as td:
            ag = Path(td)
            convs = ag / "conversations"
            convs.mkdir(parents=True)
            (ag / "conversation_summaries.db").write_bytes(b"small")
            for idx in range(5):
                p = convs / f"conv_{idx}.db"
                p.write_bytes(b"x" * 100)
                import os
                os.utime(p, (1000 + idx, 1000 + idx))
            huge = convs / "huge_bloated.db"
            huge.write_bytes(b"y" * 2048)

            selected = lss.local_files(ag, limit_convs=3, max_bytes=1024)
            self.assertIn("conversation_summaries.db", selected)
            self.assertNotIn("conversations/huge_bloated.db", selected)
            conv_keys = [k for k in selected if k.startswith("conversations/")]
            self.assertEqual(conv_keys, ["conversations/conv_4.db", "conversations/conv_3.db", "conversations/conv_2.db"])


if __name__ == "__main__":
    unittest.main()
