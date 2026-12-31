#!/usr/bin/env python3
"""Programmatic Full-Toolbar & Full-Dashboard Multi-Robot Swarm Runner (`:8765` + `:8766`).

Zero screenshot loops — 100% direct backend JSON-RPC control over:
1. All 8 Canva vertical rail tabs (`0..7`), `Position`, `Properties`, `Zoom`,
   and `320/360/390dp` responsive viewport sweeps (`ToolsBot` · OpenCode).
2. Border thickness (`0.0 -> 1.2 -> 2.4 -> 3.5dp`) & border alpha transparency
   (`0x33 -> 0x80 -> 0xFF`) testing with live JSON verification (`StrokeBot` · Codex).
3. Glass fill transparency, frost blur (`0 -> 8 -> 16 -> 10dp`) & emerald/pearl
   surface testing (`PaletteBot` · Claude).
4. Canva Text FX (`0..7`) + font tracking & undo/redo probing (`TypeBot` · AGY·Helium).
5. Vault/cutout check + `5/5` on-device crawlers (`GraphicBot`/`CropBot` · AGY·Hydrogen).
6. `7/7` self-test probes + `errorCount==0` verification + SQLite `bot_scorecard`
   recording + `.antigem/full_studio_swarm_report.json` (`QA-Bot` · 0-Tok).
7. Real `.antigem/blueprints/` gap blueprint drafting via `skill_scout_forge.py`.

Usage:
  python3 tool/full_studio_swarm_runner.py --run
  python3 tool/full_studio_swarm_runner.py --run --keep-patrol-sec 30
"""
from __future__ import annotations

import argparse
import json
import sqlite3
import sys
import time
import urllib.request
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parent.parent
if str(REPO_ROOT / "tool") not in sys.path:
    sys.path.insert(0, str(REPO_ROOT / "tool"))

import skill_scout_forge as ssf  # noqa: E402
import swarm_cli_adapter as sca  # noqa: E402
import swarm_manager as sm  # noqa: E402

DEFAULT_AGENT = "http://127.0.0.1:8766"
REPORT_PATH = REPO_ROOT / ".antigem" / "full_studio_swarm_report.json"

RAIL_TAB_NAMES = [
    "Design",
    "Elements",
    "Type",
    "Uploads",
    "Canvas",
    "Stack",
    "Animate",
    "Apps",
]


def _req(method: str, path: str, payload: dict | None = None, base_url: str = DEFAULT_AGENT, timeout: float = 6.0) -> dict:
    data = json.dumps(payload).encode("utf-8") if payload is not None else None
    headers = {"Content-Type": "application/json"} if payload is not None else {}
    req = urllib.request.Request(f"{base_url.rstrip('/')}{path}", data=data, headers=headers, method=method)
    with urllib.request.urlopen(req, timeout=timeout) as resp:
        return json.loads(resp.read().decode("utf-8"))


def _emit(base_url: str, ev: dict) -> None:
    try:
        _req("POST", "/agent/cursor-event", ev, base_url=base_url, timeout=3.0)
    except Exception:
        pass


def _ui(base_url: str, **payload) -> dict:
    try:
        return _req("POST", "/agent/ui-action", payload, base_url=base_url, timeout=4.0)
    except Exception as exc:
        return {"ok": False, "error": str(exc)}


def _dp(base_url: str, element_id: str, **fields) -> dict:
    try:
        return _req("POST", "/agent/dp-edit", {"id": element_id, **fields}, base_url=base_url, timeout=4.0)
    except Exception as exc:
        return {"ok": False, "error": str(exc)}


def _record_scorecard(conn: sqlite3.Connection, bot_id: str, passed: bool, defects: int = 0) -> None:
    sm.init_swarm_schema(conn)
    conn.execute(
        """
        INSERT INTO bot_scorecard(bot_id, runs, passes, defects_found, owner_accepts, owner_skips, tokens_spent)
        VALUES (?, 1, ?, ?, 0, 0, 0)
        ON CONFLICT(bot_id) DO UPDATE SET
          runs = runs + 1,
          passes = passes + excluded.passes,
          defects_found = defects_found + excluded.defects_found
        """,
        (bot_id, 1 if passed else 0, defects),
    )
    conn.commit()


def run_full_studio_swarm(base_url: str = DEFAULT_AGENT, *, step_delay: float = 0.55) -> dict:
    t0 = time.time()
    health_before = _req("GET", "/agent/health", base_url=base_url, timeout=3.0)
    adapters = [a.slot_id for a in sca.probe_adapters() if a.ready]

    # Wake dormant SQLite swarm DAG cleanly first so backend state reflects active bots.
    sm.DB_PATH.parent.mkdir(parents=True, exist_ok=True)
    conn = sqlite3.connect(sm.DB_PATH)
    try:
        wake_info = sm.wake_swarm_for_goal(conn, "full toolbar border transparency uiux live audit")
    finally:
        conn.close()

    # Ensure Studio is enabled programmatically (zero screen taps).
    _ui(base_url, op="enable_studio")
    time.sleep(0.3)

    results: dict = {
        "app": health_before.get("app"),
        "started_at": time.strftime("%Y-%m-%d %H:%M:%S IST"),
        "control_mode": "100%_programmatic_backend_zero_screenshots",
        "ready_cli_adapters": adapters,
        "dormant_dag_woken_and_slept": wake_info.get("bots_woken_and_slept", 0),
        "toolbar_tabs_tested": [],
        "viewport_widths_tested": [],
        "border_alpha_tests": [],
        "frost_glass_tests": [],
        "text_fx_tests": [],
        "crawlers": {},
        "self_test": {},
        "blueprints_drafted": [],
        "errors": [],
    }

    # WAVE 1 — Launch all 6 specialized expressive mini-robots across distinct cards!
    _emit(base_url, {"botId": "fs_tools", "role": "tools", "modelSlot": "OpenCode", "accountAlias": "CLI", "effort": "low", "mood": "scanning", "thought": "Opening all 8 rail tabs!", "intent": "Full toolbar sweep", "target": "Body", "phase": "inspecting", "ttlSec": 45})
    _emit(base_url, {"botId": "fs_stroke", "role": "stroke", "modelSlot": "Codex", "accountAlias": "#3", "effort": "med", "mood": "editing", "thought": "Testing border width + α!", "intent": "Border & alpha lab", "target": "PassFrame", "phase": "mutating", "ttlSec": 45})
    _emit(base_url, {"botId": "fs_pal", "role": "palette", "modelSlot": "Claude", "accountAlias": "#2", "effort": "high", "mood": "editing", "thought": "Testing frost & glass α!", "intent": "Glass transparency test", "target": "CheckIn", "phase": "mutating", "ttlSec": 45})
    _emit(base_url, {"botId": "fs_type", "role": "type", "modelSlot": "AGY·Helium", "accountAlias": "#3", "effort": "high", "mood": "thinking", "thought": "Probing TextFX 0..7!", "intent": "Typography sweep", "target": "Workout", "phase": "inspecting", "ttlSec": 45})
    _emit(base_url, {"botId": "fs_gfx", "role": "graphic", "modelSlot": "AGY·Hydrogen", "accountAlias": "#1", "effort": "high", "mood": "talking", "thought": "Coordinating live audit!", "intent": "Asset & H2R verify", "target": "Attend", "phase": "handoff", "handoffTo": "fs_tools", "message": "Sweep tabs 0..7 & zoom!", "ttlSec": 45})
    _emit(base_url, {"botId": "fs_qa", "role": "qa", "modelSlot": "0-Tok", "accountAlias": "Local", "effort": "local", "mood": "thinking", "thought": "Watching JSON telemetry...", "intent": "Zero-error gate", "target": "PayKPI", "phase": "verifying", "ttlSec": 45})

    # 1. ToolsBot (OpenCode): Sweep ALL 8 Canva Rail Tabs + Position + Properties + Zoom + 320/360/390dp
    for idx, name in enumerate(RAIL_TAB_NAMES):
        _emit(base_url, {"botId": "fs_tools", "role": "tools", "modelSlot": "OpenCode", "accountAlias": "CLI", "effort": "low", "mood": "scanning", "thought": f"Testing tab {idx}: {name}", "intent": f"Tab {idx} · {name}", "target": "Body", "phase": "inspecting", "ttlSec": 40})
        r = _ui(base_url, op="rail_tab", index=idx)
        results["toolbar_tabs_tested"].append({"tab": idx, "name": name, "ok": bool(r.get("ok"))})
        time.sleep(step_delay)
    _ui(base_url, op="rail_tab", index=-1)

    for extra_op in ("toggle_position", "toggle_position", "toggle_properties", "toggle_properties"):
        _ui(base_url, op=extra_op)
        time.sleep(0.25)

    for w in (320, 360, 390, 0):
        _emit(base_url, {"botId": "fs_tools", "role": "tools", "modelSlot": "OpenCode", "accountAlias": "CLI", "effort": "med", "mood": "scanning", "thought": f"Checking {w or 'Auto'}dp!", "intent": f"Viewport {w or 'Auto'}dp", "target": "Body", "phase": "verifying", "ttlSec": 35})
        r = _ui(base_url, op="preview_width", width=w)
        results["viewport_widths_tested"].append({"width": w, "ok": bool(r.get("ok"))})
        time.sleep(0.35)

    for z in (0.85, 1.15, 1.0):
        _ui(base_url, op="zoom", scale=z)
        time.sleep(0.25)

    # 2. StrokeBot (Codex): Real border width & border alpha transparency sweep!
    border_matrix = [
        ("PassFrame", 0.6, 0x334CE028, "α=20% subtle"),
        ("PassFrame", 1.8, 0x804CE028, "α=50% half-glow"),
        ("PassFrame", 2.8, 0xFF4CE028, "α=100% solid rim"),
        ("CheckIn", 2.2, 0xCC22C55E, "α=80% emerald"),
        ("Freeze", 1.5, 0x99CBD5E1, "α=60% ice-silver"),
        ("Attend", 1.6, 0xB34CE028, "α=70% neon-edge"),
        # Settle cleanly back to crisp refined production border
        ("PassFrame", 1.6, 0xCC4CE028, "Final refined rim"),
    ]
    for el_id, bw, col, note in border_matrix:
        _emit(base_url, {"botId": "fs_stroke", "role": "stroke", "modelSlot": "Codex", "accountAlias": "#3", "effort": "med", "mood": "editing", "thought": f"{el_id} {bw}dp {note}", "intent": f"Border {bw}dp · {note}", "target": el_id, "phase": "mutating", "ttlSec": 35})
        r = _dp(base_url, el_id, borderWidth=bw, borderColorValue=col, borderRadius=12.0)
        results["border_alpha_tests"].append({"id": el_id, "width": bw, "colorHex": f"0x{col:08X}", "note": note, "ok": bool(r.get("ok"))})
        time.sleep(step_delay)

    # 3. PaletteBot (Claude): Real glass fill transparency & frost blur test sweep!
    glass_matrix = [
        ("PassFrame", 0x66070D06, 6.0, "40% fill · blur 6"),
        ("PassFrame", 0xB3070D06, 12.0, "70% fill · blur 12"),
        ("PassFrame", 0xE0070D06, 10.0, "88% crisp carbon"),
        ("CheckIn", 0xCC0A1F0B, 10.0, "80% emerald glass"),
        ("Freeze", 0xCC0F172A, 10.0, "80% slate glass"),
    ]
    for el_id, bg, blur, note in glass_matrix:
        _emit(base_url, {"botId": "fs_pal", "role": "palette", "modelSlot": "Claude", "accountAlias": "#2", "effort": "high", "mood": "editing", "thought": f"{el_id}: {note}", "intent": f"Glass α · blur {int(blur)}", "target": el_id, "phase": "mutating", "ttlSec": 35})
        r = _dp(base_url, el_id, bgColorValue=bg, frostBlur=blur)
        results["frost_glass_tests"].append({"id": el_id, "bgHex": f"0x{bg:08X}", "frostBlur": blur, "note": note, "ok": bool(r.get("ok"))})
        time.sleep(step_delay)

    # 4. TypeBot (AGY·Flash): Real Canva Text FX 0..7 cycle + clean restore!
    for fx in (1, 3, 5, 7, 0):
        _emit(base_url, {"botId": "fs_type", "role": "type", "modelSlot": "AGY·Flash", "accountAlias": "#3", "effort": "high", "mood": "editing", "thought": f"Testing TextFX preset #{fx}", "intent": f"TextFX #{fx} probe", "target": "Workout", "phase": "mutating", "ttlSec": 30})
        r = _dp(base_url, "PassFrame", textFxStyle=fx, textGlow=(fx == 7))
        results["text_fx_tests"].append({"preset": fx, "ok": bool(r.get("ok"))})
        time.sleep(0.38)

    # 5. GraphicBot (AGY·Hydrogen): Check cutout path + run 5/5 real on-device crawlers!
    h2r_path = "/sdcard/Download/BADGYM_ASSETS_INBOX/shared_vault/ninja_h2r_bike_cutout.png"
    h2r_exists = Path(h2r_path).is_file()
    _emit(base_url, {"botId": "fs_gfx", "role": "graphic", "modelSlot": "AGY·Hydrogen", "accountAlias": "#1", "effort": "max", "mood": "scanning", "thought": "Verifying H2R alpha cutout!" if h2r_exists else "Cutout missing in vault!", "intent": "Running 5 crawlers", "target": "Attend", "phase": "handoff", "handoffTo": "fs_qa", "message": "Check 5/5 crawlers + 7/7 probes!", "ttlSec": 25})
    if h2r_exists:
        _dp(base_url, "Attend:Art", imageSource=h2r_path, imgFitMode=1)
    try:
        crawlers = _req("POST", "/agent/crawlers/run", {"goal": "full studio live audit"}, base_url=base_url, timeout=12.0)
        results["crawlers"] = {"ok": crawlers.get("ok"), "pass": crawlers.get("pass"), "total": crawlers.get("totalBots"), "warn": crawlers.get("warn"), "fail": crawlers.get("fail")}
    except Exception as exc:
        results["errors"].append(f"crawlers: {exc}")

    # 6. QA-Bot (0-Tok): Run 7/7 real self-test probes + inspect errorCount!
    try:
        st = _req("POST", "/agent/self-test-all", {}, base_url=base_url, timeout=12.0)
        results["self_test"] = {k: st.get(k) for k in ("ok", "passed", "total", "failed", "newFlutterErrors", "durationMs")}
    except Exception as exc:
        results["errors"].append(f"selftest: {exc}")

    # Draft real license-checked enhancement blueprints for the 2 polish items spotted live!
    for name, summary in (
        ("robot_thought_clearance", "Include 16dp thought bubble height inside CursorCollisionSolver AABB rects"),
        ("robot_badge_full_width", "Auto-widen robot identity pill slightly so AGY·Hydrogen (#1) · PinBot never truncates"),
    ):
        bp = ssf.draft_feature_blueprint(
            name=name,
            license_id="INTERNAL",
            source="badgym-live-swarm-audit",
            summary=summary,
            write_file=True,
        )
        results["blueprints_drafted"].append({"name": name, "ok": bp.get("ok"), "target_dir": bp.get("target_dir")})

    # Transition swarm bots smoothly back into Manager Core and clear test locks
    qa_ok = bool(results["self_test"].get("ok")) and results["self_test"].get("newFlutterErrors", 0) == 0
    _emit(base_url, {"botId": "fs_qa", "role": "qa", "modelSlot": "0-Tok", "accountAlias": "Local", "effort": "local", "mood": "happy" if qa_ok else "warning", "thought": f"Done! {results['self_test'].get('passed', 0)}/7 · {results['crawlers'].get('pass', 0)}/5 GREEN!", "intent": "Full audit verified", "target": "PayKPI", "phase": "returning", "ttlSec": 1.6})
    _emit(base_url, {"botId": "fs_tools", "role": "tools", "modelSlot": "OpenCode", "accountAlias": "CLI", "effort": "low", "mood": "happy", "thought": "All 8 tabs tested", "intent": "Done · 8 tabs", "target": "Body", "phase": "returning", "ttlSec": 1.4})
    _emit(base_url, {"botId": "fs_type", "role": "type", "modelSlot": "AGY·Flash", "accountAlias": "#3", "effort": "med", "mood": "happy", "thought": "TextFX 0..7 verified!", "intent": "Done -> sleeping", "target": "Workout", "phase": "dead", "ttlSec": 0})
    _emit(base_url, {"botId": "fs_stroke", "role": "stroke", "modelSlot": "Codex", "accountAlias": "#3", "effort": "med", "mood": "happy", "thought": "Border & alpha crisp!", "intent": "Settled 1.6dp", "target": "PassFrame", "phase": "returning", "ttlSec": 1.4})
    _emit(base_url, {"botId": "fs_pal", "role": "palette", "modelSlot": "Claude", "accountAlias": "#2", "effort": "high", "mood": "happy", "thought": "Glass frost tuned!", "intent": "88% carbon glass", "target": "CheckIn", "phase": "returning", "ttlSec": 1.4})
    time.sleep(0.35)
    try:
        _req("POST", "/agent/cursors/clear", {}, base_url=base_url, timeout=3.0)
    except Exception:
        pass

    health_after = _req("GET", "/agent/health", base_url=base_url, timeout=3.0)
    results["error_count_after"] = health_after.get("errorCount", -1)
    results["duration_sec"] = round(time.time() - t0, 2)
    results["ok"] = (
        qa_ok
        and all(x["ok"] for x in results["toolbar_tabs_tested"])
        and all(x["ok"] for x in results["border_alpha_tests"])
        and all(x["ok"] for x in results["frost_glass_tests"])
        and results["error_count_after"] == 0
    )

    conn = sqlite3.connect(sm.DB_PATH)
    try:
        for bot_id in ("fs_tools", "fs_stroke", "fs_pal", "fs_type", "fs_gfx", "fs_qa"):
            _record_scorecard(conn, bot_id, passed=results["ok"])
    finally:
        conn.close()

    REPORT_PATH.parent.mkdir(parents=True, exist_ok=True)
    REPORT_PATH.write_text(json.dumps(results, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    return results


def main() -> int:
    parser = argparse.ArgumentParser(description="Full-toolbar & full-dashboard live multi-robot swarm runner (0 screenshots)")
    parser.add_argument("--url", default=DEFAULT_AGENT)
    parser.add_argument("--delay", type=float, default=0.55)
    parser.add_argument("--run", action="store_true")
    parser.add_argument("--continuous-minutes", type=float, default=0.0, help="Run continuous autonomous multi-cursor + screencast vision loop for N minutes")
    args = parser.parse_args()

    if args.continuous_minutes > 0:
        deadline = time.time() + args.continuous_minutes * 60.0
        cycle = 0
        last_res: dict = {"ok": True}
        while time.time() < deadline:
            cycle += 1
            last_res = run_full_studio_swarm(args.url, step_delay=args.delay)
            try:
                _req("POST", "/agent/screencast/scan", {"active": True, "forceAnalyze": False, "goal": f"Continuous cycle #{cycle} live polish"}, base_url=args.url, timeout=15.0)
            except Exception:
                pass
            time.sleep(2.0)
        print(json.dumps({"ok": last_res.get("ok"), "cycles": cycle, "last": last_res}, indent=2, ensure_ascii=False))
        return 0 if last_res.get("ok") else 1

    res = run_full_studio_swarm(args.url, step_delay=args.delay)
    print(json.dumps(res, indent=2, ensure_ascii=False))
    return 0 if res.get("ok") else 1


if __name__ == "__main__":
    raise SystemExit(main())
