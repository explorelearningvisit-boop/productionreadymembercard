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
import xml.etree.ElementTree as ET
from datetime import datetime, timezone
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
_STATE_LOCK = threading.Lock()
_DEVICE_SIZE_CACHE: dict[str, tuple[int, int]] = {}
_OBS_COUNTER = 0
_LATEST_STATE: dict[str, Any] = {
    "stateId": "obs_000000",
    "capturedAt": "",
    "width": 1080,
    "height": 2400,
    "foregroundApp": "",
    "focusedPassword": False,
}
_SHARED_DEVICE_LOCK: dict[str, Any] = {
    "locked": False,
    "owner": "",
    "sessionId": "",
    "expiresAtEpoch": 0.0,
}
_COMMAND_CACHE: dict[str, dict[str, Any]] = {}
_AUDIT_LOG: list[dict[str, Any]] = []

_BLOCKED_PATTERNS = (
    "factory_reset",
    "wipe",
    "rm -rf",
    "adb_enabled 0",
    "pm uninstall --user 0 com.android",
    "send_payment",
)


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


def _utc_iso() -> str:
    return datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")


def _device_dimensions(dev: str | None) -> tuple[int, int]:
    if not dev:
        return (1080, 2400)
    if dev in _DEVICE_SIZE_CACHE:
        return _DEVICE_SIZE_CACHE[dev]
    try:
        proc = subprocess.run(["adb", "-s", dev, "shell", "wm", "size"], capture_output=True, text=True, timeout=3)
        m = re.search(r"(\d+)x(\d+)", proc.stdout or "")
        if m:
            dims = (int(m.group(1)), int(m.group(2)))
            _DEVICE_SIZE_CACHE[dev] = dims
            return dims
    except Exception:
        pass
    return (1080, 2400)


def _foreground_app(dev: str | None) -> str:
    if not dev:
        return ""
    try:
        proc = subprocess.run(
            ["adb", "-s", dev, "shell", "dumpsys window | grep -E 'mCurrentFocus|mFocusedApp' | head -n 1"],
            capture_output=True,
            text=True,
            timeout=3,
        )
        m = re.search(r"([a-zA-Z0-9_.]+/[a-zA-Z0-9_.$]+)", proc.stdout or "")
        return m.group(1) if m else ""
    except Exception:
        return ""


def _uiautomator_tree(dev: str | None, width: int, height: int, max_nodes: int = 45) -> tuple[list[dict[str, Any]], bool]:
    if not dev:
        return ([], False)
    try:
        subprocess.run(
            ["adb", "-s", dev, "shell", "uiautomator dump /data/local/tmp/noca_ui.xml >/dev/null 2>&1 || true"],
            capture_output=True,
            text=True,
            timeout=5,
        )
        cat = subprocess.run(
            ["adb", "-s", dev, "shell", "cat /data/local/tmp/noca_ui.xml 2>/dev/null || true"],
            capture_output=True,
            text=True,
            timeout=4,
        )
        xml_txt = (cat.stdout or "").strip()
        if not xml_txt.startswith("<"):
            return ([], False)
        root = ET.fromstring(xml_txt)
    except Exception:
        return ([], False)

    nodes: list[dict[str, Any]] = []
    focused_password = False
    for el in root.iter("node"):
        if el.attrib.get("password") == "true" and el.attrib.get("focused") == "true":
            focused_password = True
        text = (el.attrib.get("text") or "").strip()
        desc = (el.attrib.get("content-desc") or "").strip()
        rid = (el.attrib.get("resource-id") or "").strip()
        clickable = el.attrib.get("clickable") == "true"
        editable = el.attrib.get("class", "").endswith("EditText")
        if not (text or desc or clickable or editable):
            continue
        m = re.match(r"\[(\d+),(\d+)\]\[(\d+),(\d+)\]", el.attrib.get("bounds") or "")
        if not m:
            continue
        x1, y1, x2, y2 = (int(m.group(i)) for i in range(1, 5))
        cx, cy = (x1 + x2) // 2, (y1 + y2) // 2
        nodes.append({
            "resourceId": rid.split("/")[-1] if "/" in rid else rid,
            "text": "" if el.attrib.get("password") == "true" else text[:80],
            "contentDesc": desc[:80],
            "class": el.attrib.get("class", "").split(".")[-1],
            "clickable": clickable,
            "editable": editable,
            "bounds": [x1, y1, x2, y2],
            "centerX": cx,
            "centerY": cy,
            "normX": round(cx / max(1, width), 4),
            "normY": round(cy / max(1, height), 4),
        })
        if len(nodes) >= max_nodes:
            break
    return (nodes, focused_password)


def _shared_lock_status() -> dict[str, Any]:
    with _STATE_LOCK:
        now = time.time()
        if _SHARED_DEVICE_LOCK["locked"] and _SHARED_DEVICE_LOCK["expiresAtEpoch"] <= now:
            _SHARED_DEVICE_LOCK.update({"locked": False, "owner": "", "sessionId": "", "expiresAtEpoch": 0.0})
        rem_ms = max(0, int((_SHARED_DEVICE_LOCK["expiresAtEpoch"] - now) * 1000)) if _SHARED_DEVICE_LOCK["locked"] else 0
        return {
            "locked": bool(_SHARED_DEVICE_LOCK["locked"]),
            "owner": _SHARED_DEVICE_LOCK["owner"],
            "sessionId": _SHARED_DEVICE_LOCK["sessionId"],
            "remainingMs": rem_ms,
        }


def manage_device_lock(action: str, owner: str = "noca", ttl_ms: int = 15000, session_id: str = "") -> dict[str, Any]:
    act = (action or "status").strip().lower()
    owner_clean = (owner or "unknown").strip()[:48]
    with _STATE_LOCK:
        now = time.time()
        if _SHARED_DEVICE_LOCK["locked"] and _SHARED_DEVICE_LOCK["expiresAtEpoch"] <= now:
            _SHARED_DEVICE_LOCK.update({"locked": False, "owner": "", "sessionId": "", "expiresAtEpoch": 0.0})
        cur_owner = _SHARED_DEVICE_LOCK["owner"]
        if act == "acquire":
            if _SHARED_DEVICE_LOCK["locked"] and cur_owner and cur_owner != owner_clean:
                return {"ok": False, "status": 423, "error": f"Device lock held by '{cur_owner}'", **_shared_lock_locked_view(now)}
            _SHARED_DEVICE_LOCK.update({
                "locked": True,
                "owner": owner_clean,
                "sessionId": (session_id or "")[:64],
                "expiresAtEpoch": now + max(1.0, min(120.0, float(ttl_ms) / 1000.0)),
            })
            return {"ok": True, "action": "acquired", **_shared_lock_locked_view(now)}
        if act == "release":
            if _SHARED_DEVICE_LOCK["locked"] and cur_owner and owner_clean not in (cur_owner, "force"):
                return {"ok": False, "status": 423, "error": f"Cannot release lock owned by '{cur_owner}'", **_shared_lock_locked_view(now)}
            _SHARED_DEVICE_LOCK.update({"locked": False, "owner": "", "sessionId": "", "expiresAtEpoch": 0.0})
            return {"ok": True, "action": "released", **_shared_lock_locked_view(now)}
        return {"ok": True, "action": "status", **_shared_lock_locked_view(now)}


def _shared_lock_locked_view(now: float) -> dict[str, Any]:
    locked = bool(_SHARED_DEVICE_LOCK["locked"] and _SHARED_DEVICE_LOCK["expiresAtEpoch"] > now)
    return {
        "locked": locked,
        "owner": _SHARED_DEVICE_LOCK["owner"] if locked else "",
        "sessionId": _SHARED_DEVICE_LOCK["sessionId"] if locked else "",
        "remainingMs": max(0, int((_SHARED_DEVICE_LOCK["expiresAtEpoch"] - now) * 1000)) if locked else 0,
    }


def _resolve_coord(raw_val: Any, dim: int, normalized: bool | None = None) -> int:
    val = float(raw_val or 0)
    use_norm = normalized if normalized is not None else (0.0 < val <= 1.0)
    if use_norm:
        clamped = max(0.0, min(1.0, val))
        return int(round(clamped * dim))
    return max(0, min(dim, int(round(val))))


def computer_device_status() -> dict[str, Any]:
    dev = _active_adb_device()
    w, h = _device_dimensions(dev)
    android_ver, sdk, model = ("", "", "")
    shizuku_ok = False
    if dev:
        try:
            proc = subprocess.run(
                ["adb", "-s", dev, "shell", "getprop ro.build.version.release; getprop ro.build.version.sdk; getprop ro.product.model"],
                capture_output=True,
                text=True,
                timeout=3,
            )
            parts = [ln.strip() for ln in (proc.stdout or "").splitlines() if ln.strip()]
            if len(parts) >= 3:
                android_ver, sdk, model = parts[0], parts[1], parts[2]
        except Exception:
            pass
    try:
        r_proc = subprocess.run(["rish", "-c", "id"], capture_output=True, text=True, timeout=2)
        shizuku_ok = r_proc.returncode == 0
    except Exception:
        shizuku_ok = False
    return {
        "ok": True,
        "adbConnected": bool(dev),
        "adbDevice": dev,
        "androidVersion": android_ver,
        "sdk": sdk,
        "model": model,
        "screenWidth": w,
        "screenHeight": h,
        "foregroundApp": _foreground_app(dev),
        "shizukuRunning": shizuku_ok,
        "hotReloadReady": HOT_RELOAD_FIFO.exists(),
        "deviceLock": _shared_lock_status(),
    }


def computer_observe(
    agent_url: str = DEFAULT_AGENT_URL,
    include_screenshot: bool = True,
    include_ui_tree: bool = False,
) -> dict[str, Any]:
    global _OBS_COUNTER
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
    dev = _active_adb_device()
    w, h = _device_dimensions(dev)
    fg_app = _foreground_app(dev)
    ui_nodes: list[dict[str, Any]] = []
    focused_pwd = False
    if include_ui_tree:
        ui_nodes, focused_pwd = _uiautomator_tree(dev, w, h)
    shot = computer_capture_screenshot(base) if include_screenshot else {"ok": False, "skipped": True}
    with _STATE_LOCK:
        _OBS_COUNTER += 1
        state_id = f"obs_{_OBS_COUNTER:06d}"
        _LATEST_STATE.update({
            "stateId": state_id,
            "capturedAt": _utc_iso(),
            "width": w,
            "height": h,
            "foregroundApp": fg_app,
            "focusedPassword": focused_pwd,
        })
    return {
        "ok": True,
        "controller": "noca-mobile-computer/2.0",
        "stateId": state_id,
        "observationId": state_id,
        "capturedAt": _LATEST_STATE["capturedAt"],
        "adbDevice": dev,
        "screenWidth": w,
        "screenHeight": h,
        "foregroundApp": fg_app,
        "focusedPassword": focused_pwd,
        "deviceLock": _shared_lock_status(),
        "screenshotSource": shot.get("source"),
        "pngBase64": shot.get("pngBase64") if shot.get("ok") else None,
        "elementCount": spatial.get("elementCount", 0),
        "elements": list((spatial.get("elements") or {}).keys()),
        "uiNodes": ui_nodes,
        "schemaRevision": schema.get("revision"),
        "activeCursors": cursors.get("activeCount", 0),
    }


def _record_audit(entry: dict[str, Any]) -> None:
    with _STATE_LOCK:
        _AUDIT_LOG.append(entry)
        if len(_AUDIT_LOG) > 200:
            del _AUDIT_LOG[: len(_AUDIT_LOG) - 200]


def computer_act(payload: dict[str, Any], agent_url: str = DEFAULT_AGENT_URL) -> dict[str, Any]:
    act = str(payload.get("type") or payload.get("action") or "").strip().lower()
    alias_map = {
        "tap": "adb_tap",
        "swipe": "adb_swipe",
        "drag": "adb_drag",
        "long_press": "adb_long_press",
        "type": "adb_text",
        "type_text": "adb_text",
        "back": "adb_back",
        "home": "adb_home",
        "launch": "adb_launch",
        "scroll": "adb_scroll",
    }
    act = alias_map.get(act, act)
    base = agent_url.rstrip("/")

    cmd_id = str(payload.get("command_id") or payload.get("commandId") or "").strip()
    if cmd_id:
        with _STATE_LOCK:
            cached = _COMMAND_CACHE.get(cmd_id)
        if cached is not None:
            return {**cached, "idempotentReplay": True}

    raw_blob = json.dumps(payload, ensure_ascii=False).lower()
    if any(pat in raw_blob for pat in _BLOCKED_PATTERNS):
        return {"ok": False, "status": 403, "action": act, "error": "Action blocked by Android security policy"}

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

    adb_actions = ("adb_tap", "adb_swipe", "adb_drag", "adb_long_press", "adb_scroll", "adb_text", "adb_key", "adb_back", "adb_home", "adb_launch")
    if act in adb_actions:
        owner = str(payload.get("owner") or payload.get("agent") or "noca").strip()[:48]
        lock = _shared_lock_status()
        if lock["locked"] and lock["owner"] and lock["owner"] != owner:
            return {"ok": False, "status": 423, "type": act, "error": f"Shared device lock held by '{lock['owner']}'"}

        expected_state = str(payload.get("state_id") or payload.get("stateId") or "").strip()
        with _STATE_LOCK:
            latest_state_id = str(_LATEST_STATE.get("stateId") or "")
            pwd_focused = bool(_LATEST_STATE.get("focusedPassword"))
        if expected_state and latest_state_id != "obs_000000" and expected_state != latest_state_id:
            return {"ok": False, "status": 409, "type": act, "error": f"stale_state: expected {expected_state}, latest is {latest_state_id}"}
        if act == "adb_text" and pwd_focused and not payload.get("allowSensitive"):
            return {"ok": False, "status": 403, "type": act, "error": "Password field focused; redacted by security policy"}

        dev = _active_adb_device()
        if not dev:
            return {"ok": False, "status": 503, "type": act, "error": "No ADB device connected"}
        w, h = _device_dimensions(dev)
        norm_flag = payload.get("normalized")
        norm_opt: bool | None = bool(norm_flag) if norm_flag is not None else None
        started_at = _utc_iso()

        with _ADB_LOCK:
            if act == "adb_tap":
                target = payload.get("target") if isinstance(payload.get("target"), dict) else payload
                px = _resolve_coord(target.get("x", 0), w, norm_opt)
                py = _resolve_coord(target.get("y", 0), h, norm_opt)
                cmd = ["adb", "-s", dev, "shell", "input", "tap", str(px), str(py)]
            elif act == "adb_long_press":
                target = payload.get("target") if isinstance(payload.get("target"), dict) else payload
                px = _resolve_coord(target.get("x", 0), w, norm_opt)
                py = _resolve_coord(target.get("y", 0), h, norm_opt)
                dur = max(350, int(payload.get("duration_ms") or payload.get("ms") or 750))
                cmd = ["adb", "-s", dev, "shell", "input", "swipe", str(px), str(py), str(px), str(py), str(dur)]
            elif act in ("adb_swipe", "adb_drag"):
                src = payload.get("target") if isinstance(payload.get("target"), dict) else payload
                dst = payload.get("destination") if isinstance(payload.get("destination"), dict) else payload
                x1 = _resolve_coord(src.get("x1", src.get("x", 0)), w, norm_opt)
                y1 = _resolve_coord(src.get("y1", src.get("y", 0)), h, norm_opt)
                x2 = _resolve_coord(dst.get("x2", dst.get("x", x1)), w, norm_opt)
                y2 = _resolve_coord(dst.get("y2", dst.get("y", y1)), h, norm_opt)
                dur = max(80, int(payload.get("duration_ms") or payload.get("ms") or (550 if act == "adb_drag" else 260)))
                op = "draganddrop" if act == "adb_drag" else "swipe"
                cmd = ["adb", "-s", dev, "shell", "input", op, str(x1), str(y1), str(x2), str(y2), str(dur)]
            elif act == "adb_scroll":
                direction = str(payload.get("direction") or "down").strip().lower()
                cx, cy = w // 2, h // 2
                delta_y, delta_x = int(h * 0.25), int(w * 0.30)
                coords = {
                    "down": (cx, cy + delta_y, cx, cy - delta_y),
                    "up": (cx, cy - delta_y, cx, cy + delta_y),
                    "left": (cx + delta_x, cy, cx - delta_x, cy),
                    "right": (cx - delta_x, cy, cx + delta_x, cy),
                }.get(direction, (cx, cy + delta_y, cx, cy - delta_y))
                cmd = ["adb", "-s", dev, "shell", "input", "swipe", *(str(v) for v in coords), "280"]
            elif act == "adb_back":
                cmd = ["adb", "-s", dev, "shell", "input", "keyevent", "KEYCODE_BACK"]
            elif act == "adb_home":
                cmd = ["adb", "-s", dev, "shell", "input", "keyevent", "KEYCODE_HOME"]
            elif act == "adb_key":
                cmd = ["adb", "-s", dev, "shell", "input", "keyevent", str(payload.get("key", "KEYCODE_BACK"))]
            elif act == "adb_launch":
                pkg = str(payload.get("package") or payload.get("app") or "com.badgym.bad_gym_member_intelligence").strip()
                if not re.match(r"^[a-zA-Z0-9_.]+(/[a-zA-Z0-9_.$]+)?$", pkg):
                    return {"ok": False, "status": 400, "type": act, "error": "Invalid package/component name"}
                if "/" in pkg:
                    cmd = ["adb", "-s", dev, "shell", "am", "start", "-n", pkg]
                else:
                    cmd = ["adb", "-s", dev, "shell", "monkey", "-p", pkg, "-c", "android.intent.category.LAUNCHER", "1"]
            else:
                txt = str(payload.get("text") or "").replace(" ", "%s")[:140]
                cmd = ["adb", "-s", dev, "shell", "input", "text", txt]
            proc = subprocess.run(cmd, capture_output=True, text=True, timeout=6)

        ok = proc.returncode == 0
        verify_after = bool(payload.get("verifyAfter", False))
        successor: dict[str, Any] | None = None
        if ok and verify_after:
            successor = computer_observe(agent_url, include_screenshot=True, include_ui_tree=False)
        res: dict[str, Any] = {
            "ok": ok,
            "status": "completed" if ok else "failed",
            "command_id": cmd_id or f"cmd_{int(time.time() * 1000)}",
            "type": act,
            "device": dev,
            "owner": owner,
            "started_at": started_at,
            "completed_at": _utc_iso(),
            "stateId": latest_state_id,
        }
        if successor:
            res["observation_id"] = successor.get("stateId")
            res["successorPngBase64"] = successor.get("pngBase64")
        if cmd_id:
            with _STATE_LOCK:
                _COMMAND_CACHE[cmd_id] = dict(res)
                if len(_COMMAND_CACHE) > 250:
                    _COMMAND_CACHE.pop(next(iter(_COMMAND_CACHE)))
        _record_audit({k: v for k, v in res.items() if k != "successorPngBase64"})
        return res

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
                if path in ("/observe", "/v1/observe"):
                    qs = urllib.parse.parse_qs(urllib.parse.urlparse(self.path).query)
                    inc_shot = (qs.get("screenshot") or ["1"])[0] != "0"
                    inc_tree = (qs.get("uiTree") or ["1" if path == "/v1/observe" else "0"])[0] != "0"
                    self._send_json(200, computer_observe(agent_url, include_screenshot=inc_shot, include_ui_tree=inc_tree))
                    return
                if path == "/v1/device/status":
                    self._send_json(200, computer_device_status())
                    return
                if path == "/v1/device/lock":
                    self._send_json(200, manage_device_lock("status"))
                    return
                if path == "/v1/audit":
                    with _STATE_LOCK:
                        entries = list(_AUDIT_LOG[-50:])
                    self._send_json(200, {"ok": True, "count": len(entries), "entries": entries})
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

            if role == "computer":
                if path == "/v1/device/lock":
                    res = manage_device_lock(
                        str(data.get("action") or "status"),
                        owner=str(data.get("owner") or "noca"),
                        ttl_ms=int(data.get("ttlMs") or 15000),
                        session_id=str(data.get("sessionId") or ""),
                    )
                    self._send_json(int(res.get("status") or (200 if res.get("ok") else 400)), res)
                    return
                if path == "/act":
                    res = computer_act(data, agent_url)
                    self._send_json(int(res.get("status") or (200 if res.get("ok") else 400)), res)
                    return
                if path.startswith("/v1/actions/"):
                    act_name = path.removeprefix("/v1/actions/").strip("/")
                    merged = {"verifyAfter": True, **data, "action": act_name}
                    res = computer_act(merged, agent_url)
                    self._send_json(int(res.get("status") or (200 if res.get("ok") else 400)), res)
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
