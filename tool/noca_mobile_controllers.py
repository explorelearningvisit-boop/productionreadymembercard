#!/usr/bin/env python3
"""NVIDIA NOCA-Compatible Mobile 3-Controller Daemon (`:8000`, `:8001`, `:8002`).

Zero-bloat pure-Python stdlib implementation of the 3 decoupled controllers used
by NVIDIA Open Computer Agent (NOCA) adapted natively for Android Termux + ADB:
  - :8000 Computer Controller -> `/health`, `/screenshot`, `/observe`, `/act`
      Captures `:8766/agent/full-screenshot` or `adb screencap`, inspects
      `/agent/spatial-map` + `uiautomator`, runs `dp_edit`, `ui_action`,
      `ui_schema`, `multi_cursor`, `self_test`, and `adb_tap`/`adb_swipe`/`adb_text`.
  - :8001 Browser Controller -> `/health`, `/fetch`, `/open`
      Safe HTTP title/text/link inspector + Android browser launcher (never bypasses
      CAPTCHAs, login gates, or anti-bot protections).
  - :8002 Terminal & Hot-Reload Controller -> `/health`, `/file/read`, `/schema/patch`,
      `/schema/bake-dart`, `/hot-reload`
      Reads/updates mobile `live_ui_schema.json`, triggers active `flutter attach`
      hot reload via control FIFO (`r\n`), and exports finalized Dart constants.
"""
from __future__ import annotations

import argparse
import base64
import html.parser
import json
import os
import re
import signal
import subprocess
import sys
import threading
import time
import urllib.error
import urllib.parse
import urllib.request
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from typing import Any

REPO_ROOT = Path(__file__).resolve().parent.parent
if str(REPO_ROOT / "tool") not in sys.path:
    sys.path.insert(0, str(REPO_ROOT / "tool"))

import export_schema_to_dart as _esd  # noqa: E402

DEFAULT_AGENT_URL = os.environ.get("BADGYM_AGENT_URL", "http://127.0.0.1:8766")
SCHEMA_PATH = Path("/sdcard/Download/BADGYM_ASSETS_INBOX/live_ui_schema.json")
FALLBACK_SCHEMA_PATH = REPO_ROOT / ".antigem" / "live_ui_schema.json"
HOT_RELOAD_FIFO = Path(os.environ.get("TMPDIR", "/tmp")) / "badgym_flutter_attach.fifo"

_ADB_LOCK = threading.Lock()


def _http_json(
    method: str,
    url: str,
    payload: dict[str, Any] | None = None,
    timeout: float = 5.0,
) -> dict[str, Any]:
    data = json.dumps(payload).encode("utf-8") if payload is not None else None
    headers = {"Content-Type": "application/json"} if payload is not None else {}
    req = urllib.request.Request(url, data=data, headers=headers, method=method)
    with urllib.request.urlopen(req, timeout=timeout) as resp:
        return json.loads(resp.read().decode("utf-8"))


def _active_adb_device() -> str | None:
    try:
        proc = subprocess.run(["adb", "devices"], capture_output=True, text=True, timeout=3)
        for line in (proc.stdout or "").splitlines()[1:]:
            parts = line.split()
            if len(parts) >= 2 and parts[1] == "device":
                return parts[0]
    except Exception:
        pass
    return None


def computer_capture_screenshot(agent_url: str = DEFAULT_AGENT_URL) -> dict[str, Any]:
    base = agent_url.rstrip("/")
    for ep, src in (
        ("/agent/full-screenshot?pixelRatio=1.0&format=base64", "in_app_full_8766"),
        ("/agent/screenshot?pixelRatio=1.0&format=base64", "in_app_canvas_8766"),
    ):
        try:
            res = _http_json("GET", f"{base}{ep}", timeout=3.5)
            b64 = str(res.get("pngBase64") or "")
            if res.get("ok") and b64:
                return {"ok": True, "source": src, "pngBase64": b64, "byteLength": len(b64)}
        except Exception:
            pass

    dev = _active_adb_device()
    if dev:
        try:
            proc = subprocess.run(["adb", "-s", dev, "exec-out", "screencap", "-p"], capture_output=True, timeout=6)
            if proc.returncode == 0 and proc.stdout.startswith(b"\x89PNG\r\n\x1a\n"):
                return {
                    "ok": True,
                    "source": f"adb:{dev}",
                    "pngBase64": base64.b64encode(proc.stdout).decode("ascii"),
                    "byteLength": len(proc.stdout),
                }
        except Exception:
            pass
    return {"ok": False, "error": "Neither :8766 nor ADB device screenshot channel available"}


def computer_observe(agent_url: str = DEFAULT_AGENT_URL, include_screenshot: bool = True) -> dict[str, Any]:
    base = agent_url.rstrip("/")
    spatial: dict[str, Any] = {}
    schema: dict[str, Any] = {}
    cursors: dict[str, Any] = {}
    for key, ep in (
        ("spatial", "/agent/spatial-map"),
        ("schema", "/agent/ui-schema"),
        ("cursors", "/agent/cursor-snapshot"),
    ):
        try:
            val = _http_json("GET", f"{base}{ep}", timeout=3.0)
            if key == "spatial":
                spatial = val
            elif key == "schema":
                schema = val.get("schema") if isinstance(val.get("schema"), dict) else val
            else:
                cursors = val
        except Exception:
            pass
    shot = computer_capture_screenshot(base) if include_screenshot else {"ok": False, "skipped": True}
    return {
        "ok": True,
        "controller": "noca-mobile-computer/1.0",
        "adbDevice": _active_adb_device(),
        "screenshotSource": shot.get("source"),
        "pngBase64": shot.get("pngBase64") if shot.get("ok") else None,
        "elementCount": spatial.get("elementCount", 0),
        "elements": list((spatial.get("elements") or {}).keys()),
        "schemaRevision": schema.get("revision"),
        "activeCursors": cursors.get("activeCount", 0),
    }


def computer_act(payload: dict[str, Any], agent_url: str = DEFAULT_AGENT_URL) -> dict[str, Any]:
    act = str(payload.get("type") or payload.get("action") or "").strip().lower()
    base = agent_url.rstrip("/")

    if act == "dp_edit":
        fields = payload.get("fields") if isinstance(payload.get("fields"), dict) else dict(payload)
        fields.pop("type", None)
        fields.pop("action", None)
        return {"ok": True, "type": act, "result": _http_json("POST", f"{base}/agent/dp-edit", fields, timeout=4.0)}
    if act == "ui_action":
        op_data = payload.get("payload") if isinstance(payload.get("payload"), dict) else dict(payload)
        op_data.pop("type", None)
        return {"ok": True, "type": act, "result": _http_json("POST", f"{base}/agent/ui-action", op_data, timeout=4.0)}
    if act == "ui_schema":
        patch = payload.get("patch") if isinstance(payload.get("patch"), dict) else {}
        return {"ok": True, "type": act, "result": _http_json("POST", f"{base}/agent/ui-schema", patch, timeout=4.0)}
    if act == "cursor_event":
        ev = payload.get("event") if isinstance(payload.get("event"), dict) else dict(payload)
        ev.pop("type", None)
        return {"ok": True, "type": act, "result": _http_json("POST", f"{base}/agent/cursor-event", ev, timeout=3.0)}
    if act == "self_test":
        return {"ok": True, "type": act, "result": _http_json("POST", f"{base}/agent/self-test-all", {}, timeout=12.0)}

    if act in ("adb_tap", "adb_swipe", "adb_text", "adb_key"):
        dev = _active_adb_device()
        if not dev:
            return {"ok": False, "type": act, "error": "No ADB device connected"}
        with _ADB_LOCK:
            if act == "adb_tap":
                cmd = ["adb", "-s", dev, "shell", "input", "tap", str(int(payload.get("x", 0))), str(int(payload.get("y", 0)))]
            elif act == "adb_swipe":
                cmd = [
                    "adb", "-s", dev, "shell", "input", "swipe",
                    str(int(payload.get("x1", 0))), str(int(payload.get("y1", 0))),
                    str(int(payload.get("x2", 0))), str(int(payload.get("y2", 0))),
                    str(int(payload.get("ms", 260))),
                ]
            elif act == "adb_key":
                cmd = ["adb", "-s", dev, "shell", "input", "keyevent", str(payload.get("key", "KEYCODE_BACK"))]
            else:
                txt = str(payload.get("text") or "").replace(" ", "%s")[:140]
                cmd = ["adb", "-s", dev, "shell", "input", "text", txt]
            proc = subprocess.run(cmd, capture_output=True, text=True, timeout=6)
        return {"ok": proc.returncode == 0, "type": act, "device": dev}

    return {"ok": False, "error": f"Unsupported NOCA computer action: {act}"}


class _HTMLTextExtractor(html.parser.HTMLParser):
    def __init__(self) -> None:
        super().__init__()
        self._skip = False
        self.in_title = False
        self.title = ""
        self.chunks: list[str] = []
        self.links: list[str] = []

    def handle_starttag(self, tag: str, attrs: list[tuple[str, str | None]]) -> None:
        t = tag.lower()
        if t in ("script", "style", "noscript"):
            self._skip = True
        elif t == "title":
            self.in_title = True
        elif t == "a":
            for k, v in attrs:
                if k == "href" and v and v.startswith(("http://", "https://")) and len(self.links) < 12:
                    self.links.append(v)

    def handle_endtag(self, tag: str) -> None:
        t = tag.lower()
        if t in ("script", "style", "noscript"):
            self._skip = False
        elif t == "title":
            self.in_title = False

    def handle_data(self, data: str) -> None:
        if self._skip:
            return
        txt = re.sub(r"\s+", " ", data).strip()
        if not txt:
            return
        if self.in_title:
            self.title = f"{self.title} {txt}".strip()
        elif len(self.chunks) < 60:
            self.chunks.append(txt)


def browser_fetch(url: str, max_bytes: int = 131072) -> dict[str, Any]:
    clean = (url or "").strip()
    if not clean.startswith(("http://", "https://")):
        return {"ok": False, "error": "Only http:// and https:// URLs supported"}
    req = urllib.request.Request(clean, headers={"User-Agent": "BADGYM-NOCA-Browser/1.0"})
    try:
        with urllib.request.urlopen(req, timeout=10) as resp:
            ctype = resp.headers.get("Content-Type", "")
            raw = resp.read(max_bytes).decode("utf-8", errors="replace")
            status = getattr(resp, "status", 200)
        parser = _HTMLTextExtractor()
        parser.feed(raw)
        return {
            "ok": True,
            "url": clean,
            "status": status,
            "contentType": ctype,
            "title": parser.title[:160],
            "textPreview": " ".join(parser.chunks)[:1800],
            "links": parser.links,
        }
    except Exception as exc:
        return {"ok": False, "url": clean, "error": str(exc)}


def browser_fetch_lottie(url: str, max_bytes: int = 262144) -> dict[str, Any]:
    """Fetches & validates a public Lottie JSON URL (never bypasses logins/CAPTCHAs)."""
    clean = (url or "").strip()
    if not clean.startswith(("http://", "https://")):
        return {"ok": False, "error": "Only http:// and https:// Lottie JSON URLs supported"}
    req = urllib.request.Request(clean, headers={"User-Agent": "BADGYM-NOCA-Browser/1.0"})
    try:
        with urllib.request.urlopen(req, timeout=10) as resp:
            raw = resp.read(max_bytes).decode("utf-8", errors="replace")
        obj = json.loads(raw)
        if not isinstance(obj, dict) or "layers" not in obj:
            return {"ok": False, "url": clean, "error": "URL did not return valid Lottie JSON ('layers' missing)"}
        return {
            "ok": True,
            "url": clean,
            "version": obj.get("v"),
            "name": obj.get("nm") or Path(urllib.parse.urlparse(clean).path).stem or "Lottie",
            "layersCount": len(obj.get("layers") or []),
            "lottieJson": json.dumps(obj),
        }
    except Exception as exc:
        return {"ok": False, "url": clean, "error": str(exc)}


def terminal_run_smart_tests() -> dict[str, Any]:
    """Runs incremental changed-file tests without wasting full-suite time."""
    script = REPO_ROOT / "tool" / "smart_test_select.sh"
    if not script.exists():
        return {"ok": False, "error": "tool/smart_test_select.sh missing"}
    try:
        proc = subprocess.run(["bash", str(script), "--dry-run"], capture_output=True, text=True, timeout=10)
        return {"ok": proc.returncode == 0, "plan": (proc.stdout or "").strip()}
    except Exception as exc:
        return {"ok": False, "error": str(exc)}


def terminal_patch_schema(patch: dict[str, Any], agent_url: str = DEFAULT_AGENT_URL) -> dict[str, Any]:
    """Updates mobile JSON schema file AND live `:8766/agent/ui-schema`."""
    saved_path = ""
    for target in (SCHEMA_PATH, FALLBACK_SCHEMA_PATH):
        try:
            cur = json.loads(target.read_text(encoding="utf-8")) if target.exists() else {}
            if not isinstance(cur, dict):
                cur = {}
            cur.update(patch)
            cur["revision"] = int(cur.get("revision") or 0) + 1
            target.parent.mkdir(parents=True, exist_ok=True)
            target.write_text(json.dumps(cur, indent=2) + "\n", encoding="utf-8")
            saved_path = str(target)
            break
        except Exception:
            continue
    live_res: dict[str, Any] = {}
    try:
        live_res = _http_json("POST", f"{agent_url.rstrip('/')}/agent/ui-schema", patch, timeout=3.5)
    except Exception as exc:
        live_res = {"ok": False, "error": str(exc)}
    return {"ok": bool(saved_path or live_res.get("ok")), "savedPath": saved_path, "liveSync": live_res}


def terminal_trigger_hot_reload(full_restart: bool = False) -> dict[str, Any]:
    if not HOT_RELOAD_FIFO.exists():
        return {"ok": False, "error": "No active flutter attach FIFO session; launch tool/hot_reload_attach.sh first"}
    try:
        with HOT_RELOAD_FIFO.open("w", encoding="utf-8") as fh:
            fh.write("R\n" if full_restart else "r\n")
            fh.flush()
        return {"ok": True, "command": "hot_restart" if full_restart else "hot_reload"}
    except Exception as exc:
        return {"ok": False, "error": str(exc)}


def _safe_repo_path(rel_or_abs: str) -> Path | None:
    try:
        p = Path(rel_or_abs)
        resolved = p.resolve() if p.is_absolute() else (REPO_ROOT / p).resolve()
        allowed_roots = (REPO_ROOT.resolve(), Path("/sdcard/Download/BADGYM_ASSETS_INBOX").resolve())
        if any(resolved == root or root in resolved.parents for root in allowed_roots):
            return resolved
    except Exception:
        pass
    return None


def make_handler(role: str, agent_url: str) -> type[BaseHTTPRequestHandler]:
    class _NocaControllerHandler(BaseHTTPRequestHandler):
        protocol_version = "HTTP/1.1"

        def log_message(self, format: str, *args: Any) -> None:  # noqa: A002
            return

        def _send_json(self, code: int, data: dict[str, Any]) -> None:
            raw = json.dumps(data, ensure_ascii=False).encode("utf-8")
            self.send_response(code)
            self.send_header("Content-Type", "application/json; charset=utf-8")
            self.send_header("Content-Length", str(len(raw)))
            self.end_headers()
            self.wfile.write(raw)

        def _read_json(self) -> dict[str, Any]:
            n = int(self.headers.get("Content-Length") or "0")
            if n <= 0:
                return {}
            body = self.rfile.read(n).decode("utf-8")
            obj = json.loads(body) if body.strip() else {}
            return obj if isinstance(obj, dict) else {}

        def do_GET(self) -> None:  # noqa: N802
            path = urllib.parse.urlparse(self.path).path
            if path == "/health":
                self._send_json(200, {
                    "ok": True,
                    "controller": role,
                    "adbDevice": _active_adb_device(),
                    "hotReloadReady": HOT_RELOAD_FIFO.exists(),
                })
                return
            if role == "computer":
                if path == "/roots":
                    self._send_json(200, computer_observe(agent_url, include_screenshot=False))
                    return
                if path == "/screenshot":
                    res = computer_capture_screenshot(agent_url)
                    self._send_json(200 if res.get("ok") else 503, res)
                    return
                if path == "/observe":
                    qs = urllib.parse.parse_qs(urllib.parse.urlparse(self.path).query)
                    inc_shot = (qs.get("screenshot") or ["1"])[0] != "0"
                    self._send_json(200, computer_observe(agent_url, include_screenshot=inc_shot))
                    return
            if role == "browser" and path == "/sessions":
                self._send_json(200, {"ok": True, "controller": "browser", "mode": "safe-http-plus-intent"})
                return
            self._send_json(404, {"ok": False, "error": f"Unknown GET {path} on {role}"})

        def do_POST(self) -> None:  # noqa: N802
            path = urllib.parse.urlparse(self.path).path
            try:
                data = self._read_json()
            except Exception as exc:
                self._send_json(400, {"ok": False, "error": f"Invalid JSON: {exc}"})
                return

            if role == "computer" and path == "/act":
                res = computer_act(data, agent_url)
                self._send_json(200 if res.get("ok") else 400, res)
                return

            if role == "browser":
                if path == "/fetch":
                    res = browser_fetch(str(data.get("url") or ""))
                    self._send_json(200 if res.get("ok") else 400, res)
                    return
                if path == "/fetch-lottie":
                    res = browser_fetch_lottie(str(data.get("url") or ""))
                    self._send_json(200 if res.get("ok") else 400, res)
                    return
                if path == "/open":
                    url = str(data.get("url") or "").strip()
                    if not url.startswith(("http://", "https://")):
                        self._send_json(400, {"ok": False, "error": "Invalid URL"})
                        return
                    subprocess.run(["termux-open-url", url], timeout=4, check=False)
                    self._send_json(200, {"ok": True, "opened": url})
                    return

            if role == "terminal":
                if path == "/file/read":
                    p = _safe_repo_path(str(data.get("path") or ""))
                    if not p or not p.exists():
                        self._send_json(404, {"ok": False, "error": "File not found or outside workspace"})
                        return
                    start = max(1, int(data.get("startLine") or 1))
                    end = max(start, int(data.get("endLine") or (start + 120)))
                    lines = p.read_text(encoding="utf-8", errors="replace").splitlines()[start - 1 : end]
                    self._send_json(200, {"ok": True, "path": str(p), "startLine": start, "lines": lines})
                    return
                if path == "/schema/patch":
                    res = terminal_patch_schema(data, agent_url)
                    self._send_json(200 if res.get("ok") else 400, res)
                    return
                if path == "/schema/bake-dart":
                    inp = SCHEMA_PATH if SCHEMA_PATH.exists() else FALLBACK_SCHEMA_PATH
                    schema = json.loads(inp.read_text(encoding="utf-8")) if inp.exists() else {}
                    out = _esd.export_schema_dict_to_dart(schema, _esd.DEFAULT_OUT)
                    self._send_json(200, {"ok": True, "exported": str(out)})
                    return
                if path == "/hot-reload":
                    res = terminal_trigger_hot_reload(bool(data.get("fullRestart", False)))
                    self._send_json(200 if res.get("ok") else 400, res)
                    return
                if path == "/smart-test":
                    res = terminal_run_smart_tests()
                    self._send_json(200 if res.get("ok") else 400, res)
                    return

            self._send_json(404, {"ok": False, "error": f"Unknown POST {path} on {role}"})

    return _NocaControllerHandler


def serve_all_controllers(
    *,
    host: str = "127.0.0.1",
    computer_port: int = 8000,
    browser_port: int = 8001,
    terminal_port: int = 8002,
    agent_url: str = DEFAULT_AGENT_URL,
) -> list[ThreadingHTTPServer]:
    specs = (
        ("computer", computer_port),
        ("browser", browser_port),
        ("terminal", terminal_port),
    )
    servers: list[ThreadingHTTPServer] = []
    for role, port in specs:
        srv = ThreadingHTTPServer((host, port), make_handler(role, agent_url))
        srv.daemon_threads = True
        servers.append(srv)
        t = threading.Thread(target=srv.serve_forever, daemon=True)
        t.start()
        print(f"[noca-{role}] Listening on http://{host}:{port}", flush=True)
    return servers


def main() -> int:
    ap = argparse.ArgumentParser(description="NOCA Mobile 3-Controller Stack (:8000, :8001, :8002)")
    ap.add_argument("--host", default="127.0.0.1")
    ap.add_argument("--computer-port", type=int, default=8000)
    ap.add_argument("--browser-port", type=int, default=8001)
    ap.add_argument("--terminal-port", type=int, default=8002)
    ap.add_argument("--agent-url", default=DEFAULT_AGENT_URL)
    args = ap.parse_args()

    servers = serve_all_controllers(
        host=args.host,
        computer_port=args.computer_port,
        browser_port=args.browser_port,
        terminal_port=args.terminal_port,
        agent_url=args.agent_url,
    )
    stop_evt = threading.Event()
    signal.signal(signal.SIGTERM, lambda *_: stop_evt.set())
    signal.signal(signal.SIGINT, lambda *_: stop_evt.set())
    try:
        while not stop_evt.is_set():
            time.sleep(0.5)
    finally:
        for s in servers:
            s.shutdown()
            s.server_close()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
