#!/usr/bin/env python3
"""AntiGem Local Termux & Wi-Fi Multi-Phone Bridge for BAD GYM (`127.0.0.1:8765`).

Binds BAD GYM's in-app AI Copilot & Team Collab directly to the AI CLI tools
already installed on this device (`opencode`, `claude`, `codex`, `gh`, `git`),
plus provides real-time RFC 6455 WebSocket collaboration (`/collab`).

Endpoints:
  GET  /health         -> Bridge status & detected AntiGem CLI tools
  POST /run            -> Fast scoped visual command (`DESIGN_IR` ops + reply)
  POST /code-task      -> Async background scan/edit/commit/push job via CLI AI
  GET  /job/<job_id>   -> Poll background `/code-task` progress (`0.0..1.0`)
  POST /sync-ir        -> Save live `DESIGN_IR` into assets/studio_default_design.json
  GET  /collab?room=.. -> Multi-phone RFC 6455 WebSocket live sync room
"""

import argparse
import base64
import hashlib
import json
import os
import re
import shutil
import socket
import struct
import subprocess
import threading
import time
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

_JOBS_LOCK = threading.Lock()
_JOBS: dict[str, dict] = {}


def _detect_cli_tools() -> dict[str, bool]:
    home_local = Path.home() / ".local" / "bin"
    env_path = f"{home_local}:{os.environ.get('PATH', '')}"
    return {
        "opencode": shutil.which("opencode", path=env_path) is not None,
        "claude": shutil.which("claude", path=env_path) is not None,
        "codex": shutil.which("codex", path=env_path) is not None,
        "gh": shutil.which("gh", path=env_path) is not None,
        "git": shutil.which("git", path=env_path) is not None,
    }


def _find_tool_bin(name: str) -> str | None:
    home_local = Path.home() / ".local" / "bin"
    env_path = f"{home_local}:{os.environ.get('PATH', '')}"
    return shutil.which(name, path=env_path)


def _ws_encode_text(text: str) -> bytes:
    payload = text.encode("utf-8")
    length = len(payload)
    header = bytearray([0x81])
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
    if opcode == 0x8:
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
    if opcode == 0x9:
        conn.sendall(bytes([0x8A, 0x00]))
        return ""
    return chunks.decode("utf-8", errors="replace")


def _extract_json_payload(raw_text: str) -> dict | None:
    text = raw_text.strip()
    fence = re.search(r"```(?:json)?\s*([\s\S]*?)```", text)
    if fence:
        text = fence.group(1).strip()
    try:
        obj = json.loads(text)
        if isinstance(obj, dict):
            return obj
    except json.JSONDecodeError:
        brace = re.search(r"\{[\s\S]*\}", text)
        if brace:
            try:
                obj = json.loads(brace.group(0))
                if isinstance(obj, dict):
                    return obj
            except json.JSONDecodeError:
                pass
    return None


def _run_cli_prompt(tool: str, prompt: str, timeout: int = 90) -> tuple[int, str]:
    tools = _detect_cli_tools()
    chosen = tool
    if chosen == "auto":
        for cand in ("claude", "opencode", "codex"):
            if tools.get(cand):
                chosen = cand
                break
    bin_path = _find_tool_bin(chosen) if chosen in ("claude", "opencode", "codex") else None
    if not bin_path:
        return 127, f"CLI tool '{chosen}' not found in Termux PATH"

    if chosen == "claude":
        cmd = [bin_path, "-p", prompt]
    elif chosen == "opencode":
        cmd = [bin_path, "--auto", "--prompt", prompt, str(REPO_ROOT)]
    else:  # codex
        cmd = [bin_path, "exec", prompt]

    proc = subprocess.run(
        cmd,
        cwd=str(REPO_ROOT),
        capture_output=True,
        text=True,
        timeout=timeout,
    )
    out = (proc.stdout or "") + ("\n" + proc.stderr if proc.stderr else "")
    return proc.returncode, out.strip()


def _call_gemini(prompt: str, scoped: dict, ref_b64: str | None, ref_mime: str | None) -> dict:
    api_key = os.environ["GEMINI_API_KEY"]
    target_id = (scoped.get("target") or {}).get("id", "Canvas")
    sys_msg = (
        f"You are BAD GYM UI Copilot. Emit strict JSON: {{\"summary\":\"short helpful reply\",\"ops\":[...]}} "
        f"for target `{target_id}`. If greeting/question only, set ops=[]."
    )
    parts = [{"text": f"{sys_msg}\n\nCommand: {prompt}\nScopedContext: {json.dumps(scoped)}"}]
    if ref_b64 and ref_mime:
        parts.append({"inlineData": {"mimeType": ref_mime, "data": ref_b64}})
    body = json.dumps({
        "contents": [{"parts": parts}],
        "generationConfig": {"responseMimeType": "application/json", "temperature": 0.2},
    }).encode("utf-8")
    url = f"https://generativelanguage.googleapis.com/v1beta/models/gemini-3.8-flash:generateContent?key={api_key}"
    req = urllib.request.Request(url, data=body, headers={"Content-Type": "application/json"}, method="POST")
    with urllib.request.urlopen(req, timeout=20) as resp:
        data = json.loads(resp.read().decode("utf-8"))
    text = data["candidates"][0]["content"]["parts"][0]["text"]
    return json.loads(text)


def _heuristic_response(prompt: str, target_id: str) -> dict:
    q = prompt.lower().strip()
    if any(w in q for w in ("hello", "hi", "hey", "working", "capable", "hearing", "kaise", "namaste")) and not any(
        k in q for k in ("glass", "clip", "zoom", "color", "emerald", "gold", "purple", "border", "font", "move", "pulse")
    ):
        return {
            "summary": f"Termux Bridge connected! Target '{target_id}' par command dene ke liye bolein (e.g. 'glass 18dp', 'emerald glow', ya 'Scan & Fix Code').",
            "ops": [],
        }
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


def _execute_code_job(job_id: str, prompt: str, cli_tool: str, auto_push: bool) -> None:
    def update(progress: float, stage: str, done: bool = False, error: str | None = None, output: str = "") -> None:
        with _JOBS_LOCK:
            _JOBS[job_id] = {
                "jobId": job_id,
                "progress": progress,
                "stage": stage,
                "done": done,
                "error": error,
                "output": output[-1200:] if output else "",
            }

    try:
        update(0.18, f"Scanning repository ({cli_tool})...")
        full_prompt = (
            "You are running inside BAD GYM Flutter Android repo (/data/user/0/ai.antigem/files/home/projects/bad-gym). "
            "Apply the minimal clean fix requested by the owner, preserve all existing tests, and report what changed.\n\n"
            f"Owner Request: {prompt}"
        )
        rc, out = _run_cli_prompt(cli_tool, full_prompt, timeout=180)
        if rc != 0:
            update(1.0, f"{cli_tool} finished with notice (rc={rc})", done=True, error=out[-400:], output=out)
            return

        update(0.68, "Formatting Dart sources...")
        subprocess.run(["dart", "format", "lib", "test"], cwd=str(REPO_ROOT), capture_output=True, text=True)

        diff_res = subprocess.run(["git", "status", "--short"], cwd=str(REPO_ROOT), capture_output=True, text=True)
        changed = diff_res.stdout.strip()
        if auto_push and changed:
            update(0.84, "Committing & pushing to GitHub CI...")
            subprocess.run(["git", "add", "-A"], cwd=str(REPO_ROOT), capture_output=True, text=True)
            subprocess.run(
                ["git", "commit", "-m", f"ai-bridge: {prompt[:48]}"],
                cwd=str(REPO_ROOT),
                capture_output=True,
                text=True,
            )
            push = subprocess.run(
                ["git", "push", "origin", "HEAD"],
                cwd=str(REPO_ROOT),
                capture_output=True,
                text=True,
            )
            if push.returncode != 0:
                update(1.0, "Git push failed", done=True, error=push.stderr[-300:], output=out)
                return
            notify_script = REPO_ROOT / "tool" / "ai_notify.sh"
            if notify_script.exists():
                subprocess.run(
                    ["bash", str(notify_script), "--type", "apk_ready", "--title", "Termux AI Code Push Done", "--body", prompt[:80]],
                    cwd=str(REPO_ROOT),
                    capture_output=True,
                )
            update(1.0, "Pushed to GitHub CI!", done=True, output=out)
        else:
            update(1.0, "Repo scan/fix complete (no push needed)", done=True, output=out)
    except Exception as exc:
        update(1.0, f"Code task error: {exc}", done=True, error=str(exc))


class BridgeHandler(BaseHTTPRequestHandler):
    def log_message(self, format: str, *args) -> None:
        return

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
                    "protocol": "badgym.termux_bridge/v3",
                    "tools": _detect_cli_tools(),
                    "activeRooms": room_counts,
                },
            )
            return
        if parsed.path.startswith("/job/"):
            job_id = parsed.path.split("/job/", 1)[1]
            with _JOBS_LOCK:
                job = _JOBS.get(job_id)
            if job is None:
                self._send_json(404, {"error": "Job not found"})
            else:
                self._send_json(200, job)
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

        if self.path == "/code-task":
            prompt = (data.get("prompt") or "").strip()
            if not prompt:
                self._send_json(400, {"error": "Empty code task prompt"})
                return
            cli_tool = data.get("cliTool", "auto")
            auto_push = bool(data.get("autoPush", False))
            job_id = f"job_{int(time.time() * 1000)}"
            with _JOBS_LOCK:
                _JOBS[job_id] = {
                    "jobId": job_id,
                    "progress": 0.05,
                    "stage": "Queued in AntiGem Termux...",
                    "done": False,
                }
            threading.Thread(
                target=_execute_code_job,
                args=(job_id, prompt, cli_tool, auto_push),
                daemon=True,
            ).start()
            self._send_json(202, {"jobId": job_id})
            return

        if self.path == "/run":
            prompt = data.get("prompt", "")
            scoped = data.get("scopedContext") or {}
            cli_tool = data.get("cliTool", "auto")
            target_id = (scoped.get("target") or {}).get("id", "Canvas")
            ref_b64 = data.get("referenceImageBase64")
            ref_mime = data.get("referenceImageMime")
            try:
                if cli_tool in ("claude", "opencode", "codex"):
                    cli_prompt = (
                        f"You are BAD GYM UI Copilot. Output ONLY raw JSON {{\"summary\":\"...\",\"ops\":[...]}} "
                        f"for target '{target_id}'. Allowed ops: setStyle, setTypography, setImageFx, setMotion, move, resize, setClip, autoFixContrast. "
                        f"If greeting/question only, set ops=[]. Command: {prompt}. ScopedContext: {json.dumps(scoped)}"
                    )
                    rc, out = _run_cli_prompt(cli_tool, cli_prompt, timeout=35)
                    parsed = _extract_json_payload(out) if rc == 0 else None
                    if parsed and "ops" in parsed:
                        self._send_json(200, parsed)
                        return
                if os.environ.get("GEMINI_API_KEY"):
                    result = _call_gemini(prompt, scoped, ref_b64, ref_mime)
                else:
                    result = _heuristic_response(prompt, target_id)
                self._send_json(200, result)
            except (urllib.error.URLError, KeyError, json.JSONDecodeError, subprocess.SubprocessError) as exc:
                fallback = _heuristic_response(prompt, target_id)
                fallback["summary"] = f"{fallback['summary']} (Bridge fallback: {exc})"
                self._send_json(200, fallback)
            return

        self._send_json(404, {"error": "Unknown route"})


def main() -> None:
    parser = argparse.ArgumentParser(description="BAD GYM AntiGem Termux & Wi-Fi Collab Bridge")
    parser.add_argument("--host", default="0.0.0.0")
    parser.add_argument("--port", type=int, default=8765)
    args = parser.parse_args()
    server = ThreadingHTTPServer((args.host, args.port), BridgeHandler)
    print(f"[badgym-bridge] Listening on http://{args.host}:{args.port} (CLI Tools={_detect_cli_tools()}, WebSocket /collab enabled)")
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        print("\n[badgym-bridge] Stopped.")


if __name__ == "__main__":
    main()
