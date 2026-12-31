import json
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

TOOL_DIR = Path(__file__).resolve().parent
if str(TOOL_DIR) not in sys.path:
    sys.path.insert(0, str(TOOL_DIR))

import export_schema_to_dart as esd  # noqa: E402
import live_vision_screencast as lvs  # noqa: E402
import pluggable_vision_agent as pva  # noqa: E402


class TestPluggableVisionAndSchema(unittest.TestCase):
    def test_nemotron_and_pluggable_models_resolve_cleanly(self):
        models = {m["key"]: m for m in pva.list_pluggable_models()}
        self.assertIn("nemotron-super-vl", models)
        self.assertEqual(
            models["nemotron-super-vl"]["model_id"],
            "opencode/nemotron-3.5-super-vl-free",
        )
        self.assertTrue(models["nemotron-super-vl"]["vision"])
        self.assertIn("nemotron-lightning", models)

        key, custom = pva.resolve_model_spec("openrouter/qwen/qwen-2.5-vl-72b:free")
        self.assertEqual(custom["runner"], "opencode")
        self.assertTrue(custom["free"])
        self.assertEqual(key, "openrouter/qwen/qwen-2.5-vl-72b:free")

    def test_dry_run_vision_step_updates_state(self):
        res = pva.run_vision_step(
            goal="Polish toolbar title",
            model_key="nemotron-super-vl",
            dry_run=True,
        )
        self.assertTrue(res["ok"])
        self.assertEqual(res["modelKey"], "nemotron-super-vl")
        self.assertEqual(res["screenshot"], "dry_run")
        self.assertGreaterEqual(pva.get_agent_status()["stepsCompleted"], 1)

        with tempfile.TemporaryDirectory() as td:
            cfg = Path(td) / "noca_config.json"
            with mock.patch.object(pva, "NOCA_CONFIG_PATH", cfg):
                saved = pva.save_noca_roles({
                    "vision": {"model": "nemotron-super-vl"},
                    "planner": {"model": "gpt-6-luna"},
                })
                self.assertTrue(saved["ok"])
                self.assertEqual(saved["roles"]["planner"]["model"], "gpt-6-luna")
                loaded = pva.load_noca_roles()
                self.assertEqual(loaded["vision"]["model"], "nemotron-super-vl")

    def test_export_schema_to_dart_writes_constants(self):
        with tempfile.TemporaryDirectory() as td:
            out = Path(td) / "finalized_ui_constants.dart"
            esd.export_schema_dict_to_dart(
                {
                    "revision": 7,
                    "topBarTitle": "BAD GYM Pro",
                    "topBarStartHex": 0xFF0EA5E9,
                    "topBarEndHex": 0xFF6366F1,
                    "topBarHeight": 38.0,
                    "cursorCardRadius": 6.0,
                    "cursorCardMaxHeight": 72.0,
                    "defaultVisionModel": "opencode/nemotron-3.5-super-vl-free",
                },
                out,
            )
            txt = out.read_text(encoding="utf-8")
            self.assertIn("schemaRevision = 7", txt)
            self.assertIn("BAD GYM Pro", txt)
            self.assertIn("0xFF0EA5E9", txt)
            self.assertIn("opencode/nemotron-3.5-super-vl-free", txt)

    def test_live_vision_screencast_prefers_nemotron_and_full_screenshot(self):
        with mock.patch("subprocess.run") as mrun:
            mrun.return_value = mock.Mock(
                returncode=0,
                stdout='{"screenSummary":"Clean UI","thought":"OK","steps":[]}',
                stderr="",
            )
            ok, label, parsed = lvs._call_pro_vision_cli(
                Path("/tmp"),
                goal="Audit",
                spatial_summary="{}",
                director="nemotron",
            )
        self.assertTrue(ok)
        self.assertIn("opencode/nemotron-3.5-super-vl-free", label)
        self.assertEqual(parsed["screenSummary"], "Clean UI")


if __name__ == "__main__":
    unittest.main()
