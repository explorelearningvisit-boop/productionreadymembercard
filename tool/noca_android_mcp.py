#!/usr/bin/env python3
"""Pure STDIO MCP Server for NOCA + Antigravity + OpenCode Android Device Control.

Bridges standard Model Context Protocol (JSON-RPC 2.0 over stdio) to BAD GYM's
NOCA Mobile Controller (:8000/:8002) with shared device lock, state_id safety,
UI tree inspection, full touch gestures (tap/swipe/drag/long_press/type/back),
and live Flutter Hot-Reload triggering.

Register with NVIDIA NOCA CLI:
  noca mcp add android -- python3 tool/noca_android_mcp.py
"""
from __future__ import annotations

import json
import os
import sys
from pathlib import Path
from typing import Any

TOOL_DIR = Path(__file__).resolve().parent
if str(TOOL_DIR) not in sys.path:
    sys.path.insert(0, str(TOOL_DIR))

import noca_mobile_controllers as nmc  # noqa: E402

MCP_TOOLS: list[dict[str, Any]] = [
    {
        "name": "android_device_status",
        "description": "Check Wireless ADB connection, Shizuku status, Android version, screen size, foreground app, and shared device lock.",
        "inputSchema": {"type": "object", "properties": {}},
    },
    {
        "name": "android_acquire_lock",
        "description": "Acquire exclusive shared gesture lock before multi-step UI automation so NOCA and Antigravity never conflict.",
        "inputSchema": {
            "type": "object",
            "properties": {
                "owner": {"type": "string"},
                "ttlMs": {"type": "integer"},
            },
            "required": ["owner"],
        },
    },
    {
        "name": "android_release_lock",
        "description": "Release shared device gesture lock.",
        "inputSchema": {
            "type": "object",
            "properties": {"owner": {"type": "string"}},
            "required": ["owner"],
        },
    },
    {
        "name": "android_observe",
        "description": "Capture current screen (PNG base64), monotonic stateId, foreground app, and Android UI hierarchy nodes.",
        "inputSchema": {
            "type": "object",
            "properties": {
                "includeScreenshot": {"type": "boolean"},
                "includeUiTree": {"type": "boolean"},
            },
        },
    },
    {
        "name": "android_tap",
        "description": "Tap on Android screen (accepts pixel or normalized 0..1 coordinates; optional stateId & commandId).",
        "inputSchema": {
            "type": "object",
            "properties": {
                "x": {"type": "number"},
                "y": {"type": "number"},
                "owner": {"type": "string"},
                "stateId": {"type": "string"},
                "commandId": {"type": "string"},
                "verifyAfter": {"type": "boolean"},
            },
            "required": ["x", "y"],
        },
    },
    {
        "name": "android_swipe",
        "description": "Swipe or scroll between two screen points.",
        "inputSchema": {
            "type": "object",
            "properties": {
                "x1": {"type": "number"},
                "y1": {"type": "number"},
                "x2": {"type": "number"},
                "y2": {"type": "number"},
                "ms": {"type": "integer"},
                "owner": {"type": "string"},
                "stateId": {"type": "string"},
            },
            "required": ["x1", "y1", "x2", "y2"],
        },
    },
    {
        "name": "android_drag",
        "description": "Drag an element/card from start point to destination.",
        "inputSchema": {
            "type": "object",
            "properties": {
                "x1": {"type": "number"},
                "y1": {"type": "number"},
                "x2": {"type": "number"},
                "y2": {"type": "number"},
                "duration_ms": {"type": "integer"},
                "owner": {"type": "string"},
                "stateId": {"type": "string"},
            },
            "required": ["x1", "y1", "x2", "y2"],
        },
    },
    {
        "name": "android_long_press",
        "description": "Long-press at screen coordinates.",
        "inputSchema": {
            "type": "object",
            "properties": {
                "x": {"type": "number"},
                "y": {"type": "number"},
                "duration_ms": {"type": "integer"},
                "owner": {"type": "string"},
            },
            "required": ["x", "y"],
        },
    },
    {
        "name": "android_type",
        "description": "Type text into the focused Android input (blocked on password fields by policy).",
        "inputSchema": {
            "type": "object",
            "properties": {"text": {"type": "string"}, "owner": {"type": "string"}},
            "required": ["text"],
        },
    },
    {
        "name": "android_back",
        "description": "Send Android hardware Back key.",
        "inputSchema": {"type": "object", "properties": {"owner": {"type": "string"}}},
    },
    {
        "name": "android_launch",
        "description": "Launch an installed Android app or activity component.",
        "inputSchema": {
            "type": "object",
            "properties": {"package": {"type": "string"}, "owner": {"type": "string"}},
            "required": ["package"],
        },
    },
    {
        "name": "studio_cursor_focus",
        "description": "Move & pin the live Studio AI cursor onto (x, y) or elementId, highlight ONLY that target, optionally open Properties/Rail, and return all live layers, fonts, colors, and controls.",
        "inputSchema": {
            "type": "object",
            "properties": {
                "id": {"type": "string"},
                "x": {"type": "number"},
                "y": {"type": "number"},
                "openPanel": {"type": "boolean"},
                "thought": {"type": "string"},
            },
        },
    },
    {
        "name": "flutter_hot_reload",
        "description": "Trigger live Flutter Hot Reload (or Hot Restart) via :8002/hot-reload FIFO.",
        "inputSchema": {
            "type": "object",
            "properties": {"fullRestart": {"type": "boolean"}},
        },
    },
]


def call_tool(name: str, args: dict[str, Any] | None = None, agent_url: str | None = None) -> dict[str, Any]:
    a = args or {}
    base = agent_url or os.environ.get("BADGYM_AGENT_URL", nmc.DEFAULT_AGENT_URL)
    if name == "android_device_status":
        return nmc.computer_device_status()
    if name == "android_acquire_lock":
        return nmc.manage_device_lock("acquire", owner=str(a.get("owner") or "noca"), ttl_ms=int(a.get("ttlMs") or 15000))
    if name == "android_release_lock":
        return nmc.manage_device_lock("release", owner=str(a.get("owner") or "noca"))
    if name == "android_observe":
        return nmc.computer_observe(
            agent_url=base,
            include_screenshot=bool(a.get("includeScreenshot", True)),
            include_ui_tree=bool(a.get("includeUiTree", True)),
        )
    if name == "flutter_hot_reload":
        return nmc.terminal_trigger_hot_reload(bool(a.get("fullRestart", False)))
    if name == "studio_cursor_focus":
        try:
            return nmc._http_json("POST", f"{base.rstrip('/')}/agent/cursor-focus", a, timeout=4.0)
        except Exception as exc:
            return {"ok": False, "error": str(exc)}

    action_map = {
        "android_tap": "adb_tap",
        "android_swipe": "adb_swipe",
        "android_drag": "adb_drag",
        "android_long_press": "adb_long_press",
        "android_type": "adb_text",
        "android_back": "adb_back",
        "android_launch": "adb_launch",
    }
    if name in action_map:
        return nmc.computer_act({"action": action_map[name], **a}, agent_url=base)
    return {"ok": False, "error": f"Unknown MCP tool: {name}"}


def handle_rpc(msg: dict[str, Any]) -> dict[str, Any] | None:
    req_id = msg.get("id")
    method = str(msg.get("method") or "")
    params = msg.get("params") if isinstance(msg.get("params"), dict) else {}

    if method == "notifications/initialized":
        return None
    if method == "initialize":
        result = {
            "protocolVersion": "2024-11-05",
            "serverInfo": {"name": "badgym-noca-android-mcp", "version": "2.0.0"},
            "capabilities": {"tools": {}},
        }
    elif method == "tools/list":
        result = {"tools": MCP_TOOLS}
    elif method == "tools/call":
        t_name = str(params.get("name") or "")
        t_args = params.get("arguments") if isinstance(params.get("arguments"), dict) else {}
        out = call_tool(t_name, t_args)
        result = {
            "content": [{"type": "text", "text": json.dumps(out, ensure_ascii=False)}],
            "isError": not bool(out.get("ok", True)),
        }
    else:
        return {"jsonrpc": "2.0", "id": req_id, "error": {"code": -32601, "message": f"Method not found: {method}"}}

    if req_id is None:
        return None
    return {"jsonrpc": "2.0", "id": req_id, "result": result}


def main() -> int:
    for line in sys.stdin:
        raw = line.strip()
        if not raw:
            continue
        try:
            msg = json.loads(raw)
        except Exception as exc:
            sys.stdout.write(json.dumps({"jsonrpc": "2.0", "id": None, "error": {"code": -32700, "message": str(exc)}}) + "\n")
            sys.stdout.flush()
            continue
        resp = handle_rpc(msg)
        if resp is not None:
            sys.stdout.write(json.dumps(resp, ensure_ascii=False) + "\n")
            sys.stdout.flush()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
