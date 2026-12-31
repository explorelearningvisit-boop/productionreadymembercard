#!/usr/bin/env python3
"""
Tailscale-only Remote Device Bridge Daemon for Xiaomi Android (Phone side).
Binds STRICTLY to the phone's Tailscale IPv4 (e.g. 100.123.18.54:9090),
requires a 32-byte random Bearer token, and exposes live screen capture,
UI tree inspection, tap/swipe/type, app launch, and APK install via rish/adb.
"""
from __future__ import annotations

import argparse
import base64
import gzip
import hmac
import json
import os
import re
import secrets
import shlex
import sqlite3
import subprocess
import sys
import tempfile
import urllib.parse
import xml.etree.ElementTree as ET
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

TOKEN_FILE = Path.home() / ".config" / "badgym-phone-remote" / "token"
APK_STAGING_DIR = Path("/sdcard/Download/BADGYM_APP")


def ensure_token() -> str:
    TOKEN_FILE.parent.mkdir(parents=True, exist_ok=True)
    if TOKEN_FILE.exists():
        tok = TOKEN_FILE.read_text(encoding="utf-8").strip()
        if len(tok) >= 24:
            return tok
    tok = secrets.token_urlsafe(24)
    TOKEN_FILE.write_text(tok + "\n", encoding="utf-8")
    os.chmod(TOKEN_FILE, 0o600)
    return tok


def detect_tailscale_ip() -> str:
    # Tailscale Android uses tun0/tun1/etc. (100.64.0.0/10 CGNAT range).
    # Scan all interfaces via ifconfig / ip / rish without hardcoding tun0.
    ts_re = re.compile(r"\b(100\.(?:6[4-9]|[7-9]\d|1[01]\d|12[0-7])\.\d{1,3}\.\d{1,3})\b")
    for cmd in (["ifconfig"], ["ip", "-4", "addr", "show"], ["rish", "-c", "ip -4 addr show 2>/dev/null || ifconfig 2>/dev/null"]):
        try:
            out = subprocess.run(cmd, text=True, capture_output=True, timeout=4).stdout
            m = ts_re.search(out)
            if m:
                return m.group(1)
        except Exception:
            pass
    return "127.0.0.1"


def run_device_shell(cmd: str, timeout: int = 20) -> tuple[int, str, str]:
    res = subprocess.run(["rish", "-c", cmd], text=True, capture_output=True, timeout=timeout)
    if res.returncode == 0 or "Shizuku is not running" not in (res.stderr + res.stdout):
        return res.returncode, res.stdout, res.stderr
    res2 = subprocess.run(["adb", "shell", cmd], text=True, capture_output=True, timeout=timeout)
    return res2.returncode, res2.stdout, res2.stderr


def capture_screenshot_png() -> bytes:
    tmp = Path(tempfile.gettempdir()) / f"sc_{os.getpid()}.png"
    remote_tmp = f"/data/local/tmp/remote_sc_{os.getpid()}.png"
    rc, _, err = run_device_shell(f"screencap -p {remote_tmp} && chmod 644 {remote_tmp}", timeout=10)
    if rc != 0:
        raise RuntimeError(f"screencap failed: {err}")
    try:
        data = Path(remote_tmp).read_bytes() if Path(remote_tmp).exists() else b""
        if not data:
            r2 = subprocess.run(["rish", "-c", f"cat {remote_tmp}"], capture_output=True, timeout=10)
            if r2.returncode == 0 and r2.stdout:
                data = r2.stdout
            else:
                r3 = subprocess.run(["adb", "exec-out", f"cat {remote_tmp}"], capture_output=True, timeout=10)
                data = r3.stdout
        return data
    finally:
        run_device_shell(f"rm -f {remote_tmp}", timeout=5)
        tmp.unlink(missing_ok=True)


def dump_ui_nodes() -> list[dict]:
    remote_xml = f"/data/local/tmp/remote_ui_{os.getpid()}.xml"
    rc, out, err = run_device_shell(
        f"uiautomator dump {remote_xml} >/dev/null 2>&1 && chmod 644 {remote_xml} && cat {remote_xml}; rm -f {remote_xml}",
        timeout=12,
    )
    idx = out.find("<hierarchy")
    if idx < 0:
        raise RuntimeError(f"uiautomator dump empty (rc={rc}): {err[:200]}")
    root = ET.fromstring(out[idx:])
    nodes = []
    for n in root.iter("node"):
        txt = n.attrib.get("text", "")
        desc = n.attrib.get("content-desc", "")
        clickable = n.attrib.get("clickable", "false") == "true"
        cls = n.attrib.get("class", "").split(".")[-1]
        bounds = n.attrib.get("bounds", "")
        if txt or desc or clickable or cls == "EditText":
            nums = [int(x) for x in re.findall(r"\d+", bounds)]
            cx = (nums[0] + nums[2]) // 2 if len(nums) == 4 else 0
            cy = (nums[1] + nums[3]) // 2 if len(nums) == 4 else 0
            nodes.append(
                {
                    "class": cls,
                    "text": txt[:120],
                    "desc": desc[:80],
                    "clickable": clickable,
                    "bounds": bounds,
                    "center": [cx, cy],
                }
            )
    return nodes[:140]


def make_handler(expected_token: str):
    class Handler(BaseHTTPRequestHandler):
        def log_message(self, fmt: str, *args) -> None:
            return

        def _auth(self) -> bool:
            hdr = self.headers.get("Authorization", "")
            tok = hdr[7:].strip() if hdr.startswith("Bearer ") else ""
            return bool(tok) and hmac.compare_digest(tok, expected_token)

        def _send_json(self, code: int, obj: dict) -> None:
            raw = json.dumps(obj).encode("utf-8")
            self.send_response(code)
            self.send_header("Content-Type", "application/json")
            self.send_header("Content-Length", str(len(raw)))
            self.end_headers()
            self.wfile.write(raw)

        def _read_json(self) -> dict:
            n = int(self.headers.get("Content-Length", "0") or "0")
            if n <= 0 or n > 128 * 1024 * 1024:
                return {}
            raw = self.rfile.read(n)
            return json.loads(raw.decode("utf-8"))

        def do_GET(self) -> None:
            if not self._auth():
                self._send_json(401, {"error": "Unauthorized"})
                return
            if self.path == "/health":
                rc, out, _ = run_device_shell("id", timeout=5)
                self._send_json(200, {"ok": rc == 0, "shell": out.strip(), "tailscale_ip": detect_tailscale_ip()})
                return
            if self.path == "/screenshot":
                try:
                    png = capture_screenshot_png()
                    self.send_response(200)
                    self.send_header("Content-Type", "image/png")
                    self.send_header("Content-Length", str(len(png)))
                    self.end_headers()
                    self.wfile.write(png)
                except Exception as exc:
                    self._send_json(500, {"error": str(exc)})
                return
            if self.path == "/ui":
                try:
                    nodes = dump_ui_nodes()
                    self._send_json(200, {"count": len(nodes), "nodes": nodes})
                except Exception as exc:
                    self._send_json(500, {"error": str(exc)})
                return
            if self.path == "/sync/manifest":
                ag_dir = Path.home() / ".gemini" / "antigravity-cli"
                files: dict[str, dict[str, float | int]] = {}
                csum = ag_dir / "conversation_summaries.db"
                if csum.is_file():
                    st = csum.stat()
                    files["conversation_summaries.db"] = {"size": st.st_size, "mtime": round(st.st_mtime, 3)}
                cdir = ag_dir / "conversations"
                if cdir.is_dir():
                    for p in cdir.glob("*.db"):
                        if p.is_file():
                            st = p.stat()
                            files[f"conversations/{p.name}"] = {"size": st.st_size, "mtime": round(st.st_mtime, 3)}
                self._send_json(200, {"ok": True, "files": files})
                return
            if self.path.startswith("/sync/pull-db"):
                parsed = urllib.parse.urlparse(self.path)
                rel = (urllib.parse.parse_qs(parsed.query).get("rel") or [""])[0].strip()
                ag_dir = Path.home() / ".gemini" / "antigravity-cli"
                if rel == "conversation_summaries.db":
                    target = ag_dir / "conversation_summaries.db"
                elif rel.startswith("conversations/") and re.fullmatch(r"conversations/[A-Za-z0-9._-]+\.db", rel):
                    target = ag_dir / rel
                else:
                    self._send_json(400, {"error": "Invalid rel path"})
                    return
                if not target.is_file():
                    self._send_json(404, {"error": "DB not found"})
                    return
                with tempfile.NamedTemporaryFile(suffix=".db", delete=False) as tf:
                    tmp_db = tf.name
                try:
                    c1 = sqlite3.connect(f"file:{target}?mode=ro", uri=True)
                    c2 = sqlite3.connect(tmp_db)
                    c1.backup(c2)
                    c1.close()
                    c2.close()
                    gz = gzip.compress(Path(tmp_db).read_bytes(), compresslevel=1)
                finally:
                    Path(tmp_db).unlink(missing_ok=True)
                self.send_response(200)
                self.send_header("Content-Type", "application/gzip")
                self.send_header("Content-Length", str(len(gz)))
                self.end_headers()
                self.wfile.write(gz)
                return
            self._send_json(404, {"error": "Not found"})

        def do_POST(self) -> None:
            if not self._auth():
                self._send_json(401, {"error": "Unauthorized"})
                return
            try:
                body = self._read_json()
                if self.path == "/tap":
                    x, y = int(body["x"]), int(body["y"])
                    rc, _, err = run_device_shell(f"input tap {x} {y}", timeout=8)
                    self._send_json(200 if rc == 0 else 500, {"ok": rc == 0, "error": err})
                    return
                if self.path == "/swipe":
                    x1, y1 = int(body["x1"]), int(body["y1"])
                    x2, y2 = int(body["x2"]), int(body["y2"])
                    ms = int(body.get("ms", 300))
                    rc, _, err = run_device_shell(f"input swipe {x1} {y1} {x2} {y2} {ms}", timeout=8)
                    self._send_json(200 if rc == 0 else 500, {"ok": rc == 0, "error": err})
                    return
                if self.path == "/type":
                    txt = str(body.get("text", ""))
                    if not txt:
                        self._send_json(400, {"error": "Empty text"})
                        return
                    rc, _, err = run_device_shell(f"input text {shlex.quote(txt)}", timeout=10)
                    self._send_json(200 if rc == 0 else 500, {"ok": rc == 0, "error": err})
                    return
                if self.path == "/key":
                    kc = re.sub(r"[^A-Za-z0-9_]", "", str(body.get("keycode", "4")))
                    rc, _, err = run_device_shell(f"input keyevent {kc}", timeout=8)
                    self._send_json(200 if rc == 0 else 500, {"ok": rc == 0, "error": err})
                    return
                if self.path == "/launch":
                    comp = str(body.get("component", "")).strip()
                    url = str(body.get("url", "")).strip()
                    pkg = str(body.get("package", "")).strip()
                    if comp:
                        cmd = f"am start -n {shlex.quote(comp)}"
                    elif url:
                        cmd = f"am start -a android.intent.action.VIEW -d {shlex.quote(url)}"
                    elif pkg:
                        cmd = f"monkey -p {shlex.quote(pkg)} -c android.intent.category.LAUNCHER 1"
                    else:
                        self._send_json(400, {"error": "Provide component, url, or package"})
                        return
                    rc, out, err = run_device_shell(cmd, timeout=10)
                    self._send_json(200 if rc == 0 else 500, {"ok": rc == 0, "out": out.strip(), "error": err.strip()})
                    return
                if self.path == "/install-apk":
                    fname = re.sub(r"[^A-Za-z0-9._-]", "_", str(body.get("filename", "bad-gym-remote.apk")))
                    if not fname.endswith(".apk"):
                        fname += ".apk"
                    raw = base64.b64decode(str(body["data_base64"]))
                    APK_STAGING_DIR.mkdir(parents=True, exist_ok=True)
                    staged = APK_STAGING_DIR / fname
                    staged.write_bytes(raw)
                    # Copy to /data/local/tmp and try pm install -r -d up to 3x per Xiaomi retry policy.
                    # Never uninstall first; uninstall ONLY when PackageManager explicitly returns signing mismatch.
                    pkg_hint = str(body.get("package", "")).strip()
                    cmd = (
                        f"cp {shlex.quote(str(staged))} /data/local/tmp/{shlex.quote(fname)} && "
                        f"for t in 1 2 3; do O=$(pm install -r -d /data/local/tmp/{shlex.quote(fname)} 2>&1); "
                        f"echo \"try=$t $O\"; echo \"$O\" | grep -q Success && break; sleep 2; done; "
                        f"if echo \"$O\" | grep -q INSTALL_FAILED_UPDATE_INCOMPATIBLE && [ -n {shlex.quote(pkg_hint)} ]; then "
                        f"pm uninstall {shlex.quote(pkg_hint)} >/dev/null 2>&1 || true; "
                        f"O=$(pm install -r -d /data/local/tmp/{shlex.quote(fname)} 2>&1); echo \"reinstall $O\"; fi; "
                        f"rm -f /data/local/tmp/{shlex.quote(fname)}"
                    )
                    rc, out, err = run_device_shell(cmd, timeout=60)
                    self._send_json(200 if "Success" in out else 500, {"ok": "Success" in out, "staged": str(staged), "output": out.strip(), "error": err.strip()})
                    return
                self._send_json(404, {"error": "Not found"})
            except Exception as exc:
                self._send_json(500, {"error": str(exc)})

    return Handler


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--host", default="")
    parser.add_argument("--port", type=int, default=9090)
    parser.add_argument("--print-config", action="store_true")
    args = parser.parse_args()

    tok = ensure_token()
    host = args.host.strip() or detect_tailscale_ip()
    if args.print_config:
        print(json.dumps({"url": f"http://{host}:{args.port}", "token": tok}))
        return 0

    server = ThreadingHTTPServer((host, args.port), make_handler(tok))
    print(f"[phone-remote] Listening on http://{host}:{args.port} (Tailscale-only, Bearer protected)", flush=True)
    server.serve_forever()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
