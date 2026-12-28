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
