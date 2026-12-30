from __future__ import annotations

import tempfile
import sys
import unittest
import base64
import json
import subprocess
import threading
import urllib.request
from http.server import ThreadingHTTPServer
from pathlib import Path
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parent))
import studio_bridge_server as bridge


class BridgeVisionTests(unittest.TestCase):
    def test_opencode_receives_reference_as_native_file_attachment(self) -> None:
        with tempfile.NamedTemporaryFile(suffix=".png") as image:
            image.write(b"png-fixture")
            image.flush()
            fake_proc = type("Proc", (), {"returncode": 0, "stdout": "{}", "stderr": ""})()
            with (
                patch.object(bridge, "_detect_cli_tools", return_value={"opencode": True}),
                patch.object(bridge, "_detect_auth_readiness", return_value={}),
                patch.object(bridge, "_find_tool_bin", return_value="/bin/opencode"),
                patch.object(bridge, "_lookup_persistent_session_id", return_value="session-fixture"),
                patch.object(bridge.subprocess, "run", return_value=fake_proc) as run,
            ):
                result = bridge._run_cli_prompt(
                    "opencode",
                    "Inspect the supplied design reference",
                    model_id="google/gemini-4-hydrogen",
                    attached_files=[image.name],
                )

            command = run.call_args.args[0]
            self.assertIn("--file", command)
            self.assertEqual(command[command.index("--file") + 1], image.name)
            self.assertEqual(result[0], 0)

    def test_run_endpoint_passes_payload_image_and_cleans_temp_file(self) -> None:
        seen: dict[str, object] = {}

        def fake_model(tool: str, prompt: str, **kwargs):
            attached = kwargs.get("attached_files") or []
            seen["path"] = attached[0]
            seen["bytes"] = Path(attached[0]).read_bytes()
            return 0, "opencode", '{"summary":"Reference inspected","ops":[]}'

        server = ThreadingHTTPServer(("127.0.0.1", 0), bridge.BridgeHandler)
        thread = threading.Thread(target=server.serve_forever, daemon=True)
        thread.start()
        try:
            payload = json.dumps({
                "prompt": "Inspect this reference and summarize the target",
                "cliTool": "opencode",
                "modelId": "google/gemini-4-hydrogen",
                "referenceImageBase64": base64.b64encode(b"reference-fixture").decode("ascii"),
                "referenceImageMime": "image/png",
                "scopedContext": {"target": {"id": "PassFrame"}},
            }).encode()
            request = urllib.request.Request(
                f"http://127.0.0.1:{server.server_port}/run",
                data=payload,
                headers={"Content-Type": "application/json"},
            )
            with (
                patch.object(bridge, "_run_cli_prompt", side_effect=fake_model),
                patch.object(bridge, "_read_compressed_snippet", return_value=("", 0, 0)),
                patch.object(bridge, "_record_and_compress_context"),
                urllib.request.urlopen(request, timeout=3) as response,
            ):
                body = json.loads(response.read())
            self.assertEqual(body["summary"], "[opencode · google/gemini-4-hydrogen] Reference inspected")
            self.assertEqual(seen["bytes"], b"reference-fixture")
            self.assertFalse(Path(str(seen["path"])).exists())
        finally:
            server.shutdown()
            server.server_close()
            thread.join(timeout=2)

    def test_run_endpoint_returns_error_instead_of_heuristic_on_vision_timeout(self) -> None:
        server = ThreadingHTTPServer(("127.0.0.1", 0), bridge.BridgeHandler)
        thread = threading.Thread(target=server.serve_forever, daemon=True)
        thread.start()
        try:
            payload = json.dumps({
                "prompt": "Inspect the attached reference",
                "cliTool": "opencode",
                "referenceImageBase64": base64.b64encode(b"reference-fixture").decode("ascii"),
                "referenceImageMime": "image/png",
                "scopedContext": {"target": {"id": "PassFrame"}},
            }).encode()
            request = urllib.request.Request(
                f"http://127.0.0.1:{server.server_port}/run",
                data=payload,
                headers={"Content-Type": "application/json"},
            )
            with (
                patch.object(bridge, "_run_cli_prompt", side_effect=subprocess.TimeoutExpired("opencode", 85)),
                patch.object(bridge, "_read_compressed_snippet", return_value=("", 0, 0)),
                patch.object(bridge, "_heuristic_response") as heuristic,
                self.assertRaises(urllib.error.HTTPError) as raised,
            ):
                urllib.request.urlopen(request, timeout=3)
            self.assertEqual(raised.exception.code, 502)
            self.assertIn("No heuristic edit was applied", raised.exception.read().decode())
            heuristic.assert_not_called()
        finally:
            server.shutdown()
            server.server_close()
            thread.join(timeout=2)


if __name__ == "__main__":
    unittest.main()
