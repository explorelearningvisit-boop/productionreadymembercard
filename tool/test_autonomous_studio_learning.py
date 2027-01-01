import json
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

TOOL_DIR = Path(__file__).resolve().parent
if str(TOOL_DIR) not in sys.path:
    sys.path.insert(0, str(TOOL_DIR))

import autonomous_tool_optimizer as ato  # noqa: E402
import model_quota_prober as mqp  # noqa: E402
import noca_continuous_supervisor as ncs  # noqa: E402
import studio_learning_db as sldb  # noqa: E402


class TestAutonomousStudioLearning(unittest.TestCase):
    def test_quota_prober_and_sqlite_learning_db(self):
        with tempfile.TemporaryDirectory() as td:
            db = Path(td) / "knowledge.db"
            with mock.patch.object(mqp, "DB_PATH", db), mock.patch.object(sldb, "DB_PATH", db):
                q = mqp.probe_all_models()
                self.assertTrue(q["ok"])
                self.assertGreaterEqual(q["totalModels"], 10)
                self.assertIn("local-zero-token", q["freeReady"])

                sldb.seed_rationales()
                sldb.record_tool_usage(tool_id="ctx:opacity", surface="contextual_bar", hops=1)
                sldb.record_tool_usage(tool_id="ctx:opacity", surface="contextual_bar", hops=1)
                sldb.record_tool_usage(tool_id="ctx:lock", surface="contextual_bar", hops=3, scroll_clip=True)
                ordered = sldb.get_recommended_tool_order("contextual_bar")
                self.assertGreaterEqual(len(ordered), 2)

                sldb.record_value_experiment(
                    element_id="Viewport",
                    param_name="zoomScale",
                    prev_val=1.0,
                    new_val=0.85,
                    overlaps_before=0,
                    overlaps_after=0,
                    zoom_scale=0.85,
                    verdict="pass",
                    why_reason="Zero overlap crisp fit",
                    model_id="muse-ember",
                )
                sldb.record_value_experiment(
                    element_id="Viewport",
                    param_name="zoomScale",
                    prev_val=1.0,
                    new_val=1.15,
                    overlaps_before=0,
                    overlaps_after=0,
                    zoom_scale=1.15,
                    verdict="pass",
                    why_reason="Readable enlarged zoom",
                    model_id="muse-ember",
                )
                summary = sldb.query_learning_summary()
                self.assertIn("zoomScale", summary["bounds"])
                self.assertAlmostEqual(summary["bounds"]["zoomScale"]["min_safe"], 0.85)
                self.assertAlmostEqual(summary["bounds"]["zoomScale"]["max_safe"], 1.15)
                self.assertGreaterEqual(len(summary["rationales"]), 5)

    def test_autonomous_tool_and_slider_sweep_with_rollback(self):
        with tempfile.TemporaryDirectory() as td:
            db = Path(td) / "knowledge.db"
            with mock.patch.object(sldb, "DB_PATH", db), mock.patch.object(mqp, "DB_PATH", db):
                # Dry-run studio command pipeline
                dry = ato.dispatch_studio_command("Audit zoom and sliders", async_mode=False, dry_run=True)
                self.assertTrue(dry["ok"])
                self.assertEqual(dry["status"], "completed")

                # Mocked live sweep verifying rollback on overlap regression
                calls = []

                def fake_http(method: str, url: str, body=None, timeout: float = 5.0):
                    calls.append((method, url, body))
                    if url.endswith("/agent/spatial-map"):
                        # Simulate bad overlap when r=22 is applied
                        if any(c[2] == {"id": "PassFrame", "r": 22.0} for c in calls[-2:-1]):
                            return {"elements": {"A": {"x": 0, "y": 0, "w": 50, "h": 50}, "B": {"x": 0, "y": 0, "w": 50, "h": 50}}}
                        return {"elements": {"A": {"x": 0, "y": 0, "w": 50, "h": 50}, "B": {"x": 60, "y": 0, "w": 50, "h": 50}}}
                    if url.endswith("/agent/pixel-audit"):
                        return {"contrast": {"PassFrame": 8.4}}
                    if url.endswith("/agent/self-test-all"):
                        return {"ok": True, "passed": 7, "total": 7}
                    return {"ok": True}

                with mock.patch.object(ato, "_http_json", side_effect=fake_http):
                    res = ato.run_tool_and_slider_sweep(include_vision=False)
                self.assertTrue(res["ok"])
                self.assertEqual(len(res["sliderExperiments"]), 3)
                self.assertEqual(res["sliderExperiments"][2]["verdict"], "reverted")
                self.assertTrue(any(c[2] == {"op": "undo"} for c in calls))
                self.assertEqual(len(res["zoomExperiments"]), 3)

    def test_noca_continuous_supervisor_org_and_zero_token_idle_gate(self):
        with tempfile.TemporaryDirectory() as td:
            db = Path(td) / "knowledge.db"
            prev_p = Path(td) / "prev.png"
            curr_p = Path(td) / "curr.png"
            with mock.patch.object(sldb, "DB_PATH", db), mock.patch.object(mqp, "DB_PATH", db), mock.patch.object(ncs, "PREV_FRAME", prev_p), mock.patch.object(ncs, "CURR_FRAME", curr_p):
                org = ncs.get_org_chart()
                self.assertTrue(org["ok"])
                self.assertGreaterEqual(len(org["roles"]), 9)

                dry = ncs.run_continuous_cycle(goal="Watch studio", dry_run=True)
                self.assertTrue(dry["ok"])
                self.assertEqual(dry["mode"], "dry_run")

                # Mock unchanged frames -> verify SSIM >= 0.992 skips at 0 API tokens
                import base64
                import io
                from PIL import Image

                buf = io.BytesIO()
                Image.new("RGB", (32, 32), (24, 32, 48)).save(buf, format="PNG")
                b64 = base64.b64encode(buf.getvalue()).decode("ascii")

                def fake_http(method, url, payload=None, timeout=4.0):
                    if "full-screenshot" in url:
                        return {"ok": True, "pngBase64": b64}
                    if "pixel-audit" in url:
                        return {"ok": True, "spatial": {"overlapCount": 0}, "pixels": {"findings": []}}
                    return {"ok": True}

                with mock.patch.object(ncs, "_http_json", side_effect=fake_http):
                    c1 = ncs.run_continuous_cycle(force=True)
                    self.assertEqual(c1["mode"], "delta_audited")
                    c2 = ncs.run_continuous_cycle(force=False)
                    self.assertEqual(c2["mode"], "zero_token_idle_skip")

                # Verify real multi-cursor contrast repair when defect detected
                dp_calls = []

                def fake_defect_http(method, url, payload=None, timeout=4.0):
                    if "dp-edit" in url:
                        dp_calls.append(payload)
                        return {"ok": True}
                    if "full-screenshot" in url:
                        return {"ok": True, "pngBase64": b64}
                    if "pixel-audit" in url:
                        return {"ok": True, "spatial": {"overlapCount": 0}, "pixels": {"findings": [{"elementId": "GoldPlan", "passed": False, "measuredContrast": 2.1}]}}
                    return {"ok": True}

                with mock.patch.object(ncs, "_http_json", side_effect=fake_defect_http):
                    c3 = ncs.run_continuous_cycle(goal="Fix contrast", force=True)
                    self.assertEqual(c3["mode"], "delta_audited")
                    self.assertEqual(c3["repaired"], "GoldPlan")
                    self.assertTrue(any(p.get("id") == "GoldPlan" and p.get("textColor") == "#FFFFFFFF" for p in dp_calls))

                # Verify human iterative loop + dp_edit alias normalization
                import pluggable_vision_agent as pva  # noqa: E402
                norm = pva.normalize_dp_edit_fields({"id": "Pay+Promo:Label", "inkColor": "#FFFFFFFF", "bgOpacity": 0.9})
                self.assertEqual(norm["textColor"], "#FFFFFFFF")
                self.assertEqual(norm["glassOpacity"], 0.9)
                self.assertNotIn("inkColor", norm)

                audit_calls = {"n": 0}

                def fake_human_http(method, url, payload=None, timeout=4.0):
                    if "cursor-focus" in url:
                        return {"ok": True, "targetId": "Pay+Promo:Label", "kind": "text", "controlBarTab": "Text", "hitChainAtPoint": ["PassFrame", "Pay+Promo", "Pay+Promo:Label"], "properties": {"fontFamily": "PlusJakartaSans"}, "activeTheme": {"name": "Neon Leather Cyber"}}
                    if "pixel-audit" in url:
                        audit_calls["n"] += 1
                        lows = [{"elementId": "Pay+Promo:Label", "measuredContrast": 2.84, "passed": False}] if audit_calls["n"] == 1 else []
                        return {"ok": True, "spatial": {"overlapCount": 0}, "pixels": {"findings": lows}}
                    return {"ok": True}

                with mock.patch.object(ncs, "_http_json", side_effect=fake_human_http), \
                     mock.patch.object(pva, "run_vision_step", return_value={"ok": True, "modelUsed": "opencode:nemotron-3.5-super-vl-free", "thought": "Boost contrast", "done": True, "actions": [{"type": "dp_edit", "ok": True}]}):
                    hres = ncs.run_human_optimize_session(goal="Fix all UI contrast", max_rounds=3, pause_sec=0.0)
                    self.assertTrue(hres["ok"])
                    self.assertEqual(hres["initialLowContrast"], 1)
                    self.assertEqual(hres["finalLowContrast"], 0)
                    self.assertEqual(hres["roundsCount"], 1)

                # Verify multi-element Skydive traversal when done=False advances across targets
                with mock.patch.object(ncs, "_http_json", side_effect=fake_human_http), \
                     mock.patch.object(pva, "run_vision_step", return_value={"ok": True, "modelUsed": "gpt-6-luna", "thought": "Polished card, moving next", "done": False, "nextTarget": "Freeze", "actions": [{"type": "cursor_focus", "ok": True}]}):
                    audit_calls["n"] = 1  # start clean (0 defects)
                    mres = ncs.run_human_optimize_session(goal="Polish whole dashboard", max_rounds=3, pause_sec=0.0)
                    self.assertTrue(mres["ok"])
                    self.assertEqual(mres["roundsCount"], 3)
                    targets = [r["focusedTarget"] for r in mres["rounds"]]
                    self.assertEqual(len(set(targets)), 3)
                    self.assertIn("Freeze", targets)

        # Verify Cloud NOCA script defaults AntiGem OFF and exposes reverse-tunnel bridge
        cloud_script = (Path(__file__).resolve().parent.parent / "scripts" / "start-cloud-studio.sh").read_text(encoding="utf-8")
        self.assertIn('START_ANTIGEM="${BADGYM_START_ANTIGEM:-0}"', cloud_script)
        self.assertIn("start_noca_stack.sh", cloud_script)
        tunnel_script = (Path(__file__).resolve().parent / "cloud_noca_bridge.sh").read_text(encoding="utf-8")
        self.assertIn("18766:127.0.0.1:8766", tunnel_script)
        self.assertIn("15037:127.0.0.1:5037", tunnel_script)

        # Verify OpenRouter multi-key rotation, Group Goal dialogue & aspect-ratio matching (b311)
        import os  # noqa: E402
        import urllib.error  # noqa: E402
        norm_resize = pva.normalize_dp_edit_fields({"id": "CheckIn", "wScale": 0.92, "hScale": 1.05, "offsetX": 4, "offsetY": -2})
        self.assertEqual(norm_resize["widthScale"], 0.92)
        self.assertEqual(norm_resize["heightScale"], 1.05)
        self.assertEqual(norm_resize["dx"], 4)
        self.assertEqual(norm_resize["dy"], -2)

        with mock.patch.dict(os.environ, {"OPENROUTER_API_KEYS": "sk-or-1,sk-or-2"}, clear=False):
            keys = pva.load_openrouter_keys()
            self.assertIn("sk-or-1", keys)
            self.assertIn("sk-or-2", keys)

            class _FakeResp:
                def __init__(self, body: bytes):
                    self._b = body
                def __enter__(self):
                    return self
                def __exit__(self, *a):
                    return False
                def read(self):
                    return self._b

            calls = {"n": 0}
            def fake_urlopen(req, timeout=30):
                calls["n"] += 1
                if calls["n"] == 1:
                    raise urllib.error.HTTPError(req.full_url, 429, "Rate Limited", {}, None)
                return _FakeResp(json.dumps({"choices": [{"message": {"content": '{"ok":true}'}}]}).encode("utf-8"))

            with mock.patch("urllib.request.urlopen", side_effect=fake_urlopen):
                ok_or, used_or, text_or = pva.openrouter_chat_completion(
                    model_id="openrouter/qwen/qwen2.5-vl-72b-instruct:free",
                    prompt="Ping",
                )
                self.assertTrue(ok_or)
                self.assertIn("openrouter:", used_or)
                self.assertEqual(calls["n"], 2)

        emitted: list[dict] = []
        with mock.patch.object(ncs, "_emit", side_effect=lambda b, ev: emitted.append(ev)):
            dlg = ncs.emit_group_goal_dialogue("http://127.0.0.1:8766", "Header Clarity", ["muse-ember", "gpt-6-luna"])
            self.assertEqual(len(dlg), len(ncs.DOMAIN_SPECIALISTS))
            self.assertTrue(any(e.get("role") == "checkin" for e in emitted))
            self.assertTrue(any(e.get("handoffToBotId") == "dom_freeze" for e in emitted))

        vault_hits = ncs.match_vault_asset_for_slot(180, 120, limit=2)
        self.assertIsInstance(vault_hits, list)


if __name__ == "__main__":
    unittest.main()
