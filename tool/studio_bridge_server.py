#!/usr/bin/env python3
"""Optional Local Termux & Same-WiFi Multi-Phone Bridge for BAD GYM.

Features (pure Python stdlib — zero pip packages required):
  1. HTTP API (`/health`, `/run`, `/sync-ir`) for AI Copilot scoped commands
     and saving `DESIGN_IR` directly to `assets/studio_default_design.json`.
  2. Real-Time RFC 6455 WebSocket Room Relay (`/collab?room=<id>&peer=<id>`)
     so multiple phones on the same Wi-Fi/hotspot or Termux session share
     live AI mouse cursors, voice-speaking status, AI Lock, and Team Audit
     Approve/Reject decisions in real time!

Usage in Termux:
    python3 tool/studio_bridge_server.py --host 0.0.0.0 --port 8765
"""

import argparse
import base64
import hashlib
import json
import os
import socket
import struct
import threading
import urllib.error
import urllib.parse
import urllib.request
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parent.parent
WS_GUID = "258EAFA5-E914-47DA-95CA-C5AB0DC85B11"

_ROOMS_LOCK = threading.Lock()
_ROOMS: dict[str, set[socket.socket]] = {}
_ROOM_HISTORY: dict[str, list[str]] = {}


def _ws_encode_text(text: str) -> bytes:
    payload = text.encode("utf-8")
    length = len(payload)
    header = bytearray([0x81])  # FIN + text frame
    if length < 126:
        header.append(length)
    elif length < 65536:
        header.append(126)
        header.extend(struct.pack("!H", length))
    else:
        header.append(127)
        header.extend(struct.pack("!Q", length))
    return bytes(header) + payload


def _ws_recv_frame(conn: socket.socket) -> str | None:
    head = conn.recv(2)
    if len(head) < 2:
        return None
    opcode = head[0] & 0x0F
    if opcode == 0x8:  # Close frame
        return None
    masked = (head[1] & 0x80) != 0
    length = head[1] & 0x7F
    if length == 126:
        ext = conn.recv(2)
        if len(ext) < 2:
            return None
        length = struct.unpack("!H", ext)[0]
    elif length == 127:
        ext = conn.recv(8)
        if len(ext) < 8:
            return None
        length = struct.unpack("!Q", ext)[0]
    mask_key = conn.recv(4) if masked else b""
    chunks = bytearray()
    while len(chunks) < length:
        part = conn.recv(min(65536, length - len(chunks)))
        if not part:
            return None
        chunks.extend(part)
    if masked and len(mask_key) == 4:
        for i in range(len(chunks)):
            chunks[i] ^= mask_key[i % 4]
    if opcode == 0x9:  # Ping -> reply Pong
        conn.sendall(bytes([0x8A, 0x00]))
        return ""
    return chunks.decode("utf-8", errors="replace")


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

    def _handle_websocket(self, room_id: str) -> None:
        key = self.headers.get("Sec-WebSocket-Key")
        if not key:
            self._send_json(400, {"error": "Missing Sec-WebSocket-Key"})
            return
        accept = base64.b64encode(
            hashlib.sha1((key.strip() + WS_GUID).encode("utf-8")).digest()
        ).decode("ascii")
        self.send_response(101, "Switching Protocols")
        self.send_header("Upgrade", "websocket")
        self.send_header("Connection", "Upgrade")
        self.send_header("Sec-WebSocket-Accept", accept)
        self.end_headers()

        conn = self.connection
        with _ROOMS_LOCK:
            _ROOMS.setdefault(room_id, set()).add(conn)
            replay = list(_ROOM_HISTORY.get(room_id, []))[-10:]
        for old_msg in replay:
            try:
                conn.sendall(_ws_encode_text(old_msg))
            except OSError:
                break

        try:
            while True:
                msg = _ws_recv_frame(conn)
                if msg is None:
                    break
                if not msg:
                    continue
                frame = _ws_encode_text(msg)
                with _ROOMS_LOCK:
                    if '"patch"' in msg or '"decision"' in msg:
                        hist = _ROOM_HISTORY.setdefault(room_id, [])
                        hist.append(msg)
                        if len(hist) > 40:
                            del hist[:len(hist) - 40]
                    peers = list(_ROOMS.get(room_id, set()))
                for peer in peers:
                    if peer is conn:
                        continue
                    try:
                        peer.sendall(frame)
                    except OSError:
                        pass
        finally:
            with _ROOMS_LOCK:
                room_set = _ROOMS.get(room_id)
                if room_set is not None:
                    room_set.discard(conn)

    def do_GET(self) -> None:
        parsed = urllib.parse.urlparse(self.path)
        if parsed.path == "/collab":
            qs = urllib.parse.parse_qs(parsed.query)
            room = (qs.get("room") or ["badgym-team-1"])[0]
            self._handle_websocket(room)
            return
        if parsed.path == "/health":
            with _ROOMS_LOCK:
                room_counts = {k: len(v) for k, v in _ROOMS.items() if v}
            self._send_json(
                200,
                {
                    "status": "ok",
                    "protocol": "badgym.termux_bridge/v2",
                    "activeRooms": room_counts,
                },
            )
            return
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
    parser = argparse.ArgumentParser(description="BAD GYM Local Termux & Wi-Fi Collab Bridge")
    parser.add_argument("--host", default="0.0.0.0")
    parser.add_argument("--port", type=int, default=8765)
    args = parser.parse_args()
    server = ThreadingHTTPServer((args.host, args.port), BridgeHandler)
    print(f"[badgym-bridge] Listening on http://{args.host}:{args.port} (WebSocket /collab enabled)...")
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        print("\n[badgym-bridge] Stopped.")


if __name__ == "__main__":
    main()
