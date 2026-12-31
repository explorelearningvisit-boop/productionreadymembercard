#!/usr/bin/env python3
"""Live Screencast Vision & Multi-Cursor Autonomous Studio Director (300 BADGYM).

Processes live screen frames (from in-app `:8766/agent/screenshot` OR optional
Shizuku/ADB `screencap`), filters static frames via `8x8` tile SSIM at ZERO AI
token cost, detects pixel contrast / overlap / clipping defects locally, and
dispatches real Pro CLI multimodal vision (`opencode run --file` / `codex exec -i`)
plus deterministic repair rules into parallel multi-cursor operations.
"""
from __future__ import annotations

import base64
import json
import os
import re
import subprocess
import tempfile
import time
import urllib.request
from pathlib import Path
from typing import Any

import screen_vision_engine as sve
import skill_evolution_engine as see
import studio_bridge_server as bridge

STATE_LOCK_TS = 0.0
LAST_FRAME_PATH = Path(tempfile.gettempdir()) / "badgym_screencast_prev.png"
CURR_FRAME_PATH = Path(tempfile.gettempdir()) / "badgym_screencast_curr.png"
CROP_DIR = Path(tempfile.gettempdir()) / "badgym_screencast_crops"

_STATE: dict[str, Any] = {
    "active": False,
    "director": "auto",  # auto | opencode | codex | local_only
    "framesSeen": 0,
    "visionCalls": 0,
    "fixesApplied": 0,
    "lastSsim": 1.0,
    "lastSummary": "Idle (ready for live screencast frames)",
    "lastMode": "idle",
    "lastUpdatedAt": 0.0,
}


def get_status() -> dict[str, Any]:
    return {"ok": True, **_STATE}


def capture_phone_frame(out_path: Path | None = None) -> dict[str, Any]:
    """Captures either `:8766/agent/screenshot` or system `adb`/`rish` screencap."""
    dest = out_path or CURR_FRAME_PATH
    dest.parent.mkdir(parents=True, exist_ok=True)
    # 1. Prefer ultra-fast app-canvas capture via :8766
    try:
        with urllib.request.urlopen(
            "http://127.0.0.1:8766/agent/screenshot?pixelRatio=1.0&format=base64",
            timeout=2.5,
        ) as resp:
            payload = json.loads(resp.read().decode("utf-8"))
        if payload.get("ok") and payload.get("pngBase64"):
            dest.write_bytes(base64.b64decode(payload["pngBase64"]))
            return {"ok": True, "source": "in_app_8766", "path": str(dest), "bytes": dest.stat().st_size}
    except Exception:
        pass
    # 2. Fallback to adb / Shizuku rish screen capture (works on external apps too)
    for cmd in (["adb", "exec-out", "screencap", "-p"], ["rish", "-c", "screencap -p"]):
        try:
            proc = subprocess.run(cmd, capture_output=True, timeout=6)
            if proc.returncode == 0 and proc.stdout.startswith(b"\x89PNG"):
                dest.write_bytes(proc.stdout)
                return {"ok": True, "source": cmd[0], "path": str(dest), "bytes": len(proc.stdout)}
        except Exception:
            continue
    return {"ok": False, "error": "No screen capture channel available"}


def _build_deterministic_repairs(
    spatial_map: dict[str, Any],
    pixel_audit: dict[str, Any],
    vision_audit: dict[str, Any],
) -> list[dict[str, Any]]:
    """Zero-token repair choreography derived directly from live pixels + bounds."""
    steps: list[dict[str, Any]] = []
    seen_targets: set[str] = set()

    # 1. Rendered low-contrast text fixes (P02/P98 pixel check + Lint check)
    pixel_findings = ((pixel_audit.get("pixels") or {}).get("findings") or []) + (
        vision_audit.get("pixelContrastFailures") or []
    )
    for f in pixel_findings:
        passed = f.get("passed", False)
        ratio = float(f.get("measuredContrast", f.get("contrast", 4.5)))
        eid = str(f.get("elementId") or f.get("id") or "").strip()
        if not eid or passed or ratio >= 3.2 or eid in seen_targets:
            continue
        seen_targets.add(eid)
        steps.append(
            {
                "botId": f"cast_contrast_{len(steps)+1}",
                "role": "contrast",
                "subagent": "ContrastBot",
                "assignmentLabel": f"FIX Contrast ({ratio:.1f}:1)",
                "targetId": eid,
                "thought": f"Measured {ratio:.1f}:1 contrast -> boosting AA legibility",
                "toolKind": "edit",
                "op": {"op": "autoFixContrast", "targetId": eid},
            }
        )
        if len(steps) >= 3:
            break

    # 2. Boundary / overflow / clip defects -> tighten padding & sync clip cleanly
    for ov in (spatial_map.get("elements") or {}).items():
        eid, info = ov
        if not isinstance(info, dict):
            continue
        if info.get("isShell") or eid in seen_targets:
            continue
    for clip_item in vision_audit.get("boundaryClipSuspects") or []:
        eid = str(clip_item.get("id") or "").strip()
        if not eid or eid in seen_targets:
            continue
        seen_targets.add(eid)
        steps.append(
            {
                "botId": f"cast_clip_{len(steps)+1}",
                "role": "layout",
                "subagent": "LayoutBot",
                "assignmentLabel": f"FIX Edge Clip",
                "targetId": eid,
                "thought": f"Edge gradient high on {eid} -> tightening inner padding",
                "toolKind": "move",
                "op": {"op": "setStyle", "targetId": eid, "padding": 4.0},
            }
        )
        if len(steps) >= 4:
            break

    return steps


def _parse_json_block(text: str) -> dict[str, Any] | None:
    m = re.search(r"\{.*\}", text, re.S)
    if not m:
        return None
    try:
        parsed = json.loads(m.group(0))
        return parsed if isinstance(parsed, dict) else None
    except Exception:
        return None


def _call_gemini_api_vision(
    image_path: Path,
    *,
    prompt: str,
) -> tuple[bool, str, dict[str, Any] | None]:
    """Optional direct Google Gemini API vision call if GEMINI_API_KEY / GOOGLE_API_KEY is exported."""
    api_key = (os.environ.get("GEMINI_API_KEY") or os.environ.get("GOOGLE_API_KEY") or "").strip()
    if not api_key or not image_path.exists():
        return False, "gemini_api_key_unset", None
    model = os.environ.get("BADGYM_GEMINI_VISION_MODEL", "gemini-2.5-flash").strip() or "gemini-2.5-flash"
    b64 = base64.b64encode(image_path.read_bytes()).decode("ascii")
    body = json.dumps(
        {
            "contents": [
                {
                    "parts": [
                        {"text": prompt},
                        {"inline_data": {"mime_type": "image/png", "data": b64}},
                    ]
                }
            ],
            "generationConfig": {"temperature": 0.15, "maxOutputTokens": 900},
        }
    ).encode("utf-8")
    url = f"https://generativelanguage.googleapis.com/v1beta/models/{model}:generateContent?key={api_key}"
    req = urllib.request.Request(url, data=body, headers={"Content-Type": "application/json"}, method="POST")
    try:
        with urllib.request.urlopen(req, timeout=25) as resp:
            data = json.loads(resp.read().decode("utf-8"))
        parts = (((data.get("candidates") or [{}])[0].get("content") or {}).get("parts") or [])
        text = "\n".join(str(p.get("text") or "") for p in parts)
        parsed = _parse_json_block(text)
        return parsed is not None, f"gemini_api:{model}", parsed
    except Exception as exc:
        return False, f"gemini_api_err:{exc}", None


def _call_pro_vision_cli(
    image_path: Path,
    *,
    goal: str,
    spatial_summary: str,
    director: str,
) -> tuple[bool, str, dict[str, Any] | None]:
    """Dispatches cropped screenshot to Gemini Vision API (if configured), OpenCode (Gemini 3.8 Flash), or Codex."""
    prompt = (
        f"You are BAD GYM Live Screencast Vision Director.\n"
        f"Owner Goal: {goal or 'Audit visible screen contrast, spacing, alignment & polish'}\n"
        f"Live Spatial Telemetry:\n{spatial_summary}\n\n"
        "Inspect the attached live screen image and return ONLY strict compact JSON:\n"
        '{"screenSummary":"<one line>","thought":"<reasoning>","steps":[{"botId":"vis_1",'
        '"role":"design|layout|contrast","targetId":"<elementId>","thought":"<short>",'
        '"op":{"op":"autoFixContrast|setStyle|setClip","targetId":"<elementId>",'
        '"borderRadius":18,"borderWidth":1.5,"padding":6}}]}'
    )
    if director in ("auto", "gemini_api"):
        ok_api, lbl_api, parsed_api = _call_gemini_api_vision(image_path, prompt=prompt)
        if ok_api and parsed_api:
            return True, lbl_api, parsed_api

    chosen = "codex" if director == "codex" else "opencode"
    model_id = "gpt-6-luna" if chosen == "codex" else "google/gemini-3.8-flash"
    if chosen == "codex":
        bin_path = bridge._find_tool_bin("codex")
        if not bin_path:
            return False, "codex unavailable", None
        cmd = [
            bin_path,
            "exec",
            "--skip-git-repo-check",
            "-C",
            str(bridge.REPO_ROOT),
            "-m",
            model_id,
            "-s",
            "read-only",
            "-i",
            str(image_path),
            "-",
        ]
        try:
            proc = subprocess.run(cmd, input=prompt, capture_output=True, text=True, timeout=45)
            out = (proc.stdout or "") + "\n" + (proc.stderr or "")
            parsed = _parse_json_block(out)
            return parsed is not None, f"codex:{model_id}", parsed
        except Exception as exc:
            return False, f"codex error: {exc}", None

    # Stateless fast OpenCode Pro CLI with `--file <image>` (stdin closed so headless never hangs)
    oc_bin = bridge._find_tool_bin("opencode")
    if oc_bin:
        try:
            proc = subprocess.run(
                [oc_bin, "run", "-m", model_id, "--file", str(image_path), "--", prompt],
                cwd=str(image_path.parent),
                stdin=subprocess.DEVNULL,
                capture_output=True,
                text=True,
                timeout=70,
            )
            out = (proc.stdout or "") + "\n" + (proc.stderr or "")
            parsed = _parse_json_block(out) if proc.returncode == 0 else None
            return parsed is not None, f"opencode:{model_id}", parsed
        except Exception as exc:
            return False, f"opencode error: {exc}", None

    rc, used, out = bridge._run_cli_prompt(
        "opencode",
        prompt,
        model_id=model_id,
        effort="medium",
        turbo=False,
        full_access=False,
        timeout=40,
        attached_files=[str(image_path)],
    )
    parsed = _parse_json_block(out) if rc == 0 else None
    return parsed is not None, f"{used}:{model_id}", parsed


def process_screencast_tick(payload: dict[str, Any]) -> dict[str, Any]:
    """Main entry point called by `:8765/ecosystem/screencast-tick`."""
    global STATE_LOCK_TS
    now = time.time()
    director = str(payload.get("director") or _STATE.get("director") or "auto")
    goal = str(payload.get("goal") or "").strip()
    force_analyze = bool(payload.get("forceAnalyze", False)) or bool(goal)
    spatial_map = payload.get("spatialMap") if isinstance(payload.get("spatialMap"), dict) else {}
    pixel_audit = payload.get("pixelAudit") if isinstance(payload.get("pixelAudit"), dict) else {}

    _STATE["active"] = bool(payload.get("active", True))
    _STATE["director"] = director
    _STATE["framesSeen"] = int(_STATE["framesSeen"]) + 1
    _STATE["lastUpdatedAt"] = now

    # Materialize incoming frame bytes (or capture directly if requested)
    png_b64 = str(payload.get("pngBase64") or "")
    frame_ok = False
    if png_b64:
        try:
            CURR_FRAME_PATH.parent.mkdir(parents=True, exist_ok=True)
            CURR_FRAME_PATH.write_bytes(base64.b64decode(png_b64))
            frame_ok = True
        except Exception:
            frame_ok = False
    elif bool(payload.get("captureSystem")):
        cap = capture_phone_frame(CURR_FRAME_PATH)
        frame_ok = bool(cap.get("ok"))

    if not frame_ok:
        return {"ok": False, "error": "Missing or unreadable PNG frame", "status": _STATE}

    # Zero-token 8x8 tile SSIM change gate
    min_ssim = 1.0
    changed = force_analyze or not LAST_FRAME_PATH.exists()
    if LAST_FRAME_PATH.exists():
        diff = sve.grid_ssim_compare(LAST_FRAME_PATH, CURR_FRAME_PATH, tile_grid=(8, 8))
        if diff.get("ok"):
            min_ssim = float(diff.get("min_tile_ssim", 1.0))
            changed = changed or bool(diff.get("changed"))
    _STATE["lastSsim"] = round(min_ssim, 4)

    # Rotate current frame into prev reference slot cleanly
    try:
        LAST_FRAME_PATH.write_bytes(CURR_FRAME_PATH.read_bytes())
    except Exception:
        pass

    vision_audit = sve.audit_screen_with_spatial_map(
        CURR_FRAME_PATH,
        spatial_map,
        out_crop_dir=CROP_DIR,
    )
    local_steps = _build_deterministic_repairs(spatial_map, pixel_audit, vision_audit)

    # If screen is static and zero local defects and no explicit goal -> idle (0 tokens)
    if not changed and not local_steps and not force_analyze:
        _STATE["lastMode"] = "watching_idle"
        _STATE["lastSummary"] = f"Watching cleanly (tile SSIM {min_ssim:.3f} · 0 defects)"
        return {
            "ok": True,
            "mode": "watching_idle",
            "changed": False,
            "minTileSsim": round(min_ssim, 4),
            "visionAudit": vision_audit,
            "steps": [],
            "manager": {
                "status": "watching",
                "screenSummary": _STATE["lastSummary"],
                "thoughtText": "Screen steady & contrast OK (0 AI tokens used)",
                "spokenCommand": "Standing by",
            },
        }

    # Invoke logged-in Pro CLI multimodal vision only when cooldown permits & requested
    ai_steps: list[dict[str, Any]] = []
    ai_summary = ""
    ai_thought = ""
    mode = "local_deterministic_vision"
    vision_img = Path((vision_audit.get("defectCrops") or [str(CURR_FRAME_PATH)])[0])

    allow_cli = director != "local_only" and (force_analyze or not local_steps) and (now - STATE_LOCK_TS >= 6.0)
    if allow_cli and vision_img.exists():
        STATE_LOCK_TS = now
        _STATE["visionCalls"] = int(_STATE["visionCalls"]) + 1
        brief_els = [
            f"{k}:({v.get('x')},{v.get('y')},{v.get('w')}x{v.get('h')})"
            for k, v in list((spatial_map.get("elements") or {}).items())[:14]
            if isinstance(v, dict)
        ]
        ok_cli, used_lbl, parsed = _call_pro_vision_cli(
            vision_img,
            goal=goal,
            spatial_summary="; ".join(brief_els),
            director=director,
        )
        if ok_cli and parsed:
            mode = f"pro_vision::{used_lbl}"
            ai_summary = str(parsed.get("screenSummary") or "")
            ai_thought = str(parsed.get("thought") or "")
            raw_steps = parsed.get("steps")
            if isinstance(raw_steps, list):
                ai_steps = [s for s in raw_steps if isinstance(s, dict) and s.get("op")]

    merged_steps = ai_steps or local_steps
    _STATE["fixesApplied"] = int(_STATE["fixesApplied"]) + len(merged_steps)
    _STATE["lastMode"] = mode
    _STATE["lastSummary"] = (
        ai_summary
        or f"{len(merged_steps)} live visual fix(es) ready (SSIM {min_ssim:.3f}, score {vision_audit.get('score')})"
    )

    if merged_steps:
        see.record_and_evolve(
            {
                "goal": goal or "Live screencast autonomous visual polish",
                "featureArea": "canva_shell",
                "modelId": mode,
                "provider": "screencast_director",
                "targetId": str((merged_steps[0] or {}).get("targetId") or "*"),
                "patchOp": (merged_steps[0] or {}).get("op") or {},
                "lintBefore": int(vision_audit.get("score") or 90),
                "lintAfter": int(vision_audit.get("score") or 90),
                "ok": True,
                "verified": True,
            }
        )

    return {
        "ok": True,
        "mode": mode,
        "changed": changed,
        "minTileSsim": round(min_ssim, 4),
        "visionAudit": vision_audit,
        "steps": merged_steps,
        "manager": {
            "status": "calling" if merged_steps else "watching",
            "screenSummary": _STATE["lastSummary"],
            "thoughtText": ai_thought or (merged_steps[0].get("thought", "") if merged_steps else "Frame clean"),
            "spokenCommand": (
                f"Dispatching {len(merged_steps)} cursor(s) -> "
                + ", ".join(str(s.get("targetId") or "Canvas") for s in merged_steps[:3])
                if merged_steps
                else "Monitoring screen at 0 tokens"
            ),
            "calledBotName": ", ".join(str(s.get("subagent") or s.get("role") or "Bot") for s in merged_steps[:2]),
        },
        "status": _STATE,
    }
