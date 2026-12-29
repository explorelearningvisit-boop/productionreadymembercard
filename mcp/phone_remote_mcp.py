#!/usr/bin/env python3
"""
MCP stdio server (Cloud Codespace side) for controlling the owner's Android phone
over encrypted Tailscale VPN (~/.config/badgym-workstation/phone_remote.json).
Lets Antigravity, Codex, OpenCode, and Claude inspect live phone screenshots,
UI hierarchy, tap/swipe/type, launch apps, and push/install APKs directly.
"""
from __future__ import annotations

import base64
import json
import sys
import urllib.error
import urllib.request
from pathlib import Path

CFG_PATH = Path.home() / ".config" / "badgym-workstation" / "phone_remote.json"
WORKSTATION_DIR = Path(__file__).resolve().parent.parent / ".workstation"
LATEST_SC = WORKSTATION_DIR / "phone_latest.png"


def _load_cfg() -> tuple[str, str]:
    if not CFG_PATH.exists():
        raise RuntimeError(
            f"Missing {CFG_PATH}. Run 'bash scripts/sync-phone-sessions.sh' on the phone or start tool/phone_remote_daemon.py."
        )
    data = json.loads(CFG_PATH.read_text(encoding="utf-8"))
    url = str(data.get("url", "")).strip().rstrip("/")
    tok = str(data.get("token", "")).strip()
    if not url or not tok:
        raise RuntimeError("Invalid phone_remote.json: missing url or token")
    return url, tok


def _req(method: str, path: str, body_obj: dict | None = None, timeout: int = 20) -> tuple[int, bytes, str]:
    base, tok = _load_cfg()
    data = json.dumps(body_obj).encode("utf-8") if body_obj is not None else None
    headers = {"Authorization": f"Bearer {tok}"}
    if data is not None:
        headers["Content-Type"] = "application/json"
    req = urllib.request.Request(f"{base}{path}", data=data, headers=headers, method=method)
    try:
        with urllib.request.urlopen(req, timeout=timeout) as resp:
            return resp.status, resp.read(), resp.headers.get("Content-Type", "")
    except urllib.error.HTTPError as e:
        return e.code, e.read(), "application/json"


def _tool_list() -> list[dict]:
    return [
        {
            "name": "phone_status",
            "description": "Check live Tailscale connection and Shizuku/ADB shell health on the phone.",
            "inputSchema": {"type": "object", "properties": {}},
        },
        {
            "name": "phone_screenshot",
            "description": "Capture a live screenshot from the owner's phone over Tailscale and save it in .workstation/phone_latest.png.",
            "inputSchema": {"type": "object", "properties": {}},
        },
        {
            "name": "phone_ui_tree",
            "description": "Dump clickable/text UI nodes and pixel bounds from the phone screen.",
            "inputSchema": {"type": "object", "properties": {}},
        },
        {
            "name": "phone_tap",
            "description": "Tap coordinates (x, y) on the phone screen.",
            "inputSchema": {
                "type": "object",
                "properties": {"x": {"type": "integer"}, "y": {"type": "integer"}},
                "required": ["x", "y"],
            },
        },
        {
            "name": "phone_swipe",
            "description": "Swipe on the phone screen from (x1, y1) to (x2, y2).",
            "inputSchema": {
                "type": "object",
                "properties": {
                    "x1": {"type": "integer"},
                    "y1": {"type": "integer"},
                    "x2": {"type": "integer"},
                    "y2": {"type": "integer"},
                    "ms": {"type": "integer", "default": 300},
                },
                "required": ["x1", "y1", "x2", "y2"],
            },
        },
        {
            "name": "phone_type",
            "description": "Type text into the currently focused field on the phone.",
            "inputSchema": {
                "type": "object",
                "properties": {"text": {"type": "string"}},
                "required": ["text"],
            },
        },
        {
            "name": "phone_key",
            "description": "Send an Android keyevent (e.g. 4=BACK, 3=HOME, 66=ENTER).",
            "inputSchema": {
                "type": "object",
                "properties": {"keycode": {"type": "string"}},
                "required": ["keycode"],
            },
        },
        {
            "name": "phone_launch_app",
            "description": "Launch an Android app package, component, or URL on the phone.",
            "inputSchema": {
                "type": "object",
                "properties": {
                    "package": {"type": "string"},
                    "component": {"type": "string"},
                    "url": {"type": "string"},
                },
            },
        },
        {
            "name": "phone_install_apk",
            "description": "Push a built .apk file from Codespace directly to the phone and install it via Shizuku with Xiaomi retry.",
            "inputSchema": {
                "type": "object",
                "properties": {"apk_path": {"type": "string"}},
                "required": ["apk_path"],
            },
        },
    ]


def _call_tool(name: str, args: dict) -> list[dict]:
    if name == "phone_status":
        code, raw, _ = _req("GET", "/health", timeout=6)
        return [{"type": "text", "text": raw.decode("utf-8", "replace")}]
    if name == "phone_screenshot":
        code, raw, ctype = _req("GET", "/screenshot", timeout=15)
        if code != 200 or not raw:
            raise RuntimeError(f"HTTP {code}: {raw[:200]!r}")
        WORKSTATION_DIR.mkdir(parents=True, exist_ok=True)
        LATEST_SC.write_bytes(raw)
        b64 = base64.b64encode(raw).decode("ascii")
        return [
            {"type": "text", "text": f"Saved live phone screenshot ({len(raw)} bytes) to {LATEST_SC}"},
            {"type": "image", "data": b64, "mimeType": "image/png"},
        ]
    if name == "phone_ui_tree":
        _, raw, _ = _req("GET", "/ui", timeout=15)
        return [{"type": "text", "text": raw.decode("utf-8", "replace")}]
    if name == "phone_tap":
        _, raw, _ = _req("POST", "/tap", {"x": int(args["x"]), "y": int(args["y"])}, timeout=10)
        return [{"type": "text", "text": raw.decode("utf-8", "replace")}]
    if name == "phone_swipe":
        _, raw, _ = _req("POST", "/swipe", args, timeout=10)
        return [{"type": "text", "text": raw.decode("utf-8", "replace")}]
    if name == "phone_type":
        _, raw, _ = _req("POST", "/type", {"text": str(args["text"])}, timeout=12)
        return [{"type": "text", "text": raw.decode("utf-8", "replace")}]
    if name == "phone_key":
        _, raw, _ = _req("POST", "/key", {"keycode": str(args["keycode"])}, timeout=10)
        return [{"type": "text", "text": raw.decode("utf-8", "replace")}]
    if name == "phone_launch_app":
        _, raw, _ = _req("POST", "/launch", args, timeout=12)
        return [{"type": "text", "text": raw.decode("utf-8", "replace")}]
    if name == "phone_install_apk":
        p = Path(str(args["apk_path"])).expanduser()
        if not p.exists():
            raise FileNotFoundError(f"APK not found: {p}")
        b64 = base64.b64encode(p.read_bytes()).decode("ascii")
        _, raw, _ = _req("POST", "/install-apk", {"filename": p.name, "data_base64": b64}, timeout=75)
        return [{"type": "text", "text": raw.decode("utf-8", "replace")}]
    raise KeyError(name)


def handle(msg: dict) -> dict | None:
    req_id = msg.get("id")
    method = msg.get("method")
    params = msg.get("params") or {}
    if method == "initialize":
        return {
            "jsonrpc": "2.0",
            "id": req_id,
            "result": {
                "protocolVersion": "2024-11-05",
                "serverInfo": {"name": "phone-remote", "version": "1.0.0"},
                "capabilities": {"tools": {}},
            },
        }
    if method == "notifications/initialized":
        return None
    if method == "tools/list":
        return {"jsonrpc": "2.0", "id": req_id, "result": {"tools": _tool_list()}}
    if method == "tools/call":
        name = str(params.get("name", ""))
        args = params.get("arguments") or {}
        try:
            content = _call_tool(name, args)
            return {"jsonrpc": "2.0", "id": req_id, "result": {"content": content}}
        except Exception as exc:
            return {"jsonrpc": "2.0", "id": req_id, "result": {"isError": True, "content": [{"type": "text", "text": str(exc)}]}}
    if req_id is None:
        return None
    return {"jsonrpc": "2.0", "id": req_id, "error": {"code": -32601, "message": f"Method not found: {method}"}}


def main() -> int:
    if "--self-test" in sys.argv:
        print(json.dumps({"ok": True, "tools": [t["name"] for t in _tool_list()]}))
        return 0
    for raw in sys.stdin:
        raw = raw.strip()
        if not raw:
            continue
        try:
            msg = json.loads(raw)
        except Exception:
            continue
        resp = handle(msg)
        if resp is not None:
            sys.stdout.write(json.dumps(resp) + "\n")
            sys.stdout.flush()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
