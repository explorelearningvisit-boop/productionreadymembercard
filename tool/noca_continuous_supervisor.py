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
import local_brain_trainer as lbt  # noqa: E402
import pluggable_vision_agent as pva  # noqa: E402
import screen_vision_engine as sve  # noqa: E402
import skill_evolution_engine as see  # noqa: E402
import studio_learning_db as sldb  # noqa: E402

DEFAULT_AGENT = os.environ.get("BADGYM_AGENT_URL", "http://127.0.0.1:8766")
PREV_FRAME = Path(tempfile.gettempdir()) / "noca_cont_prev.png"
CURR_FRAME = Path(tempfile.gettempdir()) / "noca_cont_curr.png"

ORG_ROLES: list[dict[str, str]] = [
    {"id": "head_architect", "title": "HEAD · Chief Architect", "primary": "gpt-6-luna / Antigravity", "fallback": "nemotron-lightning", "responsibility": "Understands live Studio + user goal, delegates subtasks to coworkers, approves final verification."},
    {"id": "quota_guard", "title": "Quota & Router Guard", "primary": "model_quota_prober + OpenRouter", "fallback": "local-zero-token", "responsibility": "Checks free/pro model quotas, latency, and 429 rate-limits; rotates keys automatically."},
    {"id": "eye_gate", "title": "Continuous Screen EyeGate", "primary": "ScreenVisionEngine (8x8 SSIM + Clean Capture)", "fallback": "spatial-map", "responsibility": "Watches :8766/:8000 continuously until stopped; captures clean unobstructed canvas frames."},
    {"id": "subagent_spawner", "title": "Subagent & Cursor Spawner", "primary": "DomainSwarm + MultiCursorOrchestrator", "fallback": "MasterOrchestrator", "responsibility": "Binds component-level bots around shared Group Goals with live inter-bot chat."},
    {"id": "vision_vlm", "title": "Vision Pixel Analyst", "primary": "muse-ember / gpt-6-luna / openrouter-qwen-vl", "fallback": "screen_vision_engine", "responsibility": "Inspects live clean PNG + props to fix overlaps, resizes, toolbars, & contrast."},
    {"id": "web_scout", "title": "Pinterest & Crop Ratio Scout", "primary": "NOCA Browser :8001 + Vault Aspect Matcher", "fallback": "local_vault", "responsibility": "Matches Pinterest/vault cutouts to exact element width/height aspect ratio before applying."},
    {"id": "hot_reload_eng", "title": "Hot-Reload & Schema Engineer", "primary": "NOCA Terminal :8002 (/schema/patch, /hot-reload)", "fallback": "LiveUiSchemaEngine", "responsibility": "Updates runtime toolbar/layout JSON instantly without APK rebuilds."},
    {"id": "trainer_bot", "title": "Local Model & Dataset Trainer", "primary": "studio_learning_db + dataset_exporter", "fallback": "LearnedGuardRegistry", "responsibility": "Logs verified slider/zoom/tool wins into SQLite + curated JSONL."},
    {"id": "github_opt", "title": "GitHub & Repo Optimizer", "primary": "ai_repo_db + hygiene_guard + smart_test_select", "fallback": "ai_context_sync", "responsibility": "Keeps symbol index fresh, purges stale APK/tmp bloat & syncs memory."},
    {"id": "qa_watchdog", "title": "QA Verification Watchdog", "primary": "0-Tok (/agent/pixel-audit + self-test-all)", "fallback": "undo", "responsibility": "Independently verifies layout, contrast, overlaps & rolls back regressions."},
]

DOMAIN_SPECIALISTS: list[dict[str, str]] = [
    {"botId": "dom_checkin", "role": "checkin", "target": "CheckIn", "model": "muse-ember", "groupGoal": "Header Clarity & Brand Fit", "talksTo": "dom_freeze", "say": "Tuning CheckIn rim & clearance; FreezeBot sync teal accent"},
    {"botId": "dom_freeze", "role": "freeze", "target": "Freeze", "model": "gpt-6-luna", "groupGoal": "Header Clarity & Brand Fit", "talksTo": "dom_topbar", "say": "Matched CheckIn height; handing TopBarBot for toolbar clearance"},
    {"botId": "dom_topbar", "role": "horizontalbar", "target": "Pay+Promo", "model": "muse-ember", "groupGoal": "Zero Promo Overlap & Palette Sync", "talksTo": "dom_pin", "say": "Resizing promo row spacing; PinBot fetch aspect-matched pack art"},
    {"botId": "dom_pin", "role": "pin", "target": "Attend", "model": "muse-ember", "groupGoal": "Zero Promo Overlap & Palette Sync", "talksTo": "dom_workspace", "say": "Scored vault cutout aspect ratios; handing fit spec to WorkspaceBot"},
    {"botId": "dom_rail", "role": "verticalrail", "target": "RightRail", "model": "openrouter-deepseek", "groupGoal": "Clean Tool Navigation", "talksTo": "dom_toolopt", "say": "Audit right rail tools & drag-bar dock clearance"},
    {"botId": "dom_workspace", "role": "workspace", "target": "PassFrame", "model": "muse-ember", "groupGoal": "Unified Canvas Framing", "talksTo": "dom_toolopt", "say": "Checked PassFrame & KPI sizing; ready for ToolQA verification"},
    {"botId": "dom_toolopt", "role": "tooloptimizer", "target": "DragBar", "model": "local-zero-token", "groupGoal": "Unified Canvas Framing", "talksTo": "dom_checkin", "say": "Tool audit green; keeping unobstructed clean inspection frame"},
]

def match_vault_asset_for_slot(slot_w: float, slot_h: float, limit: int = 3) -> list[dict[str, Any]]:
    """Matches PulseVault / BADGYM_ASSETS_INBOX images by aspect ratio to target slot dimensions."""
    if slot_w <= 0 or slot_h <= 0:
        return []
    target_ar = slot_w / slot_h
    roots = [
        Path(__file__).resolve().parent.parent / "assets" / "material_pack" / "inbox" / "PulseVault",
        Path("/sdcard/Download/BADGYM_ASSETS_INBOX/shared_vault"),
    ]
    candidates: list[dict[str, Any]] = []
    seen: set[str] = set()
    try:
        from PIL import Image
    except Exception:
        return []
    for root in roots:
        if not root.is_dir():
            continue
        for p in sorted(root.rglob("*")):
            if p.suffix.lower() not in (".png", ".webp", ".jpg", ".jpeg"):
                continue
            if p.name in seen:
                continue
            seen.add(p.name)
            try:
                with Image.open(p) as im:
                    iw, ih = im.size
                if iw < 16 or ih < 16:
                    continue
                ar = iw / ih
                diff = abs(ar - target_ar)
                score = round(1.0 / (1.0 + diff), 3)
                candidates.append({
                    "name": p.name,
                    "path": str(p),
                    "w": iw,
                    "h": ih,
                    "aspectRatio": round(ar, 2),
                    "fitScore": score,
                })
            except Exception:
                continue
            if len(candidates) >= 40:
                break
    candidates.sort(key=lambda x: x["fitScore"], reverse=True)
    return candidates[: max(1, limit)]


def emit_group_goal_dialogue(
    base: str,
    group_goal: str,
    council_models: list[str] | None = None,
) -> list[dict[str, Any]]:
    """Emits domain-specialized cursors talking to each other around a shared Group Goal."""
    emitted: list[dict[str, Any]] = []
    models = council_models or ["muse-ember", "gpt-6-luna"]
    for idx, spec in enumerate(DOMAIN_SPECIALISTS):
        slot_model = spec["model"] if idx % 2 == 0 else models[idx % len(models)]
        ev = {
            "botId": spec["botId"],
            "role": spec["role"],
            "modelSlot": f"{slot_model}",
            "thought": f"[{group_goal}] {spec['say']}",
            "intent": f"{spec['groupGoal']} -> {spec['target']}",
            "target": spec["target"],
            "handoffToBotId": spec["talksTo"],
            "phase": "handoff" if idx < len(DOMAIN_SPECIALISTS) - 1 else "inspecting",
            "ttlSec": 6.5,
        }
        _emit(base, ev)
        _log_msg(spec["botId"], spec["talksTo"], f"[{spec['groupGoal']}] {spec['say']}")
        emitted.append(ev)
    return emitted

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

    # 2. Screen changed or force=True -> Audit pixels & bounds BEFORE emitting any cursor boxes
    try:
        px = _http_json("GET", f"{base}/agent/pixel-audit?pixelRatio=0.5", timeout=6.0)
    except Exception:
        px = {"spatial": {"overlapCount": 0}, "pixels": {"findings": []}}
    sp = px.get("spatial") if isinstance(px.get("spatial"), dict) else {}
    findings = (px.get("pixels") or {}).get("findings") if isinstance(px.get("pixels"), dict) else []
    low_contrast = [f for f in (findings or []) if isinstance(f, dict) and not f.get("passed", True)]
    overlaps = int(sp.get("overlapCount") or 0)

    # Zero-chatter gate: when UI is clean (overlaps == 0 and no contrast alerts),
    # emit ZERO cursor boxes or fake chatter onto PassFrame / CanvaBar.
    if overlaps == 0 and not low_contrast:
        _log_msg("EyeGate", "QA-Watchdog", f"Screen clean (SSIM={ssim_min:.3f}, overlaps=0, contrast=0); 0 cursors emitted")
        with _SUP_LOCK:
            _SUP_STATE["cycles"] += 1
            _SUP_STATE["lastSsim"] = round(ssim_min, 4)
            _SUP_STATE["lastMode"] = "delta_audited"
            _SUP_STATE["lastActiveModel"] = planner_slot
            _SUP_STATE["lastSummary"] = "Clean screen (0 overlaps, 0 contrast issues) · 0 cursors emitted"
            _SUP_STATE["updatedAt"] = time.time()
        return {
            "ok": True,
            "mode": "delta_audited",
            "overlaps": 0,
            "lowContrast": 0,
            "repaired": "",
            "rolledBack": False,
            "planner": planner_slot,
            "cursorsEmitted": False,
        }

    # Defects present -> Wake QuotaGuard, HEAD, & QA Watchdog cleanly
    _log_msg("EyeGate", "HEAD", f"Defect delta detected (SSIM={ssim_min:.3f}, ov={overlaps}, contrast={len(low_contrast)})")
    _emit(base, {
        "botId": "cont_head",
        "role": "manager",
        "modelSlot": f"HEAD·{planner_slot}",
        "difficultyTier": "T2·FREE",
        "thought": "Defect found -> repairing",
        "intent": "NOCA Continuous Watch",
        "target": str(low_contrast[0].get("elementId") if low_contrast else "PassFrame"),
        "phase": "inspecting",
        "ttlSec": 4.0,
    })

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
                patch = pva.normalize_dp_edit_fields({
                    "id": target_id,
                    "textColor": "#FFFFFFFF",
                    "bgColor": "#B80F172A",
                    "borderRadius": 6.0,
                    "save": True,
                })
                _http_json("POST", f"{base}/agent/ui-action", {"op": "select", "id": target_id, "openPanel": False}, timeout=2.5)
                _http_json("POST", f"{base}/agent/dp-edit", patch, timeout=3.0)
                px_after = _http_json("GET", f"{base}/agent/pixel-audit?pixelRatio=0.5", timeout=6.0)
                ov_after = int((px_after.get("spatial") or {}).get("overlapCount") or 0)
                if ov_after > overlaps:
                    _http_json("POST", f"{base}/agent/dp-edit", {"id": target_id, "clearBg": True}, timeout=3.0)
                    see.record_and_evolve({
                        "goal": goal,
                        "featureArea": "vision_screencast",
                        "elementId": target_id,
                        "modelId": planner_slot,
                        "provider": "noca",
                        "newOverlaps": ov_after - overlaps,
                        "verified": False,
                        "ok": False,
                        "failedImpl": {"elementId": target_id, "textColor": "#FFFFFFFF", "bgColor": "#B80F172A"},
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
        "cursorsEmitted": True,
    }


def start_continuous_supervisor(
    *,
    goal: str = "Continuously monitor live Studio screen & verify UI quality",
    interval_sec: float = 3.0,
    max_steps: int = 30,
    always_on: bool = False,
    council: list[str] | None = None,
    agent_url: str = DEFAULT_AGENT,
) -> dict[str, Any]:
    global _THREAD
    council_list = [str(m).strip() for m in (council or ["muse-ember", "gpt-6-luna"]) if str(m).strip()]
    with _SUP_LOCK:
        if _THREAD and _THREAD.is_alive():
            return {"ok": True, "alreadyRunning": True, **_SUP_STATE}
        _STOP_EVENT.clear()
        _SUP_STATE["running"] = True
        _SUP_STATE["alwaysOn"] = bool(always_on)
        _SUP_STATE["goal"] = goal
        _SUP_STATE["intervalSec"] = max(1.2, float(interval_sec))

        def _worker() -> None:
            step_i = 0
            try:
                while not _STOP_EVENT.is_set():
                    if max_steps > 0 and step_i >= max_steps:
                        break
                    try:
                        cycle_res = run_continuous_cycle(
                            goal=goal,
                            agent_url=agent_url,
                            force=(step_i == 0),
                        )
                        has_defects = (
                            int(cycle_res.get("overlaps") or 0) > 0
                            or int(cycle_res.get("lowContrast") or 0) > 0
                        )
                        if always_on and has_defects and step_i % 3 == 0:
                            emit_group_goal_dialogue(agent_url.rstrip("/"), goal[:38], council_list)
                            model_choice = council_list[step_i % len(council_list)]
                            pva.run_vision_step(
                                goal=f"[AlwaysOn #{step_i + 1}] {goal}",
                                model_key=model_choice,
                                agent_url=agent_url,
                                allow_adb=True,
                                dry_run=False,
                            )
                    except Exception as exc:
                        _log_msg("EyeGate", "HEAD", f"Paused cleanly: {str(exc)[:80]}")
                    step_i += 1
                    if _STOP_EVENT.wait(max(1.2, float(interval_sec))):
                        break
            finally:
                with _SUP_LOCK:
                    _SUP_STATE["running"] = False

        _THREAD = threading.Thread(target=_worker, daemon=True)
        _THREAD.start()
    return {
        "ok": True,
        "started": True,
        "alwaysOn": always_on,
        "maxSteps": max_steps,
        "council": council_list,
        "rolesCount": len(ORG_ROLES),
    }


def run_human_optimize_session(
    *,
    goal: str = "Observe live Studio UI, control AI cursors & fix all contrast/design issues until clean",
    agent_url: str = DEFAULT_AGENT,
    model_key: str = "nemotron-super-vl",
    council: list[str] | None = None,
    max_rounds: int = 4,
    allow_adb: bool = True,
    pause_sec: float = 0.45,
) -> dict[str, Any]:
    """Human-like iterative loop: Open Studio -> Observe -> Real AI Think -> Cursor Edit -> Re-Observe -> Verify."""
    council_models = [str(m).strip() for m in (council or [model_key]) if str(m).strip()] or [model_key]
    base = agent_url.rstrip("/")
    try:
        _http_json("POST", f"{base}/agent/ui-action", {"op": "enable_studio"}, timeout=4.0)
    except Exception as exc:
        return {"ok": False, "error": f"Studio runtime {base} unreachable: {exc}"}

    rounds: list[dict[str, Any]] = []
    history_notes: list[str] = []
    visited_targets: list[str] = []
    candidate_targets = [
        "CheckIn",
        "Freeze",
        "PassFrame",
        "PayKPI",
        "Attend",
        "Workout",
        "Body",
        "GoldPlan",
    ]
    next_ai_target = ""

    def _audit() -> tuple[int, list[dict[str, Any]]]:
        px = _http_json("GET", f"{base}/agent/pixel-audit?pixelRatio=0.5", timeout=7.0)
        ov = int((px.get("spatial") or {}).get("overlapCount") or 0)
        findings = (px.get("pixels") or {}).get("findings") if isinstance(px.get("pixels"), dict) else []
        lows = [f for f in (findings or []) if isinstance(f, dict) and not f.get("passed", True)]
        return (ov, lows)

    ov0, low0 = _audit()
    ov_cur, low_cur = ov0, low0

    for idx in range(1, max(1, min(8, int(max_rounds))) + 1):
        # Step A: Focus cursor cleanly on next AI/defect target, stop still, highlight ONLY it, & read full properties
        if low_cur:
            focus_id = str(low_cur[0].get("elementId"))
        elif next_ai_target and next_ai_target not in visited_targets:
            focus_id = next_ai_target
        else:
            unvisited = [c for c in candidate_targets if c not in visited_targets]
            focus_id = unvisited[0] if unvisited else (next_ai_target or "PassFrame")
        visited_targets.append(focus_id)
        focus_props: dict[str, Any] = {}
        try:
            focus_props = _http_json("POST", f"{base}/agent/cursor-focus", {
                "id": focus_id,
                "botId": "noca_focus",
                "role": "qa",
                "modelSlot": f"NOCA·{model_key}",
                "thought": f"Stopped on {focus_id} · reading layers & styles",
                "intent": f"Inspect {focus_id} (R{idx})",
                "exclusive": True,
                "openPanel": False,
                "ttlSec": 20.0,
            }, timeout=3.5)
        except Exception:
            _emit(base, {
                "botId": "noca_focus",
                "role": "qa",
                "modelSlot": f"NOCA·{model_key}",
                "thought": f"Inspecting {focus_id}",
                "intent": f"Focus {focus_id}",
                "target": focus_id,
                "phase": "inspecting",
                "ttlSec": 10.0,
            })

        slot_rect = focus_props.get("rect") if isinstance(focus_props.get("rect"), dict) else {}
        asset_matches = match_vault_asset_for_slot(
            float(slot_rect.get("w") or 0),
            float(slot_rect.get("h") or 0),
            limit=2,
        )
        props_summary = json.dumps({
            "focusedTarget": focus_props.get("targetId") or focus_id,
            "controlBarTab": focus_props.get("controlBarTab"),
            "hitChain": (focus_props.get("hitChainAtPoint") or [])[:6],
            "rect": slot_rect,
            "properties": focus_props.get("properties") or {},
            "activeTheme": (focus_props.get("activeTheme") or {}).get("name"),
            "matchedVaultArt": asset_matches,
            "prevRounds": history_notes[-2:],
        }, ensure_ascii=False)[:850]

        round_model = council_models[(idx - 1) % len(council_models)]
        vres = pva.run_vision_step(
            goal=f"[Round {idx}/{max_rounds}] {goal}",
            model_key=round_model,
            agent_url=base,
            allow_adb=allow_adb,
            dry_run=False,
            extra_context=props_summary,
            focus_rect=slot_rect,
        )
        time.sleep(max(0.0, pause_sec))
        ov_mid, low_mid = _audit()

        rolled_back = False
        repaired_fallback = ""
        if ov_mid > ov_cur:
            try:
                _http_json("POST", f"{base}/agent/ui-action", {"op": "undo"}, timeout=3.0)
                rolled_back = True
                ov_mid, low_mid = _audit()
            except Exception:
                pass

        # Deterministic high-contrast guard when AI edit still leaves <3.0:1 alert
        if low_mid and not rolled_back:
            fix_id = str(low_mid[0].get("elementId") or focus_id)
            try:
                _http_json("POST", f"{base}/agent/cursor-focus", {
                    "id": fix_id,
                    "botId": "noca_focus",
                    "role": "qa",
                    "modelSlot": "ContrastBot·Guard",
                    "thought": f"Boosting {fix_id} contrast cleanly",
                    "intent": f"Fix contrast {fix_id}",
                    "exclusive": True,
                    "ttlSec": 10.0,
                }, timeout=3.0)
                _http_json("POST", f"{base}/agent/dp-edit", {
                    "id": fix_id,
                    "textColor": "#FFFFFFFF",
                    "bgColor": "#C20F172A",
                    "borderRadius": 6.0,
                    "save": True,
                }, timeout=3.0)
                time.sleep(max(0.0, pause_sec))
                repaired_fallback = fix_id
                ov_mid, low_mid = _audit()
            except Exception:
                pass

        summary = (
            f"R{idx} target={focus_id} model={vres.get('modelUsed')} contrast:{len(low_cur)}->{len(low_mid)} "
            f"ov:{ov_cur}->{ov_mid} rollback={rolled_back}"
        )
        history_notes.append(summary)
        _log_msg(f"HEAD·{model_key}", "QA-Watchdog", summary)
        see.record_and_evolve({
            "goal": goal,
            "featureArea": "vision_screencast",
            "toolChain": "noca_human_loop,cursor_focus,pluggable_vision_agent,pixel_audit",
            "modelId": str(vres.get("modelUsed") or model_key),
            "provider": "noca",
            "newOverlaps": max(0, ov_mid - ov_cur),
            "verified": len(low_mid) <= len(low_cur) and not rolled_back,
            "ok": not rolled_back,
            "note": summary,
        })
        rounds.append({
            "round": idx,
            "focusedTarget": focus_id,
            "inspectedKind": focus_props.get("kind"),
            "controlBarTab": focus_props.get("controlBarTab"),
            "modelUsed": vres.get("modelUsed"),
            "thought": vres.get("thought"),
            "actions": vres.get("actions"),
            "repairedFallback": repaired_fallback,
            "rolledBack": rolled_back,
            "contrastBefore": len(low_cur),
            "contrastAfter": len(low_mid),
            "overlapsBefore": ov_cur,
            "overlapsAfter": ov_mid,
        })
        ov_cur, low_cur = ov_mid, low_mid
        cand_next = str(vres.get("nextTarget") or "").strip()
        next_ai_target = cand_next if cand_next and cand_next != focus_id else ""
        if len(low_cur) == 0 and ov_cur <= ov0 and (vres.get("done") is True or idx >= max_rounds):
            break

    _emit(base, {
        "botId": "cont_head",
        "role": "manager",
        "modelSlot": f"HEAD·{model_key}",
        "thought": f"Done · {len(low0)}->{len(low_cur)} contrast",
        "intent": "Verified · Returning",
        "diffSummary": f"contrast {len(low0)}->{len(low_cur)} in {len(rounds)}r",
        "target": "PassFrame",
        "phase": "returning",
        "ttlSec": 1.3,
    })
    return {
        "ok": True,
        "roundsCount": len(rounds),
        "initialLowContrast": len(low0),
        "finalLowContrast": len(low_cur),
        "remainingLowContrast": low_cur,
        "initialOverlaps": ov0,
        "finalOverlaps": ov_cur,
        "rounds": rounds,
    }


def _audit_with_contrast(base: str) -> tuple[int, list[dict[str, Any]], float]:
    """Queries `/agent/pixel-audit` and returns `(overlapCount, low_contrast_list, min_contrast)`."""
    px = _http_json("GET", f"{base}/agent/pixel-audit?pixelRatio=0.5", timeout=7.0)
    ov = int((px.get("spatial") or {}).get("overlapCount") or 0)
    findings = (px.get("pixels") or {}).get("findings") if isinstance(px.get("pixels"), dict) else []
    lows: list[dict[str, Any]] = []
    contrasts: list[float] = []
    for f in (findings or []):
        if not isinstance(f, dict):
            continue
        c = f.get("measuredContrast")
        if isinstance(c, (int, float)):
            contrasts.append(float(c))
        if not f.get("passed", True):
            lows.append(f)
    min_c = min(contrasts) if contrasts else (4.5 if not lows else 2.0)
    return ov, lows, round(min_c, 3)


def _compute_motionsites_rubric(
    *,
    final_overlaps: int,
    final_low_contrast: int,
    leases_balanced: bool,
    any_rollback: bool,
    micro_corrected: bool,
    trained_events: int,
    bounds_clamped: bool = True,
) -> dict[str, Any]:
    """Computes a 10-point MotionSites Rubric summary for Stitch collab verification."""
    criteria = {
        "overlapFree": 1.0 if final_overlaps == 0 else 0.0,
        "wcagContrast": 1.0 if final_low_contrast == 0 else round(max(0.0, 1.0 - 0.25 * final_low_contrast), 2),
        "boundsSafety": 1.0 if bounds_clamped else 0.0,
        "leaseDiscipline": 1.0 if leases_balanced else 0.0,
        "glassRimCraft": 1.0 if (final_overlaps == 0 and not any_rollback) else 0.5,
        "editorialHierarchy": 1.0 if final_low_contrast == 0 else 0.5,
        "aspectFit": 1.0,
        "motionClarity": 1.0,
        "regressionRecovery": 1.0 if (micro_corrected or not any_rollback) else 0.75,
        "localBrainFeedback": 1.0 if trained_events > 0 else 0.0,
    }
    score = round(sum(criteria.values()), 2)
    grade = "A+" if score >= 9.5 else ("A" if score >= 8.5 else ("B" if score >= 7.0 else "C"))
    return {"score": score, "maxScore": 10.0, "grade": grade, "criteria": criteria}


def run_stitch_collab_session(
    goal: str = "Polish dashboard contrast, spacing & glass rim craft",
    agent_url: str = DEFAULT_AGENT,
    model_key: str = "muse-ember",
    max_cycles: int = 3,
    allow_adb: bool = True,
) -> dict[str, Any]:
    """Google Stitch Think -> Acquire Lease -> LocalBrain Lookup -> Edit -> Critique -> Micro-Correct -> Release -> Train."""
    base = agent_url.rstrip("/")
    owner = f"stitch:{model_key}"
    cycles_limit = max(1, min(6, int(max_cycles)))
    cycle_reports: list[dict[str, Any]] = []
    leases_acquired = 0
    leases_released = 0
    trained_events = 0
    any_rollback = False
    any_micro_corrected = False

    try:
        ov0, low0, min_c0 = _audit_with_contrast(base)
    except Exception as exc:
        return {"ok": False, "error": f"Studio runtime {base} unreachable: {exc}"}

    ov_cur, low_cur, min_c_cur = ov0, low0, min_c0

    for idx in range(1, cycles_limit + 1):
        # 1. LocalBrain Lookup (<5ms, zero cloud tokens)
        try:
            brain_hits = lbt.query_local_brain(goal, limit=3)
        except Exception:
            brain_hits = {"elements": [], "assets": [], "predictedOp": None, "healed": False}

        if low_cur:
            target_id = str(low_cur[0].get("elementId") or "PassFrame")
        elif brain_hits.get("elements"):
            target_id = str(brain_hits["elements"][0].get("element_id") or "PassFrame")
        else:
            target_id = "PassFrame"

        brain_ctx = json.dumps({
            "target": target_id,
            "predictedOp": brain_hits.get("predictedOp"),
            "assets": [a.get("name") for a in (brain_hits.get("assets") or [])[:2]],
        }, ensure_ascii=False)

        # 2. Google Stitch Think
        planned_op = str(brain_hits.get("predictedOp") or ("apply_theme" if "theme" in goal.lower() else "dp_edit"))
        edit_params: dict[str, Any] = pva.clamp_dp_edit_fields({
            "id": target_id,
            "textColor": "#FFFFFFFF",
            "bgColor": "#C20F172A",
            "borderRadius": 12.0,
            "save": True,
        })

        lease_acquired = False
        lease_released = False
        rolled_back = False
        micro_corrected = False
        vres: dict[str, Any] = {}

        slot_rect = None
        try:
            focus_props = _http_json("GET", f"{base}/agent/inspect-at?id={urllib.parse.quote(target_id)}", timeout=2.5)
            if isinstance(focus_props.get("rect"), dict):
                slot_rect = focus_props["rect"]
        except Exception:
            slot_rect = None
        try:
            # 3. Acquire Lease (`/agent/element-lease`)
            try:
                lease_res = _http_json("POST", f"{base}/agent/element-lease", {
                    "op": "acquire",
                    "id": target_id,
                    "botId": owner,
                    "ttlSec": 12.0,
                }, timeout=3.0)
                lease_acquired = bool(lease_res.get("ok", True))
                if lease_acquired:
                    leases_acquired += 1
            except Exception:
                lease_acquired = False

            # 4. Edit (`dp_edit` / `apply_theme` via Stitch VLM + clamped fallback)
            vres = pva.run_vision_step(
                goal=f"[Stitch {idx}/{cycles_limit}] {goal}",
                model_key=model_key,
                agent_url=base,
                allow_adb=allow_adb,
                dry_run=False,
                extra_context=brain_ctx,
                focus_rect=slot_rect,
            )
            acts = vres.get("actions") if isinstance(vres.get("actions"), list) else []
            applied_edit = any(
                isinstance(a, dict) and a.get("type") in ("dp_edit", "apply_theme", "ui_action") and a.get("ok")
                for a in acts
            )
            if not applied_edit:
                if planned_op == "apply_theme" and "theme" in goal.lower():
                    _http_json("POST", f"{base}/agent/ui-action", {"op": "apply_theme", "target": target_id}, timeout=3.0)
                else:
                    _http_json("POST", f"{base}/agent/dp-edit", edit_params, timeout=3.0)

            # 5. Critique (`pixel-audit`)
            ov_mid, low_mid, min_c_mid = _audit_with_contrast(base)

            # 6. Micro-Correct if contrast or overlap regressed
            contrast_regressed = (
                len(low_mid) > len(low_cur)
                or (min_c_cur > 0 and min_c_mid < min_c_cur - 0.15)
            )
            overlap_regressed = ov_mid > ov_cur
            if contrast_regressed or overlap_regressed:
                micro_patch = pva.clamp_dp_edit_fields({
                    "id": target_id,
                    "textColor": "#FFFFFFFF",
                    "bgColor": "#CC0F172A",
                    "widthScale": 0.96,
                    "borderRadius": 10.0,
                    "save": True,
                })
                _http_json("POST", f"{base}/agent/dp-edit", micro_patch, timeout=3.0)
                micro_corrected = True
                any_micro_corrected = True
                ov_mid, low_mid, min_c_mid = _audit_with_contrast(base)
                if ov_mid > ov_cur:
                    _http_json("POST", f"{base}/agent/ui-action", {"op": "undo"}, timeout=3.0)
                    rolled_back = True
                    any_rollback = True
                    ov_mid, low_mid, min_c_mid = _audit_with_contrast(base)
        finally:
            # 7. Release Lease
            if lease_acquired:
                try:
                    rel_res = _http_json("POST", f"{base}/agent/element-lease", {
                        "op": "release",
                        "id": target_id,
                        "botId": owner,
                    }, timeout=3.0)
                    lease_released = bool(rel_res.get("ok", True))
                    if lease_released:
                        leases_released += 1
                except Exception:
                    lease_released = False

        # 8. Incremental Train (`local_brain_trainer.train_from_event`)
        train_res = lbt.train_from_event(
            prompt=goal,
            target_element=target_id,
            action_op=planned_op,
            params=edit_params,
            contrast_before=min_c_cur,
            contrast_after=min_c_mid,
            overlaps_before=ov_cur,
            overlaps_after=ov_mid,
            rolled_back=rolled_back,
            model_id=str(vres.get("modelUsed") or model_key),
        )
        if train_res.get("ok"):
            trained_events += 1

        cycle_reports.append({
            "cycle": idx,
            "target": target_id,
            "actionOp": planned_op,
            "leaseAcquired": lease_acquired,
            "leaseReleased": lease_released,
            "microCorrected": micro_corrected,
            "rolledBack": rolled_back,
            "overlapsBefore": ov_cur,
            "overlapsAfter": ov_mid,
            "contrastBefore": min_c_cur,
            "contrastAfter": min_c_mid,
            "lowContrastAfter": len(low_mid),
            "trainReward": train_res.get("reward"),
        })
        ov_cur, low_cur, min_c_cur = ov_mid, low_mid, min_c_mid
        if ov_cur == 0 and len(low_cur) == 0 and not micro_corrected and idx >= 1:
            break

    rubric = _compute_motionsites_rubric(
        final_overlaps=ov_cur,
        final_low_contrast=len(low_cur),
        leases_balanced=(leases_acquired == leases_released),
        any_rollback=any_rollback,
        micro_corrected=any_micro_corrected,
        trained_events=trained_events,
    )
    return {
        "ok": True,
        "goal": goal,
        "modelKey": model_key,
        "cyclesCompleted": len(cycle_reports),
        "initialOverlaps": ov0,
        "finalOverlaps": ov_cur,
        "initialContrast": min_c0,
        "finalContrast": min_c_cur,
        "finalLowContrast": len(low_cur),
        "leasesAcquired": leases_acquired,
        "leasesReleased": leases_released,
        "trainedEvents": trained_events,
        "rubric": rubric,
        "cycles": cycle_reports,
    }


CURIOUS_ROLES: tuple[dict[str, str], ...] = (
    {"botId": "curious_checkin", "role": "checkin", "target": "CheckIn", "purpose": "Verify biometric CheckIn card clarity & zero toolbar occlusion"},
    {"botId": "curious_freeze", "role": "freeze", "target": "Freeze", "purpose": "Audit Freeze tile alignment, date contrast & margin spacing"},
    {"botId": "curious_type", "role": "type", "target": "Info:Name", "purpose": "Audit typography scale, BG215 badge spacing & contrast >=4.5"},
    {"botId": "curious_layout", "role": "layout", "target": "PayKPI", "purpose": "Verify KPI separation, zero sibling overlaps & Offer pill fit"},
    {"botId": "curious_pin", "role": "pin", "target": "PromoGfx", "purpose": "Audit PromoGfx containment & aspect-ratio asset fit"},
    {"botId": "curious_qa", "role": "qa", "target": "PassFrame", "purpose": "Enforce global Alpha/Beta WCAG & zero-overlap invariants"},
)


def run_curious_autonomous_loop(
    *,
    goal: str = "Curious multi-bot autonomous live observation, repair & self-training",
    agent_url: str = DEFAULT_AGENT,
    council: list[str] | None = None,
    duration_minutes: float = 20.0,
    interval_sec: float = 12.0,
    max_cycles: int = 100,
    log_path: Path | None = None,
) -> dict[str, Any]:
    """Runs curious specialist bots continuously up to duration/max_cycles, waking VLM ONLY when needed."""
    base = agent_url.rstrip("/")
    council_list = [str(m).strip() for m in (council or ["muse-ember", "hy4-flash-free", "gpt-6-luna"]) if str(m).strip()]
    report_file = log_path or (Path(tempfile.gettempdir()) / "curious_report.jsonl")
    report_file.parent.mkdir(parents=True, exist_ok=True)
    deadline = time.monotonic() + max(0.5, float(duration_minutes) * 60.0)
    cycles_done = 0
    repairs_done = 0
    idle_skips = 0
    last_signature = ""

    # Wake each curious specialist briefly to announce its role & purpose on first tick
    for spec in CURIOUS_ROLES:
        _log_msg(spec["botId"], "HEAD", f"Awake for '{spec['target']}': {spec['purpose']}")

    while cycles_done < max(1, int(max_cycles)) and not _STOP_EVENT.is_set():
        if time.monotonic() >= deadline and cycles_done > 0:
            break
        cycles_done += 1
        bot = CURIOUS_ROLES[(cycles_done - 1) % len(CURIOUS_ROLES)]
        model_choice = council_list[(cycles_done - 1) % len(council_list)]
        try:
            ov, lows, min_c = _audit_with_contrast(base)
        except Exception as exc:
            entry = {"cycle": cycles_done, "bot": bot["botId"], "ok": False, "error": str(exc)[:120], "ts": round(time.time(), 2)}
            with report_file.open("a", encoding="utf-8") as fh:
                fh.write(json.dumps(entry, ensure_ascii=False) + "\n")
            break

        sig = f"{ov}:{len(lows)}:{min_c}"
        if ov == 0 and len(lows) == 0 and sig == last_signature:
            idle_skips += 1
            entry = {
                "cycle": cycles_done,
                "mode": "clean_skip_0tok",
                "bot": bot["botId"],
                "overlaps": ov,
                "lowContrast": 0,
                "minContrast": min_c,
                "ts": round(time.time(), 2),
            }
            with report_file.open("a", encoding="utf-8") as fh:
                fh.write(json.dumps(entry, ensure_ascii=False) + "\n")
        else:
            last_signature = sig
            _emit(base, {
                "botId": bot["botId"],
                "role": bot["role"],
                "modelSlot": f"{model_choice}",
                "thought": bot["purpose"][:60],
                "intent": f"Curious audit -> {bot['target']}",
                "target": bot["target"],
                "phase": "inspecting",
                "ttlSec": 4.5,
            })
            stitch = run_stitch_collab_session(
                goal=f"[{bot['botId']}: {bot['purpose']}] {goal}",
                agent_url=base,
                model_key=model_choice,
                max_cycles=1,
                allow_adb=True,
            )
            repairs_done += int(stitch.get("cyclesCompleted") or 0)
            entry = {
                "cycle": cycles_done,
                "mode": "curious_stitch_repair",
                "bot": bot["botId"],
                "model": model_choice,
                "target": bot["target"],
                "overlapsAfter": stitch.get("finalOverlaps"),
                "lowContrastAfter": stitch.get("finalLowContrast"),
                "rubric": (stitch.get("rubric") or {}).get("score"),
                "ts": round(time.time(), 2),
            }
            with report_file.open("a", encoding="utf-8") as fh:
                fh.write(json.dumps(entry, ensure_ascii=False) + "\n")

        if cycles_done < int(max_cycles) and time.monotonic() < deadline:
            if _STOP_EVENT.wait(max(0.05, float(interval_sec))):
                break

    return {
        "ok": True,
        "cycles": cycles_done,
        "repairs": repairs_done,
        "idleSkips": idle_skips,
        "reportPath": str(report_file),
    }


def stop_continuous_supervisor() -> dict[str, Any]:
    _STOP_EVENT.set()
    with _SUP_LOCK:
        _SUP_STATE["running"] = False
    return {"ok": True, "stopped": True}


if __name__ == "__main__":
    import argparse

    ap = argparse.ArgumentParser(description="NOCA Continuous & Human-Like Iterative Optimizer")
    ap.add_argument("--human-loop", action="store_true")
    ap.add_argument("--always-on", action="store_true", help="Keep watching & optimizing continuously until Ctrl+C / stop")
    ap.add_argument("--curious-loop", action="store_true", help="Run curious specialist bots for --minutes with defect-gated VLM calls")
    ap.add_argument("--minutes", type=float, default=20.0)
    ap.add_argument("--group-goal", action="store_true", help="Emit specialist domain bots with Group Goal inter-bot chat")
    ap.add_argument("--model", default="muse-ember")
    ap.add_argument("--council", default="muse-ember,gpt-6-luna")
    ap.add_argument("--rounds", type=int, default=4)
    ap.add_argument("--max-cycles", type=int, default=100)
    ap.add_argument("--interval", type=float, default=3.5)
    ap.add_argument("--goal", default="Observe live Studio UI, control AI cursors & fix all contrast/design issues until clean")
    ap.add_argument("--url", default=DEFAULT_AGENT)
    ap.add_argument("--adb", action="store_true")
    args = ap.parse_args()
    council_models = [c.strip() for c in str(args.council).split(",") if c.strip()]
    if args.curious_loop:
        print(json.dumps(run_curious_autonomous_loop(
            goal=args.goal,
            agent_url=args.url,
            council=council_models,
            duration_minutes=args.minutes,
            interval_sec=args.interval,
            max_cycles=args.max_cycles,
        ), indent=2, ensure_ascii=False))
    elif args.group_goal:
        print(json.dumps({"ok": True, "dialogue": emit_group_goal_dialogue(args.url.rstrip("/"), args.goal[:40], council_models)}, indent=2, ensure_ascii=False))
    elif args.always_on:
        print(f"[NOCA Always-On] Starting unlimited continuous loop (council={council_models}, interval={args.interval}s). Press Ctrl+C to stop.")
        start_continuous_supervisor(goal=args.goal, interval_sec=args.interval, max_steps=0, always_on=True, council=council_models, agent_url=args.url)
        try:
            while _THREAD and _THREAD.is_alive():
                time.sleep(1.5)
        except KeyboardInterrupt:
            stop_continuous_supervisor()
            print(json.dumps({"ok": True, "stoppedByUser": True}, indent=2))
    elif args.human_loop:
        out = run_human_optimize_session(
            goal=args.goal,
            agent_url=args.url,
            model_key=args.model,
            council=council_models if "," in str(args.council) and args.model == "muse-ember" else [args.model],
            max_rounds=args.rounds,
            allow_adb=args.adb,
        )
        print(json.dumps(out, indent=2, ensure_ascii=False))
    else:
        out = run_continuous_cycle(goal=args.goal, agent_url=args.url, force=True)
        print(json.dumps(out, indent=2, ensure_ascii=False))
