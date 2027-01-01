#!/usr/bin/env python3
"""NVIDIA NOCA-Inspired Pluggable Multi-Role Vision-Action Agent (`:8765` + `:8766`).

Implements NVIDIA NOCA (`github.com/NVIDIA/NOCA`, Apache-2.0) independent
role + controller separation tailored for mobile Android Studio & Termux:
  - Roles (`noca_config.json`): `planner`, `vision`, `computer_use`,
    `browser_use`, `terminal_use` (each independently swappable to NVIDIA
    Nemotron 3.5 Super VL/Lightning Free, Gemini, GPT-6 Codex, OpenAI/NIM
    `integrate.api.nvidia.com/v1`, or local zero-token evaluator).
  - Controllers:
      * Computer Controller (`:8766/agent/*` + ADB `tap`/`swipe`/`text`)
      * Browser Controller (safe HTTP / Chromium-MCP / CDP bridge)
      * Terminal Controller (`:8765` Bridge + Phone `LiveUiSchemaEngine` + `flutter attach`)
"""
from __future__ import annotations

import argparse
import base64
import json
import math
import os
import re
import shutil
import subprocess
import sys
import tempfile
import threading
import time
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path
from typing import Any

TOOL_DIR = Path(__file__).resolve().parent
if str(TOOL_DIR) not in sys.path:
    sys.path.insert(0, str(TOOL_DIR))

REPO_ROOT = Path(__file__).resolve().parent.parent
DEFAULT_AGENT = "http://127.0.0.1:8766"
NOCA_CONFIG_PATH = Path("/sdcard/Download/BADGYM_ASSETS_INBOX/noca_config.json")
FALLBACK_NOCA_CONFIG_PATH = REPO_ROOT / ".antigem" / "noca_config.json"

DEFAULT_NOCA_ROLES: dict[str, dict[str, Any]] = {
    "planner": {
        "model": "nemotron-lightning",
        "base_url": "http://127.0.0.1:8765/v1",
    },
    "vision": {
        "model": "gpt-6-luna",
        "base_url": "http://127.0.0.1:8765/v1",
    },
    "computer_use": {
        "model": "nemotron-super-vl",
        "controller": "http://127.0.0.1:8000",
    },
    "browser_use": {
        "model": "nemotron-lightning",
        "controller": "http://127.0.0.1:8001",
    },
    "terminal_use": {
        "model": "nemotron-lightning",
        "controller": "http://127.0.0.1:8002",
    },
}

PLUGGABLE_MODELS: dict[str, dict[str, Any]] = {
    "nemotron-super-vl": {
        "runner": "opencode",
        "model_id": "opencode/nemotron-3.5-super-vl-free",
        "label": "NVIDIA Nemotron 3.5 Super (Free Planner · Vision->Luna)",
        "vision": False,
        "pairedVisionModel": "gpt-6-luna",
        "free": True,
    },
    "nemotron-lightning": {
        "runner": "opencode",
        "model_id": "opencode/nemotron-3.5-lightning-free",
        "label": "NVIDIA Nemotron 3.5 Lightning (Free)",
        "vision": False,
        "free": True,
    },
    "gemini-3.8-flash": {
        "runner": "opencode",
        "model_id": "google/gemini-3.8-flash",
        "label": "Gemini 3.8 Flash Vision",
        "vision": True,
        "free": False,
    },
    "gemini-4-hydrogen": {
        "runner": "opencode",
        "model_id": "google/gemini-4-hydrogen",
        "label": "Gemini 4 Hydrogen Flagship",
        "vision": True,
        "free": False,
    },
    "gpt-6-luna": {
        "runner": "codex",
        "model_id": "gpt-6-luna",
        "label": "OpenAI Codex GPT-6 Luna",
        "vision": True,
        "free": False,
    },
    "deepseek-flash": {
        "runner": "opencode",
        "model_id": "opencode/deepseek-v4.1-flash-free",
        "label": "DeepSeek V4.1 Flash (Free)",
        "vision": False,
        "free": True,
    },
    "muse-ember": {
        "runner": "opencode",
        "model_id": "opencode/muse-ember-1.1-free",
        "label": "OpenCode Muse Ember (Free)",
        "vision": True,
        "free": True,
    },
    "crux-alpha-free": {
        "runner": "opencode",
        "model_id": "opencode/crux-alpha-free",
        "label": "OpenCode Crux Alpha (Free)",
        "vision": False,
        "pairedVisionModel": "muse-ember",
        "free": True,
    },
    "hy4-flash-free": {
        "runner": "opencode",
        "model_id": "opencode/hy4-flash-free",
        "label": "OpenCode HY4 Flash (Free)",
        "vision": False,
        "pairedVisionModel": "muse-ember",
        "free": True,
    },
    "iceman-free": {
        "runner": "opencode",
        "model_id": "opencode/iceman-free",
        "label": "OpenCode Iceman (Free)",
        "vision": False,
        "pairedVisionModel": "muse-ember",
        "free": True,
    },
    "mimo-v2.6-flash-free": {
        "runner": "opencode",
        "model_id": "opencode/mimo-v2.6-flash-free",
        "label": "OpenCode MiMo V2.6 Flash (Free)",
        "vision": False,
        "pairedVisionModel": "muse-ember",
        "free": True,
    },
    "flint-v1.1-free": {
        "runner": "opencode",
        "model_id": "opencode/flint-v1.1-free",
        "label": "OpenCode Flint v1.1 (Free)",
        "vision": False,
        "pairedVisionModel": "muse-ember",
        "free": True,
    },
    "gpt-6-astra-fast": {
        "runner": "codex",
        "model_id": "gpt-6-astra-fast",
        "label": "OpenAI Codex GPT-6 Astra Fast",
        "vision": True,
        "free": False,
    },
    "nvidia-nim-vlm": {
        "runner": "openai_http",
        "model_id": os.environ.get("NVIDIA_NIM_VLM_MODEL", "nvidia/nemotron-nano-12b-v2-vl"),
        "base_url": "https://integrate.api.nvidia.com/v1",
        "label": "NVIDIA NIM Nemotron VLM (API Key)",
        "vision": True,
        "free": True,
    },
    "custom-openai": {
        "runner": "openai_http",
        "model_id": os.environ.get("BADGYM_CUSTOM_VLM_MODEL", "custom-vlm"),
        "label": "Custom OpenAI-Compatible VLM",
        "vision": True,
        "free": False,
    },
    "openrouter-qwen-vl": {
        "runner": "openrouter",
        "model_id": os.environ.get("OPENROUTER_VLM_MODEL", "qwen/qwen2.5-vl-72b-instruct:free"),
        "base_url": "https://openrouter.ai/api/v1",
        "label": "OpenRouter Qwen 2.5 VL (Multi-Key Pool)",
        "vision": True,
        "free": True,
    },
    "openrouter-gemini-flash": {
        "runner": "openrouter",
        "model_id": "google/gemini-2.5-flash",
        "base_url": "https://openrouter.ai/api/v1",
        "label": "OpenRouter Gemini 2.5 Flash (Multi-Key Pool)",
        "vision": True,
        "free": False,
    },
    "openrouter-deepseek": {
        "runner": "openrouter",
        "model_id": "deepseek/deepseek-chat-v3-0324:free",
        "base_url": "https://openrouter.ai/api/v1",
        "label": "OpenRouter DeepSeek V3 (Multi-Key Pool)",
        "vision": False,
        "pairedVisionModel": "muse-ember",
        "free": True,
    },
    "local": {
        "runner": "local",
        "model_id": "local-zero-token",
        "label": "Zero-Token Deterministic Visual Repair",
        "vision": True,
        "free": True,
    },
}

_STATE_LOCK = threading.Lock()
_LOOP_THREAD: threading.Thread | None = None
_LOOP_STOP = threading.Event()
_AGENT_STATE: dict[str, Any] = {
    "running": False,
    "framework": "NOCA-Mobile/1.0 (NVIDIA Open Computer Agent Pattern)",
    "activeModelKey": "nemotron-super-vl",
    "roles": dict(DEFAULT_NOCA_ROLES),
    "stepsCompleted": 0,
    "lastSummary": "Idle (NOCA + NVIDIA Nemotron Vision Agent ready)",
    "lastActions": [],
    "lastScreenshotSource": "",
    "lastUpdatedAt": 0.0,
}


def load_noca_roles() -> dict[str, dict[str, Any]]:
    for p in (NOCA_CONFIG_PATH, FALLBACK_NOCA_CONFIG_PATH):
        try:
            if p.exists():
                data = json.loads(p.read_text(encoding="utf-8"))
                if isinstance(data, dict) and isinstance(data.get("roles"), dict):
                    merged = {k: dict(v) for k, v in DEFAULT_NOCA_ROLES.items()}
                    for rk, rv in data["roles"].items():
                        if isinstance(rv, dict):
                            merged[str(rk)] = dict(rv)
                    with _STATE_LOCK:
                        _AGENT_STATE["roles"] = merged
                        if merged.get("vision", {}).get("model"):
                            _AGENT_STATE["activeModelKey"] = str(merged["vision"]["model"])
                    return merged
        except Exception:
            pass
    return {k: dict(v) for k, v in DEFAULT_NOCA_ROLES.items()}


def save_noca_roles(roles: dict[str, Any]) -> dict[str, Any]:
    merged = load_noca_roles()
    for rk, rv in (roles or {}).items():
        if isinstance(rv, dict) and rk in ("planner", "vision", "computer_use", "browser_use", "terminal_use"):
            cur = dict(merged.get(rk) or {})
            cur.update(rv)
            merged[rk] = cur
    payload = {"framework": "NOCA-Mobile/1.0", "updatedAt": time.time(), "roles": merged}
    saved_to = ""
    for target in (NOCA_CONFIG_PATH, FALLBACK_NOCA_CONFIG_PATH):
        try:
            target.parent.mkdir(parents=True, exist_ok=True)
            target.write_text(json.dumps(payload, indent=2) + "\n", encoding="utf-8")
            saved_to = str(target)
            break
        except Exception:
            continue
    with _STATE_LOCK:
        _AGENT_STATE["roles"] = merged
        if merged.get("vision", {}).get("model"):
            _AGENT_STATE["activeModelKey"] = str(merged["vision"]["model"])
    return {"ok": True, "savedTo": saved_to, "roles": merged}


NOCA_TOML_PATH = REPO_ROOT / ".noca" / "agent.toml"


def get_noca_cli_health() -> dict[str, Any]:
    """Probes cloned official NVIDIA/NOCA repo & ARM64 binary via Termux proot."""
    bin_path = REPO_ROOT / ".noca" / "bin" / "noca"
    has_repo = (REPO_ROOT / ".noca" / "agent" / "src" / "noca_agent").is_dir()
    if not bin_path.exists():
        return {"ok": False, "hasRepo": has_repo, "binExists": False, "version": ""}
    try:
        proc = subprocess.run(
            ["proot", "--kill-on-exit", str(bin_path), "version"],
            capture_output=True,
            text=True,
            timeout=5,
        )
        ver = (proc.stdout or proc.stderr or "").strip().splitlines()[0] if (proc.stdout or proc.stderr) else ""
        return {"ok": proc.returncode == 0, "hasRepo": has_repo, "binExists": True, "version": ver}
    except Exception as exc:
        return {"ok": False, "hasRepo": has_repo, "binExists": True, "error": str(exc)}


def write_noca_agent_toml(roles: dict[str, dict[str, Any]] | None = None, out_path: Path = NOCA_TOML_PATH) -> Path:
    """Writes an official `.noca/agent` TOML config binding NOCA roles & :8000/:8001/:8002."""
    r = roles or load_noca_roles()
    vis = r.get("vision") or DEFAULT_NOCA_ROLES["vision"]
    plan = r.get("planner") or DEFAULT_NOCA_ROLES["planner"]
    comp = r.get("computer_use") or DEFAULT_NOCA_ROLES["computer_use"]
    brow = r.get("browser_use") or DEFAULT_NOCA_ROLES["browser_use"]
    term = r.get("terminal_use") or DEFAULT_NOCA_ROLES["terminal_use"]
    state_dir = str((REPO_ROOT / ".noca" / "agent-state").resolve())
    toml_body = (
        f'state_dir = "{state_dir}"\n\n'
        "[models.default]\n"
        f'model = "{plan.get("model", "nemotron-lightning")}"\n'
        f'base_url = "{plan.get("base_url", "http://127.0.0.1:8765/v1")}"\n'
        "temperature = 0.2\n\n"
        "[models.vision]\n"
        f'model = "{vis.get("model", "gpt-6-luna")}"\n'
        f'base_url = "{vis.get("base_url", "http://127.0.0.1:8765/v1")}"\n\n'
        "[models.planner]\n"
        f'model = "{plan.get("model", "nemotron-lightning")}"\n'
        f'base_url = "{plan.get("base_url", "http://127.0.0.1:8765/v1")}"\n\n'
        "[models.computer_use]\n"
        f'model = "{comp.get("model", "nemotron-super-vl")}"\n'
        'base_url = "http://127.0.0.1:8765/v1"\n\n'
        "[models.browser_use]\n"
        f'model = "{brow.get("model", "nemotron-lightning")}"\n'
        'base_url = "http://127.0.0.1:8765/v1"\n\n'
        "[models.terminal_use]\n"
        f'model = "{term.get("model", "nemotron-lightning")}"\n'
        'base_url = "http://127.0.0.1:8765/v1"\n\n'
        "[services]\n"
        'base_host = "127.0.0.1"\n'
        "computer_use_port = 8000\n"
        "browser_port = 8001\n"
        "terminal_use_port = 8002\n\n"
        "[limits]\n"
        "max_steps = 120\n"
        "concurrency = 4\n"
        "request_timeout_seconds = 60\n"
    )
    out_path.parent.mkdir(parents=True, exist_ok=True)
    out_path.write_text(toml_body, encoding="utf-8")
    return out_path


def list_pluggable_models() -> list[dict[str, Any]]:
    return [{"key": k, **v} for k, v in PLUGGABLE_MODELS.items()]


def get_agent_status() -> dict[str, Any]:
    load_noca_roles()
    cli = get_noca_cli_health()
    with _STATE_LOCK:
        return {"ok": True, **_AGENT_STATE, "nocaCli": cli, "models": list_pluggable_models()}


def openai_chat_completion(payload: dict[str, Any]) -> dict[str, Any]:
    """OpenAI-compatible `/v1/chat/completions` router for NOCA & external multi-model callers."""
    model_req = str(payload.get("model") or "nemotron-lightning")
    _, spec = resolve_model_spec(model_req)
    msgs = payload.get("messages") if isinstance(payload.get("messages"), list) else []
    prompt_parts: list[str] = []
    img_path: Path | None = None
    tmp_img: Path | None = None
    for m in msgs:
        if not isinstance(m, dict):
            continue
        c = m.get("content")
        if isinstance(c, str):
            prompt_parts.append(f"{m.get('role', 'user')}: {c}")
        elif isinstance(c, list):
            for item in c:
                if not isinstance(item, dict):
                    continue
                if item.get("type") == "text":
                    prompt_parts.append(str(item.get("text") or ""))
                elif item.get("type") == "image_url" and img_path is None:
                    url = str(((item.get("image_url") or {}).get("url")) or "")
                    if url.startswith("data:image/") and ";base64," in url:
                        b64 = url.split(";base64,", 1)[1]
                        tmp_img = Path(tempfile.gettempdir()) / f"noca_v1_{os.getpid()}.png"
                        tmp_img.write_bytes(base64.b64decode(b64))
                        img_path = tmp_img
    prompt = "\n".join(prompt_parts).strip() or "Respond with valid JSON."
    try:
        ok, used, parsed, raw_text = _ask_plugged_model_raw(spec, prompt, img_path)
    finally:
        if tmp_img and tmp_img.exists():
            try:
                tmp_img.unlink()
            except Exception:
                pass
    content = raw_text.strip() or json.dumps(parsed or {"ok": ok, "note": used})
    return {
        "id": f"noca-{int(time.time())}",
        "object": "chat.completion",
        "created": int(time.time()),
        "model": spec["model_id"],
        "choices": [{"index": 0, "message": {"role": "assistant", "content": content}, "finish_reason": "stop"}],
        "nocaUsed": used,
    }


def _http_json(
    method: str,
    url: str,
    payload: dict[str, Any] | None = None,
    timeout: float = 6.0,
) -> dict[str, Any]:
    data = json.dumps(payload).encode("utf-8") if payload is not None else None
    headers = {"Content-Type": "application/json"} if payload is not None else {}
    req = urllib.request.Request(url, data=data, headers=headers, method=method)
    with urllib.request.urlopen(req, timeout=timeout) as resp:
        return json.loads(resp.read().decode("utf-8"))


def load_openrouter_keys() -> list[str]:
    """Loads OpenRouter API keys from env or git-ignored ~/.antigem/openrouter_keys.json."""
    keys: list[str] = []
    for env_name in ("OPENROUTER_API_KEYS", "OPENROUTER_API_KEY"):
        raw = os.environ.get(env_name, "").strip()
        if raw:
            for item in raw.split(","):
                k = item.strip()
                if k and k not in keys:
                    keys.append(k)
    cfg_path = Path.home() / ".antigem" / "openrouter_keys.json"
    try:
        if cfg_path.exists():
            data = json.loads(cfg_path.read_text(encoding="utf-8"))
            raw_list = data if isinstance(data, list) else (data.get("keys") if isinstance(data, dict) else [])
            for item in (raw_list or []):
                k = str(item).strip()
                if k and k not in keys:
                    keys.append(k)
    except Exception:
        pass
    return keys


_OPENROUTER_KEY_IDX = 0


def openrouter_chat_completion(
    *,
    model_id: str,
    prompt: str,
    image_paths: list[Path] | None = None,
    timeout: int = 55,
) -> tuple[bool, str, str]:
    """Calls OpenRouter /chat/completions with automatic key rotation on 401/402/403/429."""
    global _OPENROUTER_KEY_IDX
    keys = load_openrouter_keys()
    if not keys:
        return False, "openrouter_key_missing", "Set OPENROUTER_API_KEY / OPENROUTER_API_KEYS or ~/.antigem/openrouter_keys.json"
    or_model = model_id.removeprefix("openrouter/").strip() or "qwen/qwen2.5-vl-72b-instruct:free"
    content: list[dict[str, Any]] = [{"type": "text", "text": prompt}]
    for p in (image_paths or []):
        try:
            if p and p.exists():
                ext = p.suffix.lower()
                mime = "image/jpeg" if ext in (".jpg", ".jpeg") else ("image/webp" if ext == ".webp" else "image/png")
                b64 = base64.b64encode(p.read_bytes()).decode("ascii")
                content.append({"type": "image_url", "image_url": {"url": f"data:{mime};base64,{b64}"}})
        except Exception:
            continue
    body = json.dumps({
        "model": or_model,
        "messages": [{"role": "user", "content": content}],
        "temperature": 0.15,
        "max_tokens": 900,
    }).encode("utf-8")

    last_err = ""
    n = len(keys)
    start_idx = _OPENROUTER_KEY_IDX % n
    for attempt in range(n):
        idx = (start_idx + attempt) % n
        key = keys[idx]
        req = urllib.request.Request(
            "https://openrouter.ai/api/v1/chat/completions",
            data=body,
            headers={
                "Authorization": f"Bearer {key}",
                "Content-Type": "application/json",
                "HTTP-Referer": "https://badgym.studio.local",
                "X-Title": "BAD GYM NOCA Studio",
            },
            method="POST",
        )
        try:
            with urllib.request.urlopen(req, timeout=min(timeout, 60)) as resp:
                data = json.loads(resp.read().decode("utf-8", errors="replace"))
            _OPENROUTER_KEY_IDX = (idx + 1) % n
            text = str((((data.get("choices") or [{}])[0].get("message") or {}).get("content")) or "").strip()
            return True, f"openrouter:{or_model}#k{idx+1}", text
        except urllib.error.HTTPError as he:
            last_err = f"HTTP {he.code}"
            if he.code in (401, 402, 403, 429):
                continue
            return False, f"openrouter_http_{he.code}", last_err
        except Exception as exc:
            last_err = str(exc)
            return False, "openrouter_err", last_err
    return False, f"openrouter_exhausted_{n}_keys", last_err


def capture_target_crop(
    image_path: Path | None,
    rect: dict[str, Any] | None,
    viewport: dict[str, Any] | None = None,
    *,
    margin: int = 28,
) -> Path | None:
    """Crops an inspected UI widget + surrounding margin so VLMs see exact letter clipping & borders."""
    if not image_path or not image_path.exists() or not rect:
        return None
    try:
        from PIL import Image
    except Exception:
        return None
    try:
        rw = float(rect.get("w") or 0)
        rh = float(rect.get("h") or 0)
        if rw <= 2 or rh <= 2:
            return None
        with Image.open(image_path) as im:
            iw, ih = im.size
            vw = float((viewport or {}).get("width") or 393)
            vh = float((viewport or {}).get("height") or 825)
            sx = iw / max(1.0, vw)
            sy = ih / max(1.0, vh)
            x1 = max(0, int((float(rect.get("x") or 0) - margin) * sx))
            y1 = max(0, int((float(rect.get("y") or 0) - margin) * sy))
            x2 = min(iw, int((float(rect.get("x") or 0) + rw + margin) * sx))
            y2 = min(ih, int((float(rect.get("y") or 0) + rh + margin) * sy))
            if x2 - x1 < 8 or y2 - y1 < 8:
                return None
            crop = im.crop((x1, y1, x2, y2))
            dest = Path(tempfile.gettempdir()) / "badgym_target_crop.png"
            crop.save(dest, format="PNG")
            return dest
    except Exception:
        return None


def capture_live_screen(agent_url: str = DEFAULT_AGENT, *, clean: bool = True) -> dict[str, Any]:
    """Captures full Studio UI frame (clean=True temporarily hides blocking toolbars/grid) into temp PNG."""
    dest = Path(tempfile.gettempdir()) / "badgym_vision_agent_curr.png"
    base = agent_url.rstrip("/")
    clean_q = "&clean=1" if clean else ""
    for ep, src_name in (
        (f"/agent/full-screenshot?pixelRatio=1.0&format=base64{clean_q}", "in_app_clean_8766" if clean else "in_app_full_8766"),
        ("/agent/screenshot?pixelRatio=1.0&format=base64", "in_app_canvas_8766"),
    ):
        try:
            res = _http_json("GET", f"{base}{ep}", timeout=3.5)
            b64 = str(res.get("pngBase64") or "")
            if res.get("ok") and b64:
                raw = base64.b64decode(b64)
                if raw.startswith(b"\x89PNG\r\n\x1a\n"):
                    dest.write_bytes(raw)
                    return {"ok": True, "source": src_name, "path": str(dest), "bytes": len(raw)}
        except Exception:
            pass

    for cmd in (["adb", "exec-out", "screencap", "-p"], ["rish", "-c", "screencap -p"]):
        try:
            proc = subprocess.run(cmd, capture_output=True, timeout=6)
            if proc.returncode == 0 and proc.stdout.startswith(b"\x89PNG\r\n\x1a\n"):
                dest.write_bytes(proc.stdout)
                return {"ok": True, "source": cmd[0], "path": str(dest), "bytes": len(proc.stdout)}
        except Exception:
            continue
    return {"ok": False, "error": "No screen capture channel active"}


def resolve_model_spec(model_key: str) -> tuple[str, dict[str, Any]]:
    raw = (model_key or "nemotron-super-vl").strip()
    if raw in PLUGGABLE_MODELS:
        return raw, PLUGGABLE_MODELS[raw]
    for k, spec in PLUGGABLE_MODELS.items():
        if spec["model_id"].lower() == raw.lower():
            return k, spec
    if raw.startswith("openrouter/"):
        return raw, {
            "runner": "openrouter",
            "model_id": raw,
            "label": f"OpenRouter ({raw})",
            "vision": True,
            "free": ":free" in raw.lower(),
        }
    # Allow arbitrary OpenCode/OpenAI model IDs dynamically plugged at runtime
    runner = "codex" if "gpt-" in raw.lower() and "/" not in raw else "opencode"
    return raw, {
        "runner": runner,
        "model_id": raw,
        "label": f"Custom Plugged ({raw})",
        "vision": True,
        "free": ":free" in raw.lower() or raw.lower().endswith("-free"),
    }


def _parse_json_reply(text: str) -> dict[str, Any] | None:
    """Extracts the last valid JSON object dict from CLI output (ignores prompt templates in stderr)."""
    raw = text or ""
    dec = json.JSONDecoder()
    candidates: list[dict[str, Any]] = []
    idx = 0
    n = len(raw)
    while idx < n:
        pos = raw.find("{", idx)
        if pos < 0:
            break
        try:
            obj, end = dec.raw_decode(raw, pos)
            if isinstance(obj, dict):
                candidates.append(obj)
            idx = max(pos + 1, end)
        except Exception:
            idx = pos + 1
    for obj in reversed(candidates):
        if "actions" in obj or "thought" in obj:
            return obj
    return candidates[-1] if candidates else None


def _ask_plugged_model_raw(
    spec: dict[str, Any],
    prompt: str,
    image_path: Path | None,
    *,
    timeout: int = 55,
    effort: str = "med",
) -> tuple[bool, str, dict[str, Any] | None, str]:
    runner = spec["runner"]
    model_id = spec["model_id"]

    if runner == "local":
        obj = {
            "thought": "Local deterministic spatial + UI audit",
            "actions": [{"type": "self_test"}],
        }
        return True, "local-zero-token", obj, json.dumps(obj)

    if runner == "openrouter":
        ok_or, used_or, raw_or = openrouter_chat_completion(
            model_id=model_id,
            prompt=prompt,
            image_paths=[image_path] if (image_path and spec.get("vision")) else None,
            timeout=timeout,
        )
        parsed = _parse_json_reply(raw_or) if ok_or else None
        return parsed is not None, used_or, parsed, raw_or

    if runner == "openai_http":
        base_url = (spec.get("base_url") or os.environ.get("BADGYM_CUSTOM_VLM_URL", "")).strip()
        api_key = (
            os.environ.get("NVIDIA_API_KEY")
            or os.environ.get("BADGYM_CUSTOM_VLM_KEY", "")
        ).strip()
        if not base_url:
            return False, "BADGYM_CUSTOM_VLM_URL unset", None, ""
        content: list[dict[str, Any]] = [{"type": "text", "text": prompt}]
        if image_path and image_path.exists() and spec.get("vision"):
            b64 = base64.b64encode(image_path.read_bytes()).decode("ascii")
            content.append({"type": "image_url", "image_url": {"url": f"data:image/png;base64,{b64}"}})
        body = json.dumps({
            "model": os.environ.get("BADGYM_CUSTOM_VLM_MODEL", model_id),
            "messages": [{"role": "user", "content": content}],
            "temperature": 0.15,
            "max_tokens": 900,
        }).encode("utf-8")
        headers = {"Content-Type": "application/json"}
        if api_key:
            headers["Authorization"] = f"Bearer {api_key}"
        req = urllib.request.Request(f"{base_url.rstrip('/')}/chat/completions", data=body, headers=headers, method="POST")
        try:
            with urllib.request.urlopen(req, timeout=timeout) as resp:
                data = json.loads(resp.read().decode("utf-8"))
            text = str((((data.get("choices") or [{}])[0].get("message") or {}).get("content")) or "")
            parsed = _parse_json_reply(text)
            return parsed is not None, f"openai_http:{model_id}", parsed, text
        except Exception as exc:
            return False, f"openai_http_err:{exc}", None, str(exc)

    if runner == "codex":
        codex_bin = shutil.which("codex")
        if not codex_bin:
            return False, "codex CLI missing", None, ""
        cmd = [codex_bin, "exec", "--skip-git-repo-check", "-C", str(REPO_ROOT), "-m", model_id, "-s", "read-only", "-c", 'approval_policy="never"']
        if image_path and image_path.exists() and spec.get("vision"):
            cmd.extend(["-i", str(image_path)])
        cmd.append("-")
        try:
            proc = subprocess.run(cmd, input=prompt, capture_output=True, text=True, timeout=timeout)
            stdout_txt = proc.stdout or ""
            raw_out = stdout_txt + "\n" + (proc.stderr or "")
            parsed = _parse_json_reply(stdout_txt) or _parse_json_reply(raw_out)
            return parsed is not None, f"codex:{model_id}", parsed, stdout_txt or raw_out
        except Exception as exc:
            return False, f"codex_err:{exc}", None, str(exc)

    oc_bin = shutil.which("opencode")
    if not oc_bin:
        return False, "opencode CLI missing", None, ""
    ckpt_path = REPO_ROOT / "docs" / "MODEL_SWARM_CHECKPOINT.json"
    if ckpt_path.exists():
        try:
            ckpt = json.loads(ckpt_path.read_text(encoding="utf-8"))
            cd = (ckpt.get("providerCooldowns") or {}).get("opencode:free-tier") or {}
            if float(cd.get("untilEpoch") or 0) > time.time():
                return False, "opencode_cooldown_skip", None, str(cd.get("reason") or "cooldown active")
        except Exception:
            pass
    cmd = [oc_bin, "run", "-m", model_id]
    if str(effort).lower() in ("high", "xhigh", "max"):
        cmd.append("--thinking")
    if image_path and image_path.exists() and spec.get("vision"):
        cmd.extend(["--file", str(image_path)])
    cmd.extend(["--", prompt])
    try:
        proc = subprocess.run(
            cmd,
            cwd=str(REPO_ROOT),
            stdin=subprocess.DEVNULL,
            capture_output=True,
            text=True,
            timeout=timeout,
        )
        stdout_txt = proc.stdout or ""
        raw_out = stdout_txt + "\n" + (proc.stderr or "")
        low = raw_out.lower()
        if "can't process image" in low or "cannot process image" in low or "quota exceeded" in low or "usage limit reached" in low or "connect a provider" in low:
            if "usage limit reached" in low or "connect a provider" in low:
                try:
                    ckpt = json.loads(ckpt_path.read_text(encoding="utf-8")) if ckpt_path.exists() else {"version": 2}
                    ckpt.setdefault("providerCooldowns", {})["opencode:free-tier"] = {
                        "untilEpoch": time.time() + 6 * 3600,
                        "untilUtc": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime(time.time() + 6 * 3600)),
                        "lastModelKey": model_key,
                        "reason": "Free usage limit reached",
                    }
                    ckpt_path.parent.mkdir(parents=True, exist_ok=True)
                    ckpt_path.write_text(json.dumps(ckpt, indent=2) + "\n", encoding="utf-8")
                except Exception:
                    pass
            return False, f"opencode_unsupported_or_quota:{model_id}", None, raw_out
        parsed = (_parse_json_reply(stdout_txt) or _parse_json_reply(raw_out)) if proc.returncode == 0 else None
        return parsed is not None, f"opencode:{model_id}", parsed, stdout_txt or raw_out
    except Exception as exc:
        return False, f"opencode_err:{exc}", None, str(exc)


def _ask_plugged_model(
    spec: dict[str, Any],
    prompt: str,
    image_path: Path | None,
    *,
    timeout: int = 55,
    effort: str = "med",
) -> tuple[bool, str, dict[str, Any] | None]:
    first_timeout = min(timeout, 25) if (image_path is not None and not spec.get("vision")) else timeout
    ok, used, parsed, _ = _ask_plugged_model_raw(spec, prompt, image_path, timeout=first_timeout, effort=effort)
    if (not ok or not parsed) and image_path is not None and not spec.get("vision"):
        pair_key = str(spec.get("pairedVisionModel") or "gpt-6-luna")
        _, pair_spec = resolve_model_spec(pair_key)
        p_ok, p_used, p_parsed, _ = _ask_plugged_model_raw(pair_spec, prompt, image_path, timeout=max(timeout, 60), effort=effort)
        if p_ok and p_parsed:
            return True, f"{p_used}+{spec['model_id']}", p_parsed
    return ok, used, parsed


_CONTROL_CHARS_RE = re.compile(r"[\x00-\x08\x0b\x0c\x0e-\x1f\x7f]")
_PROMPT_INJECTION_RE = re.compile(
    r"(?i)(?:<\|im_start\|>|<\|im_end\|>|<\|system\|>|<\|endoftext\|>|"
    r"\[/?INST\]|<</?SYS>>|</?system>|###\s*(?:system|instruction)\s*:|"
    r"ignore\s+(?:all\s+)?previous\s+instructions|disregard\s+(?:all\s+)?prior\s+instructions|"
    r"system\s+override\s*:?)"
)

_DP_EDIT_FLOAT_BOUNDS: dict[str, tuple[float, float]] = {
    "dx": (-240.0, 240.0),
    "dy": (-240.0, 240.0),
    "scale": (0.3, 3.0),
    "widthScale": (0.3, 2.5),
    "heightScale": (0.3, 2.5),
    "borderWidth": (0.0, 12.0),
    "borderRadius": (0.0, 64.0),
    "frostBlur": (0.0, 24.0),
    "glassOpacity": (0.0, 0.92),
    "opacity": (0.05, 1.0),
    "shadowBlur": (0.0, 48.0),
    "rotationDeg": (-360.0, 360.0),
    "fontSizeDelta": (-8.0, 16.0),
    "letterSpacingDelta": (-2.0, 8.0),
    "paddingDelta": (0.0, 24.0),
    "blur": (0.0, 20.0),
    "hoverLift": (0.0, 12.0),
    "depthZ": (-120.0, 120.0),
    "tiltXDeg": (-40.0, 40.0),
    "tiltYDeg": (-40.0, 40.0),
}

_DP_EDIT_INT_BOUNDS: dict[str, tuple[int, int]] = {
    "textFxStyle": (0, 7),
    "zLayer": (-20, 20),
}


def sanitize_untrusted_text(raw: str, max_len: int = 1200) -> str:
    """Strips control chars and prompt-injection delimiters from untrusted UI/web snippets."""
    if not raw:
        return ""
    cleaned = _CONTROL_CHARS_RE.sub("", str(raw))
    cleaned = _PROMPT_INJECTION_RE.sub("[filtered]", cleaned)
    cleaned = re.sub(r"[ \t\r\f\v]+", " ", cleaned)
    cleaned = re.sub(r"\n{3,}", "\n\n", cleaned).strip()
    return cleaned[:max_len]


def clamp_dp_edit_fields(fields: dict[str, Any]) -> dict[str, Any]:
    """Clamps numeric dp_edit fields to safe bounds matching Flutter SafeBoundsGuard/ElementOverride."""
    out: dict[str, Any] = {}
    for k, v in (fields or {}).items():
        if v is None:
            continue
        key = str(k)
        if key in _DP_EDIT_INT_BOUNDS and not isinstance(v, bool) and isinstance(v, (int, float)):
            if not math.isfinite(float(v)):
                continue
            lo, hi = _DP_EDIT_INT_BOUNDS[key]
            out[key] = max(lo, min(hi, int(round(float(v)))))
        elif key in _DP_EDIT_FLOAT_BOUNDS and not isinstance(v, bool) and isinstance(v, (int, float)):
            fval = float(v)
            if not math.isfinite(fval):
                continue
            lo, hi = _DP_EDIT_FLOAT_BOUNDS[key]
            out[key] = round(max(lo, min(hi, fval)), 4)
        else:
            out[key] = v
    return out


def normalize_dp_edit_fields(fields: dict[str, Any]) -> dict[str, Any]:
    """Maps common AI aliases to exact `:8766/agent/dp-edit` field names and clamps safe bounds."""
    alias = {
        "inkColor": "textColor",
        "fgColor": "textColor",
        "color": "textColor",
        "bgOpacity": "glassOpacity",
        "radius": "borderRadius",
        "blur": "frostBlur",
        "fontDelta": "fontSizeDelta",
        "x": "dx",
        "y": "dy",
        "offsetX": "dx",
        "offsetY": "dy",
        "wScale": "widthScale",
        "hScale": "heightScale",
    }
    out: dict[str, Any] = {}
    for k, v in (fields or {}).items():
        if v is None:
            continue
        mapped = alias.get(str(k), str(k))
        out[mapped] = v
    return clamp_dp_edit_fields(out)


def _execute_action(
    act: dict[str, Any],
    *,
    agent_url: str,
    allow_adb: bool,
    allow_web: bool,
) -> dict[str, Any]:
    kind = str(act.get("type") or "").strip().lower()
    base = agent_url.rstrip("/")

    # Normalize dp_edit fields BEFORE routing anywhere so :8766 never drops aliases
    if kind == "dp_edit":
        raw_fields = act.get("fields") if isinstance(act.get("fields"), dict) else {}
        if "id" not in raw_fields and act.get("targetId"):
            raw_fields = {"id": act["targetId"], **raw_fields}
        fields = normalize_dp_edit_fields(raw_fields)
        target_id = str(fields.get("id") or act.get("targetId") or "PassFrame")
        _emit_cursor(agent_url, {
            "botId": str(act.get("botId") or "noca_worker"),
            "role": str(act.get("role") or "qa"),
            "modelSlot": str(act.get("modelSlot") or "NOCA·Nemotron"),
            "difficultyTier": "T2·FREE",
            "thought": str(act.get("thought") or f"Editing {target_id}"),
            "intent": f"Studio dp-edit {target_id}",
            "target": target_id,
            "phase": "editing",
            "ttlSec": 3.0,
        })
        try:
            _http_json("POST", f"{base}/agent/ui-action", {"op": "select", "id": target_id, "openPanel": False}, timeout=2.5)
        except Exception:
            pass
        act = {**act, "fields": fields}

    # Route cleanly through NOCA Mobile Controllers (:8000 / :8001 / :8002) when up
    if kind in ("dp_edit", "ui_action", "ui_schema", "self_test", "adb_tap", "adb_swipe", "adb_drag", "adb_text", "adb_back"):
        if kind.startswith("adb_") and not allow_adb:
            return {"type": kind, "ok": False, "error": "ADB actions disabled"}
        try:
            res = _http_json("POST", "http://127.0.0.1:8000/act", act, timeout=12.0)
            if res.get("ok"):
                return res
        except Exception:
            pass

    if kind == "web_fetch" and allow_web:
        try:
            res = _http_json("POST", "http://127.0.0.1:8001/fetch", {"url": act.get("url")}, timeout=12.0)
            if res.get("ok"):
                return {"type": kind, **res}
        except Exception:
            pass

    if kind == "hot_reload":
        try:
            return _http_json("POST", "http://127.0.0.1:8002/hot-reload", {"fullRestart": bool(act.get("fullRestart", False))}, timeout=4.0)
        except Exception as exc:
            return {"type": kind, "ok": False, "error": str(exc)}

    if kind == "dp_edit":
        fields = act.get("fields") if isinstance(act.get("fields"), dict) else {}
        if "id" not in fields and act.get("targetId"):
            fields = {"id": act["targetId"], **fields}
        res = _http_json("POST", f"{base}/agent/dp-edit", fields, timeout=4.0)
        return {"type": kind, "ok": bool(res.get("ok", True)), "fields": fields, "result": res}

    if kind == "cursor_focus":
        payload = {
            k: v
            for k, v in act.items()
            if k not in ("type",)
        }
        if "id" not in payload and payload.get("targetId"):
            payload["id"] = payload["targetId"]
        res = _http_json("POST", f"{base}/agent/cursor-focus", payload, timeout=4.0)
        return {"type": kind, "ok": bool(res.get("ok", True)), "inspection": res}

    if kind == "cursor_event":
        ev = act.get("event") if isinstance(act.get("event"), dict) else act
        _emit_cursor(agent_url, ev)
        return {"type": kind, "ok": True}

    if kind == "ui_action":
        payload = act.get("payload") if isinstance(act.get("payload"), dict) else act
        res = _http_json("POST", f"{base}/agent/ui-action", payload, timeout=4.0)
        return {"type": kind, "ok": bool(res.get("ok", True)), "result": res}

    if kind == "ui_schema":
        patch = act.get("patch") if isinstance(act.get("patch"), dict) else {}
        res = _http_json("POST", f"{base}/agent/ui-schema", patch, timeout=4.0)
        return {"type": kind, "ok": bool(res.get("ok", True)), "result": res}

    if kind == "self_test":
        res = _http_json("POST", f"{base}/agent/self-test-all", {}, timeout=12.0)
        return {"type": kind, "ok": bool(res.get("ok")), "passed": res.get("passed"), "total": res.get("total")}

    if kind == "adb_tap" and allow_adb:
        x, y = int(act.get("x", 0)), int(act.get("y", 0))
        subprocess.run(["adb", "shell", "input", "tap", str(x), str(y)], timeout=4, check=False)
        return {"type": kind, "ok": True, "x": x, "y": y}

    if kind in ("adb_swipe", "adb_drag") and allow_adb:
        coords = [str(int(act.get(k, 0))) for k in ("x1", "y1", "x2", "y2")]
        dur = str(int(act.get("ms", 500 if kind == "adb_drag" else 260)))
        op = "draganddrop" if kind == "adb_drag" else "swipe"
        subprocess.run(["adb", "shell", "input", op, *coords, dur], timeout=5, check=False)
        return {"type": kind, "ok": True}

    if kind == "adb_back" and allow_adb:
        subprocess.run(["adb", "shell", "input", "keyevent", "KEYCODE_BACK"], timeout=4, check=False)
        return {"type": kind, "ok": True}

    if kind == "adb_text" and allow_adb:
        txt = str(act.get("text") or "").replace(" ", "%s")[:120]
        subprocess.run(["adb", "shell", "input", "text", txt], timeout=4, check=False)
        return {"type": kind, "ok": True}

    if kind == "web_fetch" and allow_web:
        url = str(act.get("url") or "").strip()
        if url.startswith(("https://", "http://")):
            req = urllib.request.Request(url, headers={"User-Agent": "BADGYM-VisionAgent/1.0"})
            with urllib.request.urlopen(req, timeout=8) as resp:
                raw = resp.read(2048).decode("utf-8", errors="replace")
            return {"type": kind, "ok": True, "url": url, "preview": raw[:240]}
        return {"type": kind, "ok": False, "error": "Invalid URL scheme"}

    return {"type": kind or "unknown", "ok": False, "error": "Unsupported or disabled action"}


def _emit_cursor(agent_url: str, ev: dict[str, Any]) -> None:
    try:
        _http_json("POST", f"{agent_url.rstrip('/')}/agent/cursor-event", ev, timeout=2.5)
    except Exception:
        pass


def run_vision_step(
    *,
    goal: str = "Inspect live screen & improve UI cleanly",
    model_key: str = "",
    agent_url: str = DEFAULT_AGENT,
    allow_adb: bool = False,
    allow_web: bool = False,
    dry_run: bool = False,
    extra_context: str = "",
    focus_rect: dict[str, Any] | None = None,
    effort: str = "med",
) -> dict[str, Any]:
    """Single NOCA Observe -> Role-Bound VLM/Planner -> Multi-Cursor Act -> Verify cycle."""
    roles = load_noca_roles()
    chosen_vision = model_key.strip() or str((roles.get("vision") or {}).get("model") or "gpt-6-luna")
    planner_model = str((roles.get("planner") or {}).get("model") or "nemotron-lightning")
    resolved_key, spec = resolve_model_spec(chosen_vision)
    cap = capture_live_screen(agent_url) if not dry_run else {"ok": True, "source": "dry_run", "path": None}
    img_path = Path(cap["path"]) if cap.get("ok") and cap.get("path") else None

    spatial_summary: dict[str, Any] = {}
    schema_state: dict[str, Any] = {}
    pixel_audit: dict[str, Any] = {}
    if not dry_run:
        try:
            spatial_summary = _http_json("GET", f"{agent_url.rstrip('/')}/agent/spatial-map", timeout=3.0)
        except Exception:
            spatial_summary = {}
        try:
            schema_state = _http_json("GET", f"{agent_url.rstrip('/')}/agent/ui-schema", timeout=3.0)
        except Exception:
            schema_state = {}
        try:
            pixel_audit = _http_json("GET", f"{agent_url.rstrip('/')}/agent/pixel-audit?pixelRatio=0.5", timeout=5.0)
        except Exception:
            pixel_audit = {}

    elements = list((spatial_summary.get("elements") or {}).keys())[:36]
    findings = (pixel_audit.get("pixels") or {}).get("findings") if isinstance(pixel_audit.get("pixels"), dict) else []
    low_contrast = [
        {
            "id": f.get("elementId"),
            "contrast": f.get("measuredContrast"),
            "fgLum": f.get("fgLuminance"),
            "bgLum": f.get("bgLuminance"),
        }
        for f in (findings or [])
        if isinstance(f, dict) and not f.get("passed", True)
    ]
    overlaps_count = int((pixel_audit.get("spatial") or {}).get("overlapCount") or 0)

    if not dry_run:
        _emit_cursor(
            agent_url,
            {
                "botId": "vlm_director",
                "role": "qa",
                "modelSlot": f"{spec['model_id']} + {planner_model}",
                "difficultyTier": "T2·FREE" if spec.get("free") else "T3·PRO",
                "thought": f"Observing ({cap.get('source', 'screen')}) · {len(low_contrast)} contrast alert(s)",
                "intent": f"Vision scan: {goal[:48]}",
                "target": (low_contrast[0]["id"] if low_contrast else (elements[0] if elements else "PassFrame")),
                "phase": "inspecting",
                "ttlSec": 4.5,
            },
        )

    safe_goal = sanitize_untrusted_text(goal, max_len=400)
    brain_snippet = ""
    try:
        import local_brain_trainer as _lbt

        brain_hits = _lbt.query_local_brain(safe_goal or goal, limit=3)
        compact_brain = {
            "elements": [e.get("element_id") for e in (brain_hits.get("elements") or [])[:3]],
            "sources": [
                {"id": s.get("element_id"), "file": s.get("source_file"), "lines": s.get("line_hint"), "rule": s.get("safe_rule")}
                for s in (brain_hits.get("elementSources") or [])[:2]
            ],
            "assets": [a.get("name") for a in (brain_hits.get("assets") or [])[:3]],
            "predictedOp": brain_hits.get("predictedOp"),
            "wins": [
                {
                    "target": ex.get("target_element"),
                    "op": ex.get("action_op"),
                    "params": ex.get("params_json"),
                }
                for ex in (brain_hits.get("examples") or [])[:2]
            ],
        }
        if any(compact_brain.values()):
            brain_snippet = json.dumps(compact_brain, ensure_ascii=False)[:450]
    except Exception:
        brain_snippet = ""

    combined_extra = sanitize_untrusted_text(
        " | ".join(part for part in (extra_context, f"LocalBrain: {brain_snippet}" if brain_snippet else "") if part),
        max_len=1200,
    )

    prompt = (
        f"BAD GYM NOCA Skydive UI Agent ({spec['label']}). Goal: {safe_goal}\n"
        f"FailingContrast(<3.0): {json.dumps(low_contrast)} | Overlaps: {overlaps_count} | Elements: {elements[:22]}\n"
        + (f"CursorFocus&Properties: {combined_extra}\n" if combined_extra else "")
        + "Step 1: Move & pin cursor onto target via {\"type\":\"cursor_focus\",\"id\":\"<elementId>\",\"openPanel\":false,\"thought\":\"<why>\"}.\n"
        "Step 2: Apply REAL layout/size/style edits via dp_edit:\n"
        "  - Size & Position: dx, dy, widthScale (e.g. 0.92 or 1.08), heightScale (0.85..1.15), scale, rotationDeg, zLayer, hidden\n"
        "  - Visuals & Type: textColor(#AARRGGBB), bgColor, borderColor, borderWidth, borderRadius, frostBlur, glassOpacity, fontSizeDelta, textFxStyle(0..7), textOverride, save\n"
        "Step 3: Move or clear blocking Studio bars via ui_action ops: drag_panel(dx,dy), drag_toolbar(dx,dy), set_grid(show:false), set_inspect_mode(enabled:true/false), toggle_properties, rail_tab, zoom.\n"
        "Think like a human UI designer: resize overlapping/crowded elements, move toolbars out of the way, refine visuals, return ONLY compact JSON:\n"
        '{"thought":"<real visual diagnosis>","done":false,"target":"<elementId>","nextTarget":"<next elementId to inspect next>",'
        '"actions":[{"type":"cursor_focus","id":"<elementId>","openPanel":false,"thought":"Inspecting geometry & layers"},{"type":"dp_edit","targetId":"<elementId>","fields":{"widthScale":0.95,"dx":0,"dy":2,"borderRadius":18,"borderWidth":1.5,"save":true}}]}'
    )

    crop_path = capture_target_crop(img_path, focus_rect, spatial_summary.get("viewport")) if not dry_run else None
    vlm_image = crop_path or img_path
    if dry_run:
        ok, used, plan = True, f"dry_run:{spec['model_id']}", {
            "thought": f"Dry run planned via {spec['label']}",
            "target": "PassFrame",
            "actions": [{"type": "ui_schema", "patch": {"topBarTitle": "BAD GYM Live"}}],
        }
    else:
        if str(effort).lower() != "med":
            ok, used, plan = _ask_plugged_model(spec, prompt, vlm_image, effort=effort)
        else:
            ok, used, plan = _ask_plugged_model(spec, prompt, vlm_image)
        if not ok or not plan:
            # Safe deterministic local fallback so vision loop never dies silently
            used = f"{used}->local_fallback"
            plan = {
                "thought": "Applied safe deterministic QA verification pass",
                "target": elements[0] if elements else "PassFrame",
                "actions": [{"type": "self_test"}],
            }

    executed: list[dict[str, Any]] = []
    if not dry_run:
        for act in (plan.get("actions") or [])[:4]:
            if isinstance(act, dict):
                try:
                    executed.append(
                        _execute_action(
                            act,
                            agent_url=agent_url,
                            allow_adb=allow_adb,
                            allow_web=allow_web,
                        )
                    )
                except Exception as exc:
                    executed.append({"type": act.get("type"), "ok": False, "error": str(exc)})
        _emit_cursor(
            agent_url,
            {
                "botId": "vlm_director",
                "role": "qa",
                "modelSlot": spec["model_id"],
                "difficultyTier": "T2·FREE" if spec.get("free") else "T3·PRO",
                "thought": str(plan.get("thought") or "Done"),
                "intent": f"Done · {len(executed)} action(s)",
                "diffSummary": f"{len(executed)} live op(s)",
                "target": str(plan.get("target") or "PassFrame"),
                "phase": "returning",
                "ttlSec": 1.3,
            },
        )
    else:
        executed = [{"type": str(a.get("type")), "ok": True, "dryRun": True} for a in (plan.get("actions") or [])]

    with _STATE_LOCK:
        _AGENT_STATE["activeModelKey"] = resolved_key
        _AGENT_STATE["stepsCompleted"] += 1
        _AGENT_STATE["lastSummary"] = str(plan.get("thought") or used)
        _AGENT_STATE["lastActions"] = executed
        _AGENT_STATE["lastScreenshotSource"] = str(cap.get("source") or "")
        _AGENT_STATE["lastUpdatedAt"] = time.time()

    return {
        "ok": True,
        "modelKey": resolved_key,
        "modelUsed": used,
        "screenshot": cap.get("source"),
        "thought": plan.get("thought"),
        "done": bool(plan.get("done", False)),
        "target": str(plan.get("target") or ""),
        "nextTarget": str(plan.get("nextTarget") or plan.get("target") or ""),
        "actions": executed,
    }


def start_continuous_loop(
    *,
    goal: str = "Continuously monitor screen, fix UI/layout issues, and report clean diffs",
    model_key: str = "nemotron-super-vl",
    interval_sec: float = 3.0,
    max_steps: int = 20,
    agent_url: str = DEFAULT_AGENT,
    allow_adb: bool = False,
    allow_web: bool = False,
) -> dict[str, Any]:
    global _LOOP_THREAD
    with _STATE_LOCK:
        if _LOOP_THREAD and _LOOP_THREAD.is_alive():
            return {"ok": True, "alreadyRunning": True, **_AGENT_STATE}
        _LOOP_STOP.clear()
        _AGENT_STATE["running"] = True
        _AGENT_STATE["activeModelKey"] = model_key

        def _worker() -> None:
            try:
                for _ in range(max(1, max_steps)):
                    if _LOOP_STOP.is_set():
                        break
                    run_vision_step(
                        goal=goal,
                        model_key=model_key,
                        agent_url=agent_url,
                        allow_adb=allow_adb,
                        allow_web=allow_web,
                    )
                    if _LOOP_STOP.wait(max(1.0, interval_sec)):
                        break
            finally:
                with _STATE_LOCK:
                    _AGENT_STATE["running"] = False

        _LOOP_THREAD = threading.Thread(target=_worker, daemon=True)
        _LOOP_THREAD.start()
    return {"ok": True, "started": True, "modelKey": model_key}


def stop_continuous_loop() -> dict[str, Any]:
    _LOOP_STOP.set()
    with _STATE_LOCK:
        _AGENT_STATE["running"] = False
    return {"ok": True, "stopped": True}


def main() -> int:
    ap = argparse.ArgumentParser(description="Pluggable Nemotron / Multi-VLM Vision-Action Agent")
    ap.add_argument("--model", default="nemotron-super-vl")
    ap.add_argument("--goal", default="Observe screen and verify clean UI & layout")
    ap.add_argument("--url", default=DEFAULT_AGENT)
    ap.add_argument("--adb", action="store_true")
    ap.add_argument("--web", action="store_true")
    ap.add_argument("--dry-run", action="store_true")
    ap.add_argument("--list-models", action="store_true")
    args = ap.parse_args()

    if args.list_models:
        print(json.dumps(list_pluggable_models(), indent=2))
        return 0
    res = run_vision_step(
        goal=args.goal,
        model_key=args.model,
        agent_url=args.url,
        allow_adb=args.adb,
        allow_web=args.web,
        dry_run=args.dry_run,
    )
    print(json.dumps(res, indent=2, ensure_ascii=False))
    return 0 if res.get("ok") else 1


if __name__ == "__main__":
    raise SystemExit(main())
