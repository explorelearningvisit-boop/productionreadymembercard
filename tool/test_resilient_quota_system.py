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


if __name__ == "__main__":
    unittest.main()
