#!/usr/bin/env python3
"""Optional Local Termux Bridge Server for BAD GYM In-App AI Copilot.

Run manually in Termux when you want BAD GYM (`AI Copilot -> Termux Bridge :8765`)
to forward scoped commands or sync full `DESIGN_IR` snapshots directly to disk:

    python3 tool/studio_bridge_server.py --port 8765

Optional environment variables:
  GEMINI_API_KEY   If set, forwards `/run` multimodal prompts to Gemini Flash.
  OPENAI_API_KEY   Alternative OpenAI key for `/run`.
Without external API keys, `/run` responds with fast deterministic IR ops and
`/sync-ir` saves your live layout directly to `assets/studio_default_design.json`.
"""

import argparse
import json
import os
import subprocess
import urllib.error
import urllib.request
from http.server import BaseHTTPRequestHandler, HTTPServer
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parent.parent


def _call_gemini(prompt: str, scoped: dict, ref_b64: str | None, ref_mime: str | None) -> dict:
    api_key = os.environ["GEMINI_API_KEY"]
    target_id = (scoped.get("target") or {}).get("id", "Canvas")
    sys_msg = (
        f"You are BAD GYM UI Copilot. Emit strict JSON: {{\"summary\":\"...\",\"ops\":[...]}} "
        f"for target `{target_id}` using StudioBridge DESIGN_IR ops (setStyle, setTypography, setImageFx, setMotion, move, resize, setClip, autoFixContrast)."
    )
    parts = [{"text": f"{sys_msg}\n\nCommand: {prompt}\nScopedContext: {json.dumps(scoped)}"}]
    if ref_b64 and ref_mime:
        parts.append({"inlineData": {"mimeType": ref_mime, "data": ref_b64}})
    body = json.dumps({
        "contents": [{"parts": parts}],
        "generationConfig": {"responseMimeType": "application/json", "temperature": 0.2},
    }).encode("utf-8")
    url = f"https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key={api_key}"
    req = urllib.request.Request(url, data=body, headers={"Content-Type": "application/json"}, method="POST")
    with urllib.request.urlopen(req, timeout=20) as resp:
        data = json.loads(resp.read().decode("utf-8"))
    text = data["candidates"][0]["content"]["parts"][0]["text"]
    return json.loads(text)


def _heuristic_ops(prompt: str, target_id: str) -> dict:
    q = prompt.lower()
    ops = []
    if "glass" in q or "frost" in q:
        ops.append({"op": "setStyle", "targetId": target_id, "blurSigma": 12.0, "borderRadius": 18.0, "borderWidth": 1.2, "borderColor": "#93C5FD"})
    if "clip" in q or "inside" in q:
        ops.append({"op": "setClip", "targetId": target_id, "clipContent": True})
    if "zoom" in q:
        ops.append({"op": "setImageFx", "targetId": target_id, "imgScale": 1.35, "clipContent": True})
    if "emerald" in q:
        ops.append({"op": "setStyle", "targetId": target_id, "bgColor": "#065F46", "bgGradientEnd": "#10B981", "borderColor": "#34D399"})
    if not ops:
        ops.append({"op": "setStyle", "targetId": target_id, "borderRadius": 16.0, "borderColor": "#38BDF8", "borderWidth": 1.4})
    return {"summary": "Termux Bridge Scoped IR Patch", "ops": ops}


class BridgeHandler(BaseHTTPRequestHandler):
    def _send_json(self, code: int, payload: dict) -> None:
        raw = json.dumps(payload).encode("utf-8")
        self.send_response(code)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(raw)))
        self.end_headers()
        self.wfile.write(raw)

    def do_GET(self) -> None:
        if self.path == "/health":
            self._send_json(200, {"status": "ok", "protocol": "badgym.termux_bridge/v1"})
        else:
            self._send_json(404, {"error": "Not found"})

    def do_POST(self) -> None:
        length = int(self.headers.get("Content-Length", "0"))
        body = self.rfile.read(length).decode("utf-8") if length > 0 else "{}"
        data = json.loads(body)

        if self.path == "/sync-ir":
            spec = data.get("specJson", "")
            out_file = REPO_ROOT / "assets" / "studio_default_design.json"
            if isinstance(spec, str) and spec.strip():
                out_file.write_text(spec, encoding="utf-8")
                self._send_json(200, {"saved": str(out_file), "bytes": len(spec)})
            else:
                self._send_json(400, {"error": "Empty specJson"})
            return

        if self.path == "/run":
            prompt = data.get("prompt", "")
            scoped = data.get("scopedContext") or {}
            target_id = (scoped.get("target") or {}).get("id", "Workout")
            ref_b64 = data.get("referenceImageBase64")
            ref_mime = data.get("referenceImageMime")
            try:
                if os.environ.get("GEMINI_API_KEY"):
                    result = _call_gemini(prompt, scoped, ref_b64, ref_mime)
                else:
                    result = _heuristic_ops(prompt, target_id)
                self._send_json(200, result)
            except (urllib.error.URLError, KeyError, json.JSONDecodeError) as exc:
                fallback = _heuristic_ops(prompt, target_id)
                fallback["summary"] = f"Fallback after Termux API note: {exc}"
                self._send_json(200, fallback)
            return

        self._send_json(404, {"error": "Unknown route"})


def main() -> None:
    parser = argparse.ArgumentParser(description="BAD GYM Local Termux AI Bridge")
    parser.add_argument("--port", type=int, default=8765)
    args = parser.parse_args()
    server = HTTPServer(("127.0.0.1", args.port), BridgeHandler)
    print(f"[badgym-bridge] Listening strictly on http://127.0.0.1:{args.port} ...")
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        print("\n[badgym-bridge] Stopped.")


if __name__ == "__main__":
    main()
