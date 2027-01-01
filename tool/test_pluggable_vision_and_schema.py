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
import noca_mobile_controllers as nmc  # noqa: E402
import pluggable_vision_agent as pva  # noqa: E402


class TestPluggableVisionAndSchema(unittest.TestCase):
    def test_noca_controllers_browser_fetch_and_schema_patch(self):
        with tempfile.TemporaryDirectory() as td:
            sp = Path(td) / "live_ui_schema.json"
            with mock.patch.object(nmc, "SCHEMA_PATH", sp), mock.patch.object(nmc, "_http_json", return_value={"ok": True}):
                res = nmc.terminal_patch_schema({"topBarTitle": "NOCA Studio", "showDragBar": False})
                self.assertTrue(res["ok"])
                saved = json.loads(sp.read_text(encoding="utf-8"))
                self.assertEqual(saved["topBarTitle"], "NOCA Studio")
                self.assertFalse(saved["showDragBar"])
                self.assertEqual(saved["revision"], 1)

        bad = nmc.browser_fetch("file:///etc/passwd")
        self.assertFalse(bad["ok"])
        parser = nmc._HTMLTextExtractor()
        parser.feed("<html><head><title>NOCA Test</title></head><body><a href='https://example.com'>Go</a>Hello UI</body></html>")
        self.assertEqual(parser.title, "NOCA Test")
        self.assertIn("https://example.com", parser.links)
        self.assertIn("Hello UI", " ".join(parser.chunks))
        self.assertIsNotNone(nmc._safe_repo_path("tool/noca_mobile_controllers.py"))
        self.assertIsNone(nmc._safe_repo_path("/etc/shadow"))

        # Verify _parse_json_reply skips echoed prompt JSON in stderr and picks final real AI JSON
        echoed = (
            'user {"thought":"<template>"}\n'
            'codex\n'
            '{"thought":"Real Luna UI fix","target":"PassFrame","actions":[{"type":"dp_edit","targetId":"PassFrame","fields":{"borderRadius":18}}]}\n'
            'tokens used 7500'
        )
        parsed = pva._parse_json_reply(echoed)
        self.assertIsNotNone(parsed)
        self.assertEqual(parsed["thought"], "Real Luna UI fix")
    def test_nemotron_and_pluggable_models_resolve_cleanly(self):
        models = {m["key"]: m for m in pva.list_pluggable_models()}
        self.assertIn("nemotron-super-vl", models)
        self.assertEqual(
            models["nemotron-super-vl"]["model_id"],
            "opencode/nemotron-3.5-super-vl-free",
        )
        self.assertFalse(models["nemotron-super-vl"]["vision"])
        self.assertEqual(models["nemotron-super-vl"]["pairedVisionModel"], "gpt-6-luna")
        self.assertTrue(models["gpt-6-luna"]["vision"])
        self.assertTrue(models["nvidia-nim-vlm"]["vision"])
        self.assertIn("nemotron-lightning", models)

        # Verify official NOCA TOML generator + OpenAI-compatible router + Lottie fetcher
        with tempfile.TemporaryDirectory() as td:
            toml_p = Path(td) / "agent.toml"
            out_toml = pva.write_noca_agent_toml(out_path=toml_p)
            body = out_toml.read_text(encoding="utf-8")
            self.assertIn("computer_use_port = 8000", body)
            self.assertIn("[models.vision]", body)

        comp = pva.openai_chat_completion({
            "model": "local-zero-token",
            "messages": [{"role": "user", "content": "audit layout"}],
        })
        self.assertIn("choices", comp)
        self.assertEqual(comp["choices"][0]["message"]["role"], "assistant")

        # Verify auto-fallback when opencode reports image unsupported
        fake_res = mock.Mock(returncode=0, stdout="I can't process image input", stderr="")
        with tempfile.TemporaryDirectory() as _td, mock.patch.object(pva, "REPO_ROOT", Path(_td)), mock.patch("shutil.which", return_value="/usr/bin/opencode"), mock.patch("subprocess.run", return_value=fake_res):
            ok, reason, parsed, _ = pva._ask_plugged_model_raw(
                models["nemotron-super-vl"],
                "inspect image",
                Path(__file__),
            )
            self.assertFalse(ok)
            self.assertIn("opencode_unsupported_or_quota", reason)
            self.assertIsNone(parsed)

        # Verify Lottie validator rejects plain text & accepts valid Lottie JSON
        with mock.patch("urllib.request.urlopen") as m_open:
            resp_cm = m_open.return_value.__enter__.return_value
            resp_cm.read.return_value = json.dumps({"v": "5.9.0", "nm": "Pulse", "layers": [{"nm": "bg"}]}).encode()
            lot = nmc.browser_fetch_lottie("https://assets.example.com/pulse.json")
            self.assertTrue(lot["ok"])
            self.assertEqual(lot["name"], "Pulse")
            self.assertEqual(lot["layersCount"], 1)

        key, custom = pva.resolve_model_spec("openrouter/qwen/qwen-2.5-vl-72b:free")
        self.assertEqual(custom["runner"], "openrouter")
        self.assertTrue(custom["free"])
        self.assertEqual(key, "openrouter/qwen/qwen-2.5-vl-72b:free")

        _, oc_custom = pva.resolve_model_spec("anthropic/claude-sonnet-4:free")
        self.assertEqual(oc_custom["runner"], "opencode")
        self.assertTrue(oc_custom["free"])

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

    def test_shared_device_lock_state_id_idempotency_and_android_mcp(self):
        import noca_android_mcp as nam  # noqa: E402

        nmc.manage_device_lock("release", owner="force")
        acq = nmc.manage_device_lock("acquire", owner="noca", ttl_ms=10000)
        self.assertTrue(acq["ok"])
        self.assertTrue(acq["locked"])
        blocked = nmc.manage_device_lock("acquire", owner="antigravity", ttl_ms=5000)
        self.assertFalse(blocked["ok"])
        self.assertEqual(blocked["status"], 423)

        fake_run = mock.Mock(returncode=0, stdout="", stderr="")
        with mock.patch.object(nmc, "_active_adb_device", return_value="localhost:45157"), \
             mock.patch.object(nmc, "_device_dimensions", return_value=(1080, 2400)), \
             mock.patch.object(nmc, "_foreground_app", return_value="com.badgym/.MainActivity"), \
             mock.patch.object(nmc, "computer_capture_screenshot", return_value={"ok": True, "source": "mock", "pngBase64": "iVBOR"}), \
             mock.patch("subprocess.run", return_value=fake_run) as m_adb:
            obs = nmc.computer_observe(include_screenshot=True, include_ui_tree=False)
            state_id = obs["stateId"]
            self.assertEqual(obs["screenWidth"], 1080)

            # Conflict if another owner tries to tap
            other_res = nmc.computer_act({"action": "tap", "x": 0.5, "y": 0.5, "owner": "antigravity"})
            self.assertFalse(other_res["ok"])
            self.assertEqual(other_res["status"], 423)

            # Valid normalized drag with idempotency
            drag1 = nmc.computer_act({
                "action": "drag",
                "target": {"x": 0.25, "y": 0.4},
                "destination": {"x": 0.75, "y": 0.7},
                "owner": "noca",
                "state_id": state_id,
                "command_id": "cmd_test_drag_01",
            })
            self.assertTrue(drag1["ok"])
            cmd_args = m_adb.call_args[0][0]
            self.assertEqual(cmd_args[5:10], ["draganddrop", "270", "960", "810", "1680"])
            calls_before = m_adb.call_count

            # Idempotent replay must NOT invoke adb again
            drag2 = nmc.computer_act({"action": "drag", "command_id": "cmd_test_drag_01", "owner": "noca"})
            self.assertTrue(drag2.get("idempotentReplay"))
            self.assertEqual(m_adb.call_count, calls_before)

            # Stale state_id must return 409 Conflict
            stale = nmc.computer_act({"action": "tap", "x": 500, "y": 500, "owner": "noca", "state_id": "obs_999999"})
            self.assertFalse(stale["ok"])
            self.assertEqual(stale["status"], 409)

            # Security blocklist rejects destructive commands
            sec = nmc.computer_act({"action": "type", "text": "factory_reset", "owner": "noca"})
            self.assertFalse(sec["ok"])
            self.assertEqual(sec["status"], 403)

            # MCP JSON-RPC tools/list & tools/call verification
            tools_resp = nam.handle_rpc({"jsonrpc": "2.0", "id": 1, "method": "tools/list", "params": {}})
            tool_names = [t["name"] for t in tools_resp["result"]["tools"]]
            self.assertIn("android_drag", tool_names)
            self.assertIn("flutter_hot_reload", tool_names)
            tap_resp = nam.handle_rpc({
                "jsonrpc": "2.0",
                "id": 2,
                "method": "tools/call",
                "params": {"name": "android_tap", "arguments": {"x": 0.5, "y": 0.5, "owner": "noca"}},
            })
            self.assertFalse(tap_resp["result"]["isError"])

        nmc.manage_device_lock("release", owner="force")


if __name__ == "__main__":
    unittest.main()
