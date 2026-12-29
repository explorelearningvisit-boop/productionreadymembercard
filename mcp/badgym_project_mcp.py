#!/usr/bin/env python3
"""Custom least-privilege MCP stdio server for BAD GYM Cloud Workstation."""
from __future__ import annotations

import json
import os
import shutil
import sqlite3
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DB_PATH = ROOT / ".workstation" / "workstation.db"
BUILDS_DIR = ROOT / ".workstation" / "builds"


def _tool_list() -> list[dict]:
    return [
        {
            "name": "workstation_status",
            "description": "Read current Codespace/host CPU, RAM, disk, Git branch, and installed CLI readiness.",
            "inputSchema": {"type": "object", "properties": {}, "required": []},
        },
        {
            "name": "task_queue_status",
            "description": "Inspect queued, running, completed, and failed background tasks in .workstation/workstation.db.",
            "inputSchema": {
                "type": "object",
                "properties": {"limit": {"type": "integer", "default": 15}},
            },
        },
        {
            "name": "list_apk_builds",
            "description": "List recent verified APK/AAB build summaries and SHA-256 checksums from .workstation/builds/.",
            "inputSchema": {
                "type": "object",
                "properties": {"limit": {"type": "integer", "default": 10}},
            },
        },
        {
            "name": "studio_webview_open_url",
            "description": "Open a URL inside BAD GYM Cloud Studio's in-app WebView on the phone (tab: 'browser' or 'antigem').",
            "inputSchema": {
                "type": "object",
                "properties": {
                    "url": {"type": "string"},
                    "tab": {"type": "string", "default": "browser"},
                },
                "required": ["url"],
            },
        },
        {
            "name": "studio_webview_eval_js",
            "description": "Execute JavaScript inside BAD GYM Cloud Studio's active WebView and return the DOM/JS result.",
            "inputSchema": {
                "type": "object",
                "properties": {"script": {"type": "string"}},
                "required": ["script"],
            },
        },
        {
            "name": "studio_webview_dom_snapshot",
            "description": "Capture current URL, title, interactive buttons/inputs, and visible text from BAD GYM Cloud Studio's WebView.",
            "inputSchema": {"type": "object", "properties": {}, "required": []},
        },
        {
            "name": "studio_webview_click",
            "description": "Move visual cursor to a CSS selector in BAD GYM Cloud Studio's WebView and click it.",
            "inputSchema": {
                "type": "object",
                "properties": {"selector": {"type": "string"}},
                "required": ["selector"],
            },
        },
        {
            "name": "studio_webview_extract_styles",
            "description": "Extract CSS animations, keyframes, transitions, fonts, colors, spacing & DOM text of the current website inside Cloud Studio Browser for UI/UX study & cloning.",
            "inputSchema": {"type": "object", "properties": {}, "required": []},
        },
    ]


def _workstation_status() -> dict:
    du = shutil.disk_usage(str(ROOT))
    branch = subprocess.run(
        ["git", "rev-parse", "--abbrev-ref", "HEAD"],
        cwd=ROOT,
        text=True,
        capture_output=True,
    ).stdout.strip()
    dirty = bool(
        subprocess.run(
            ["git", "status", "--porcelain"],
            cwd=ROOT,
            text=True,
            capture_output=True,
        ).stdout.strip()
    )
    tools = {
        name: shutil.which(name) or "missing"
        for name in (
            "node",
            "pnpm",
            "java",
            "kotlinc",
            "python3",
            "flutter",
            "dart",
            "gradle",
            "adb",
            "gh",
            "antigem",
            "agy",
            "codex",
            "opencode",
            "claude",
            "tailscale",
        )
    }
    return {
        "workspace": str(ROOT),
        "branch": branch,
        "dirty": dirty,
        "disk_free_gb": round(du.free / (1024**3), 2),
        "disk_total_gb": round(du.total / (1024**3), 2),
        "tools": tools,
    }


def _task_queue_status(limit: int = 15) -> dict:
    if not DB_PATH.exists():
        return {"tasks": [], "note": "workstation.db not initialized yet"}
    conn = sqlite3.connect(str(DB_PATH))
    conn.row_factory = sqlite3.Row
    try:
        rows = conn.execute(
            "SELECT id, agent, kind, status, created_at, started_at, finished_at, exit_code FROM tasks ORDER BY created_at DESC LIMIT ?",
            (max(1, min(limit, 50)),),
        ).fetchall()
        return {"tasks": [dict(r) for r in rows]}
    finally:
        conn.close()


def _list_apk_builds(limit: int = 10) -> dict:
    if not BUILDS_DIR.exists():
        return {"builds": []}
    files = sorted(BUILDS_DIR.glob("*.json"), key=lambda p: p.stat().st_mtime, reverse=True)
    out = []
    for f in files[: max(1, min(limit, 30))]:
        try:
            out.append(json.loads(f.read_text()))
        except Exception:
            out.append({"file": f.name, "error": "unreadable"})
    return {"builds": out}


def _webview_cmd(payload: dict) -> dict:
    import urllib.request
    tok_file = Path.home() / ".config" / "badgym-workstation" / "token"
    tok = os.environ.get("WORKSTATION_TOKEN", "").strip()
    if not tok and tok_file.exists():
        tok = tok_file.read_text(encoding="utf-8").strip()
    req = urllib.request.Request(
        "http://127.0.0.1:8787/api/webview/cmd",
        data=json.dumps(payload).encode("utf-8"),
        headers={"Authorization": f"Bearer {tok}", "Content-Type": "application/json"},
        method="POST",
    )
    try:
        with urllib.request.urlopen(req, timeout=16) as resp:
            return json.loads(resp.read().decode("utf-8"))
    except Exception as exc:
        return {"ok": False, "error": str(exc)}


def handle(msg: dict) -> dict | None:
    req_id = msg.get("id")
    method = msg.get("method", "")
    params = msg.get("params") or {}

    if method == "initialize":
        return {
            "jsonrpc": "2.0",
            "id": req_id,
            "result": {
                "protocolVersion": "2024-11-05",
                "capabilities": {"tools": {}},
                "serverInfo": {"name": "badgym-workstation", "version": "1.0.0"},
            },
        }
    if method == "notifications/initialized":
        return None
    if method == "tools/list":
        return {"jsonrpc": "2.0", "id": req_id, "result": {"tools": _tool_list()}}
    if method == "tools/call":
        name = params.get("name")
        args = params.get("arguments") or {}
        if name == "workstation_status":
            data = _workstation_status()
        elif name == "task_queue_status":
            data = _task_queue_status(int(args.get("limit", 15)))
        elif name == "list_apk_builds":
            data = _list_apk_builds(int(args.get("limit", 10)))
        elif name == "studio_webview_open_url":
            data = _webview_cmd({"action": "open_url", "url": str(args.get("url", "")), "tab": str(args.get("tab", "browser"))})
        elif name == "studio_webview_eval_js":
            data = _webview_cmd({"action": "eval_js", "script": str(args.get("script", ""))})
        elif name == "studio_webview_dom_snapshot":
            data = _webview_cmd({"action": "dom_snapshot"})
        elif name == "studio_webview_click":
            data = _webview_cmd({"action": "click_selector", "selector": str(args.get("selector", ""))})
        elif name == "studio_webview_extract_styles":
            data = _webview_cmd({"action": "extract_styles"})
        else:
            return {
                "jsonrpc": "2.0",
                "id": req_id,
                "error": {"code": -32601, "message": f"Unknown tool: {name}"},
            }
        return {
            "jsonrpc": "2.0",
            "id": req_id,
            "result": {"content": [{"type": "text", "text": json.dumps(data, indent=2)}]},
        }
    if req_id is None:
        return None
    return {
        "jsonrpc": "2.0",
        "id": req_id,
        "error": {"code": -32601, "message": f"Method not found: {method}"},
    }


def main() -> int:
    if "--self-test" in sys.argv:
        print(json.dumps({"ok": True, "status": _workstation_status()}, indent=2))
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
