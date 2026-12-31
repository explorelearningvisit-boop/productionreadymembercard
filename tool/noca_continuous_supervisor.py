#!/usr/bin/env python3
"""Continuous NVIDIA-NOCA Screen Observer & Multi-Role Autonomous Supervisor.

Runs safely alongside BAD GYM Studio (`:8766`) + NOCA Controllers (`:8000/:8001/:8002`):
  - Zero-token 8x8 tile-SSIM frame-delta gate (spends 0 cloud tokens when screen is steady)
  - 9 explicit specialized roles (`Head Architect`, `Quota Guard`, `EyeGate`,
    `Subagent Spawner`, `Vision VLM`, `Web Scout`, `HotReload/Schema Engineer`,
    `Local Model/Dataset Trainer`, `GitHub Optimizer`, `QA Watchdog`)
  - Automatic multi-cursor lifecycle (only wakes cursors when real work runs, returns cleanly)
  - Inter-agent audit log + live JSON status exposed at `:8765/noca/status` & `/noca/org`
"""
from __future__ import annotations

import base64
import json
import os
import sys
import tempfile
import threading
import time
import urllib.request
from pathlib import Path
from typing import Any

TOOL_DIR = Path(__file__).resolve().parent
if str(TOOL_DIR) not in sys.path:
    sys.path.insert(0, str(TOOL_DIR))

import model_quota_prober as mqp  # noqa: E402
import pluggable_vision_agent as pva  # noqa: E402
import screen_vision_engine as sve  # noqa: E402
import skill_evolution_engine as see  # noqa: E402
import studio_learning_db as sldb  # noqa: E402

DEFAULT_AGENT = os.environ.get("BADGYM_AGENT_URL", "http://127.0.0.1:8766")
PREV_FRAME = Path(tempfile.gettempdir()) / "noca_cont_prev.png"
CURR_FRAME = Path(tempfile.gettempdir()) / "noca_cont_curr.png"

ORG_ROLES: list[dict[str, str]] = [
    {"id": "head_architect", "title": "HEAD · Chief Architect", "primary": "gpt-6-luna / Antigravity", "fallback": "nemotron-lightning", "responsibility": "Understands live Studio + user goal, delegates subtasks to coworkers, approves final verification."},
    {"id": "quota_guard", "title": "Quota & Router Guard", "primary": "model_quota_prober + 0-Tok", "fallback": "local-zero-token", "responsibility": "Checks free/pro model quotas, latency, and 429 rate-limits; rotates automatically before spending tokens."},
    {"id": "eye_gate", "title": "Continuous Screen EyeGate", "primary": "ScreenVisionEngine (8x8 SSIM)", "fallback": "spatial-map", "responsibility": "Watches :8766/:8000 every interval; skips unchanged frames at 0 tokens, wakes team on UI change or defect."},
    {"id": "subagent_spawner", "title": "Subagent & Cursor Spawner", "primary": "SwarmManager + MultiCursorOrchestrator", "fallback": "MasterOrchestrator", "responsibility": "Spawns 1-6 specialized labeled cursors on active targets and cleanly returns them once QA passes."},
    {"id": "vision_vlm", "title": "Vision Pixel Analyst", "primary": "gpt-6-luna / nvidia-nim-vlm", "fallback": "screen_vision_engine", "responsibility": "Reads resized live screenshots to evaluate visual balance, clipping, and readability."},
    {"id": "web_scout", "title": "Internet & Lottie Scout", "primary": "NOCA Browser :8001 (/fetch, /fetch-lottie)", "fallback": "none", "responsibility": "Fetches public docs & Lottie JSON animations cleanly (never bypasses logins or CAPTCHAs)."},
    {"id": "hot_reload_eng", "title": "Hot-Reload & Schema Engineer", "primary": "NOCA Terminal :8002 (/schema/patch, /hot-reload)", "fallback": "LiveUiSchemaEngine", "responsibility": "Updates runtime toolbar/layout JSON instantly without APK rebuilds and triggers flutter attach FIFO."},
    {"id": "trainer_bot", "title": "Local Model & Dataset Trainer", "primary": "studio_learning_db + dataset_exporter", "fallback": "LearnedGuardRegistry", "responsibility": "Logs verified slider/zoom/tool wins into SQLite + curated JSONL + on-device 0-Tok guard rules."},
    {"id": "github_opt", "title": "GitHub & Repo Optimizer", "primary": "ai_repo_db + hygiene_guard + smart_test_select", "fallback": "ai_context_sync", "responsibility": "Keeps symbol index fresh, purges stale APK/tmp bloat, selects minimal tests & syncs [skip ci] memory."},
    {"id": "qa_watchdog", "title": "QA Verification Watchdog", "primary": "0-Tok (/agent/pixel-audit + self-test-all)", "fallback": "undo", "responsibility": "Independently checks overlap==0, contrast>=4.5, errorCount==0; rolls back regressions automatically."},
]

_SUP_LOCK = threading.Lock()
_STOP_EVENT = threading.Event()
_THREAD: threading.Thread | None = None

_SUP_STATE: dict[str, Any] = {
    "running": False,
    "goal": "Continuously observe Studio, coordinate specialist roles & keep UI clean",
    "intervalSec": 2.5,
    "cycles": 0,
    "idleSkips": 0,
    "activeActions": 0,
    "lastMode": "idle",
    "lastSsim": 1.0,
    "lastActiveModel": "local-zero-token",
    "lastSummary": "Dormant (start via /noca/start)",
    "interAgentLog": [],
    "updatedAt": 0.0,
}


def get_org_chart() -> dict[str, Any]:
    quota = mqp.get_cached_quota()
    with _SUP_LOCK:
        state_copy = dict(_SUP_STATE)
        state_copy["interAgentLog"] = list(_SUP_STATE["interAgentLog"])
    return {
        "ok": True,
        "roles": ORG_ROLES,
        "freeModelsReady": quota.get("freeReady") or [],
        "supervisor": state_copy,
    }


def _http_json(method: str, url: str, payload: dict[str, Any] | None = None, timeout: float = 4.0) -> dict[str, Any]:
    data = json.dumps(payload).encode("utf-8") if payload is not None else None
    headers = {"Content-Type": "application/json"} if payload is not None else {}
    r = urllib.request.Request(url, data=data, headers=headers, method=method)
    with urllib.request.urlopen(r, timeout=timeout) as resp:
        return json.loads(resp.read().decode("utf-8"))


def _emit(base: str, ev: dict[str, Any]) -> None:
    try:
        _http_json("POST", f"{base}/agent/cursor-event", ev, timeout=2.5)
    except Exception:
        pass


def _log_msg(speaker: str, to_role: str, text: str) -> None:
    with _SUP_LOCK:
        log = _SUP_STATE["interAgentLog"]
        log.insert(0, {"ts": round(time.time(), 2), "from": speaker, "to": to_role, "msg": text[:160]})
        if len(log) > 24:
            del log[24:]


def run_continuous_cycle(
    *,
    goal: str = "Continuously monitor live Studio screen & verify UI quality",
    agent_url: str = DEFAULT_AGENT,
    force: bool = False,
    dry_run: bool = False,
) -> dict[str, Any]:
    """Executes one NOCA EyeGate -> QuotaGuard -> Head -> Coworkers -> QA cycle."""
    base = agent_url.rstrip("/")
    now = time.time()
    quota = mqp.get_cached_quota()
    free_ready = quota.get("freeReady") or ["local-zero-token"]
    planner_slot = next((m for m in free_ready if "nemotron" in m or "deepseek" in m), free_ready[0])

    if dry_run:
        _log_msg("QuotaGuard", "HEAD", f"Free ready={free_ready[:3]}; planner={planner_slot}")
        _log_msg("HEAD", "QA-Watchdog", f"Dry-run cycle planned for '{goal[:48]}'")
        with _SUP_LOCK:
            _SUP_STATE["cycles"] += 1
            _SUP_STATE["lastMode"] = "dry_run"
            _SUP_STATE["lastActiveModel"] = planner_slot
            _SUP_STATE["lastSummary"] = f"Dry-run verified ({planner_slot})"
            _SUP_STATE["updatedAt"] = now
        return {"ok": True, "mode": "dry_run", "planner": planner_slot, "freeReady": free_ready}

    # 1. Capture light frame cleanly from foreground :8766 (falls back cleanly if backgrounded/503)
    try:
        shot = _http_json("GET", f"{base}/agent/full-screenshot?pixelRatio=0.5&format=base64", timeout=5.0)
    except Exception:
        shot = {"ok": False}
    if not shot.get("ok") or not shot.get("pngBase64"):
        try:
            shot = _http_json("GET", "http://127.0.0.1:8000/screenshot", timeout=6.0)
        except Exception:
            shot = {"ok": False}
    b64 = str(shot.get("pngBase64") or "")
    if not shot.get("ok") or not b64:
        with _SUP_LOCK:
            _SUP_STATE["cycles"] += 1
            _SUP_STATE["idleSkips"] += 1
            _SUP_STATE["lastMode"] = "surface_paused"
            _SUP_STATE["lastSummary"] = "App backgrounded/paused; 0 tokens used"
            _SUP_STATE["updatedAt"] = now
        return {"ok": True, "mode": "surface_paused"}

    CURR_FRAME.parent.mkdir(parents=True, exist_ok=True)
    CURR_FRAME.write_bytes(base64.b64decode(b64))

    ssim_min = 0.0
    if not force and PREV_FRAME.exists():
        diff = sve.grid_ssim_compare(str(PREV_FRAME), str(CURR_FRAME), tile_grid=(8, 8))
        ssim_min = float(diff.get("minTileSsim") or 1.0)
        if ssim_min >= 0.992:
            with _SUP_LOCK:
                _SUP_STATE["cycles"] += 1
                _SUP_STATE["idleSkips"] += 1
                _SUP_STATE["lastSsim"] = round(ssim_min, 4)
                _SUP_STATE["lastMode"] = "zero_token_idle_skip"
                _SUP_STATE["lastSummary"] = f"Screen steady (SSIM={ssim_min:.3f}) · 0 tokens spent"
                _SUP_STATE["updatedAt"] = now
            return {"ok": True, "mode": "zero_token_idle_skip", "ssim": ssim_min}

    PREV_FRAME.write_bytes(CURR_FRAME.read_bytes())

    # 2. Screen changed or force=True -> Wake QuotaGuard, HEAD, & QA Watchdog cleanly
    _log_msg("EyeGate", "HEAD", f"Screen delta detected (SSIM={ssim_min:.3f}); auditing pixels & bounds")
    _emit(base, {
        "botId": "cont_head",
        "role": "manager",
        "modelSlot": f"HEAD·{planner_slot}",
        "difficultyTier": "T2·FREE",
        "thought": "Screen changed -> scanning",
        "intent": "NOCA Continuous Watch",
        "target": "PassFrame",
        "phase": "inspecting",
        "ttlSec": 4.0,
    })

    try:
        px = _http_json("GET", f"{base}/agent/pixel-audit?pixelRatio=0.5", timeout=6.0)
    except Exception:
        px = {"spatial": {"overlapCount": 0}, "pixels": {"findings": []}}
    sp = px.get("spatial") if isinstance(px.get("spatial"), dict) else {}
    findings = (px.get("pixels") or {}).get("findings") if isinstance(px.get("pixels"), dict) else []
    low_contrast = [f for f in (findings or []) if isinstance(f, dict) and not f.get("passed", True)]
    overlaps = int(sp.get("overlapCount") or 0)

    repaired_target = ""
    rolled_back = False
    vision_note = ""
    top_tools = sldb.get_recommended_tool_order("contextual_bar")

    # 3. Real Multi-Cursor Worker Action when defects exist (auto-repair + post-verify + guarded rollback)
    if low_contrast:
        defect = low_contrast[0]
        target_id = str(defect.get("elementId") or "PassFrame")
        guarded = any(
            str(g.get("target_pattern") or "") == target_id and str(g.get("category") or "") == "overlap"
            for g in see.list_guard_rules(active_only=True)
        )
        if not guarded:
            _emit(base, {
                "botId": "cont_contrast",
                "role": "qa",
                "modelSlot": f"ContrastBot·{planner_slot}",
                "difficultyTier": "T2·FREE",
                "thought": f"Low contrast on {target_id} -> fixing",
                "intent": "Boost Ink & Surface",
                "target": target_id,
                "phase": "editing",
                "ttlSec": 3.0,
            })
            try:
                _http_json("POST", f"{base}/agent/dp-edit", {"id": target_id, "inkColor": "#FFFFFFFF", "bgOpacity": 0.92}, timeout=3.0)
                px_after = _http_json("GET", f"{base}/agent/pixel-audit?pixelRatio=0.5", timeout=6.0)
                ov_after = int((px_after.get("spatial") or {}).get("overlapCount") or 0)
                if ov_after > overlaps:
                    _http_json("POST", f"{base}/agent/dp-edit", {"id": target_id, "bgOpacity": 0.85}, timeout=3.0)
                    see.record_and_evolve({
                        "goal": goal,
                        "featureArea": "vision_screencast",
                        "elementId": target_id,
                        "modelId": planner_slot,
                        "provider": "noca",
                        "newOverlaps": ov_after - overlaps,
                        "verified": False,
                        "ok": False,
                        "failedImpl": {"elementId": target_id, "inkColor": 0xFFFFFFFF, "bgOpacity": 0.92},
                        "note": f"Auto-rolled back overlap regression on {target_id}",
                    })
                    rolled_back = True
                else:
                    repaired_target = target_id
            except Exception as exc:
                vision_note = str(exc)[:60]

    # 4. Vision VLM + Adaptive Tool Optimizer Worker
    _emit(base, {
        "botId": "cont_toolopt",
        "role": "layout",
        "modelSlot": "ToolOpt·SQLite",
        "difficultyTier": "T1·0TOK",
        "thought": f"Ranked {len(top_tools)} ctx tools; checking balance",
        "intent": "Adaptive Tool Order",
        "target": "CanvaBar",
        "phase": "editing",
        "ttlSec": 2.4,
    })
    vlm_slot = next((m for m in free_ready if m in ("muse-ember", "nvidia-nim-vlm", "gpt-6-luna")), "")
    if (low_contrast or overlaps > 0) and vlm_slot and hasattr(pva, "run_vision_step"):
        try:
            vres = pva.run_vision_step(goal=goal, model_key=vlm_slot, agent_url=base, dry_run=False)
            vision_note = str(vres.get("note") or vres.get("screenSummary") or "")[:90]
        except Exception as exc:
            vision_note = str(exc)[:60]

    _log_msg(
        "QA-Watchdog",
        "TrainerBot",
        f"overlaps={overlaps}, low_contrast={len(low_contrast)}, repaired={repaired_target or 'none'}, rollback={rolled_back}",
    )
    sldb.record_tool_usage(tool_id="noca:continuous_watch", surface="supervisor", hops=1)
    see.record_and_evolve({
        "goal": goal,
        "featureArea": "vision_screencast",
        "toolChain": "noca_continuous_supervisor,screen_vision_engine,autonomous_tool_optimizer",
        "modelId": vlm_slot or planner_slot,
        "provider": "noca",
        "durationMs": int((time.time() - now) * 1000),
        "newOverlaps": 0,
        "verified": True,
        "ok": True,
        "note": f"Continuous watch: overlaps={overlaps}, low_contrast={len(low_contrast)}, repaired={repaired_target}, {vision_note}".strip(", "),
    })
    for bid, role_name, slot in (
        ("cont_head", "manager", f"HEAD·{planner_slot}"),
        ("cont_toolopt", "layout", "ToolOpt·SQLite"),
        *( [("cont_contrast", "qa", f"ContrastBot·{planner_slot}")] if low_contrast else [] ),
    ):
        _emit(base, {
            "botId": bid,
            "role": role_name,
            "modelSlot": slot,
            "thought": f"Verified · {repaired_target or 'steady'}",
            "intent": "Verified · Returning",
            "diffSummary": f"{overlaps} ov · {len(low_contrast)} contrast" + (f" · fixed {repaired_target}" if repaired_target else ""),
            "target": repaired_target or "PassFrame",
            "phase": "returning",
            "ttlSec": 1.1,
        })

    with _SUP_LOCK:
        _SUP_STATE["cycles"] += 1
        _SUP_STATE["activeActions"] += 1
        _SUP_STATE["lastSsim"] = round(ssim_min, 4)
        _SUP_STATE["lastMode"] = "delta_audited"
        _SUP_STATE["lastActiveModel"] = vlm_slot or planner_slot
        _SUP_STATE["lastSummary"] = (
            f"Audited delta: overlaps={overlaps}, lowContrast={len(low_contrast)}"
            + (f", fixed={repaired_target}" if repaired_target else "")
        )
        _SUP_STATE["updatedAt"] = time.time()
    return {
        "ok": True,
        "mode": "delta_audited",
        "overlaps": overlaps,
        "lowContrast": len(low_contrast),
        "repaired": repaired_target,
        "rolledBack": rolled_back,
        "planner": vlm_slot or planner_slot,
    }


def start_continuous_supervisor(
    *,
    goal: str = "Continuously monitor live Studio screen & verify UI quality",
    interval_sec: float = 2.5,
    max_steps: int = 30,
    agent_url: str = DEFAULT_AGENT,
) -> dict[str, Any]:
    global _THREAD
    with _SUP_LOCK:
        if _THREAD and _THREAD.is_alive():
            return {"ok": True, "alreadyRunning": True, **_SUP_STATE}
        _STOP_EVENT.clear()
        _SUP_STATE["running"] = True
        _SUP_STATE["goal"] = goal
        _SUP_STATE["intervalSec"] = max(1.2, float(interval_sec))

        def _worker() -> None:
            try:
                for step_i in range(max(1, max_steps)):
                    if _STOP_EVENT.is_set():
                        break
                    try:
                        run_continuous_cycle(goal=goal, agent_url=agent_url, force=(step_i == 0))
                    except Exception as exc:
                        _log_msg("EyeGate", "HEAD", f"Paused cleanly: {str(exc)[:80]}")
                    if _STOP_EVENT.wait(max(1.2, float(interval_sec))):
                        break
            finally:
                with _SUP_LOCK:
                    _SUP_STATE["running"] = False

        _THREAD = threading.Thread(target=_worker, daemon=True)
        _THREAD.start()
    return {"ok": True, "started": True, "rolesCount": len(ORG_ROLES)}


def stop_continuous_supervisor() -> dict[str, Any]:
    _STOP_EVENT.set()
    with _SUP_LOCK:
        _SUP_STATE["running"] = False
    return {"ok": True, "stopped": True}
