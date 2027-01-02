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
import codespace_watchdog as cw  # noqa: E402

MONITOR_DIR = TOOL_DIR.parent / "monitoring"
if str(MONITOR_DIR) not in sys.path:
    sys.path.insert(0, str(MONITOR_DIR))
import auto_stop_guard as asg  # noqa: E402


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

    def test_auto_stop_guard_and_watchdog_strict_verify(self) -> None:
        from unittest import mock

        with tempfile.TemporaryDirectory() as td:
            root = Path(td)
            state_dir = root / ".workstation"
            logs_dir = state_dir / "logs"
            logs_dir.mkdir(parents=True)
            old_ts = 1000.0
            (state_dir / "last_activity.ts").write_text(str(old_ts), encoding="utf-8")

            orig_state = asg.STATE_DIR
            orig_logs = asg.LOGS_DIR
            orig_guard_log = asg.GUARD_LOG
            orig_verify = asg.VERIFY_PATH
            orig_act = asg.ACTIVITY_FILE
            orig_busy = asg.LAST_BUSY_FILE
            orig_db = asg.DB_PATH
            orig_armed = asg.AUTO_STOP_ARMED_FILE
            orig_ckpt = asg.CHECKPOINTS_DIR
            try:
                asg.STATE_DIR = state_dir
                asg.LOGS_DIR = logs_dir
                asg.GUARD_LOG = logs_dir / "auto_stop_guard.log"
                asg.VERIFY_PATH = state_dir / "auto_stop_verify.json"
                asg.ACTIVITY_FILE = state_dir / "last_activity.ts"
                asg.LAST_BUSY_FILE = state_dir / "last_busy.ts"
                asg.DB_PATH = state_dir / "workstation.db"
                asg.AUTO_STOP_ARMED_FILE = state_dir / "auto_stop_armed"
                asg.CHECKPOINTS_DIR = state_dir / "checkpoints"

                # Dry-run with active idle >= 480s should trigger should_stop
                with mock.patch.object(asg, "last_user_activity_ts", return_value=old_ts), \
                     mock.patch.object(asg, "active_queue_tasks", return_value=0), \
                     mock.patch.object(asg, "active_busy_processes", return_value=[]), \
                     mock.patch.object(asg, "checkpoint_work", return_value={"ok": True}):
                    dec = asg.evaluate_once(dry_run=True, threshold_override=480)
                    self.assertTrue(dec["should_stop"])
                    self.assertEqual(dec["threshold_seconds"], 480)
                    self.assertTrue(bool(dec["codespace_name"]))

                # Strict stop verification retries until ShuttingDown/Shutdown confirmed
                with mock.patch.object(asg.shutil, "which", return_value="/usr/bin/gh"), \
                     mock.patch.object(asg.subprocess, "run", return_value=mock.Mock(returncode=0, stdout="", stderr="")), \
                     mock.patch.object(asg, "_query_codespace_state", side_effect=["Available", "ShuttingDown"]):
                    v = asg.stop_and_verify_codespace("test-cs", poll_attempts=2, poll_interval_s=0.01)
                    self.assertTrue(v["ok"])
                    self.assertEqual(v["verified_state"], "ShuttingDown")

                # Fails cleanly if Codespace remains Available across all strategies
                with mock.patch.object(asg.shutil, "which", return_value="/usr/bin/gh"), \
                     mock.patch.object(asg.subprocess, "run", return_value=mock.Mock(returncode=1, stdout="", stderr="denied")), \
                     mock.patch.object(asg, "_query_codespace_state", return_value="Available"):
                    v_fail = asg.stop_and_verify_codespace("test-cs", poll_attempts=1, poll_interval_s=0.01)
                    self.assertFalse(v_fail["ok"])
                    self.assertEqual(v_fail["verified_state"], "Available")
            finally:
                asg.STATE_DIR = orig_state
                asg.LOGS_DIR = orig_logs
                asg.GUARD_LOG = orig_guard_log
                asg.VERIFY_PATH = orig_verify
                asg.ACTIVITY_FILE = orig_act
                asg.LAST_BUSY_FILE = orig_busy
                asg.DB_PATH = orig_db
                asg.AUTO_STOP_ARMED_FILE = orig_armed
                asg.CHECKPOINTS_DIR = orig_ckpt

        # Phone watchdog strict verification test
        orig_vf = cw.VERIFY_FILE
        try:
            with tempfile.TemporaryDirectory() as td:
                cw.VERIFY_FILE = Path(td) / "verify.json"
                with mock.patch.object(cw.shutil, "which", return_value="/usr/bin/gh"), \
                     mock.patch.object(cw, "get_codespace_info", side_effect=[
                         {"ok": True, "state": "Available"},
                         {"ok": True, "state": "Shutdown"},
                     ]), \
                     mock.patch.object(cw.subprocess, "run", return_value=mock.Mock(returncode=0, stdout="", stderr="")), \
                     mock.patch.object(cw, "_record_db_audit"):
                    wres = cw.stop_and_verify_codespace("test-cs", max_verify_wait_s=5, poll_interval_s=0.01)
                    self.assertTrue(wres["ok"])
                    self.assertEqual(wres["verified_state"], "Shutdown")
                    self.assertTrue(cw.VERIFY_FILE.is_file())
        finally:
            cw.VERIFY_FILE = orig_vf


if __name__ == "__main__":
    unittest.main()
