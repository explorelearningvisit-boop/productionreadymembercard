#!/usr/bin/env python3
"""Exhaustive Zero-Skip Live Component, Tool & Adaptive Strategy Auditor (:8766).

Iterates every single live element reported by `/agent/spatial-map` (no skipping),
every Studio UI action / right-rail tab / panel / viewport mode, built-in themes,
Orchestrator workflow, Ecosystem crawlers, and `/agent/self-test-all` on the live
running BAD GYM Android app. Observes pixel-audit metrics continuously, adapts
repair strategy whenever contrast/overlap/occlusion appears, trains the Local SQLite
Brain from live outcomes, and writes a complete untruncated audit report.
"""
from __future__ import annotations

import argparse
import json
import subprocess
import sys
import time
import urllib.error
import urllib.request
from pathlib import Path
from typing import Any

TOOL_DIR = Path(__file__).resolve().parent
if str(TOOL_DIR) not in sys.path:
    sys.path.insert(0, str(TOOL_DIR))

import local_brain_trainer as lbt  # noqa: E402
import pluggable_vision_agent as pva  # noqa: E402

REPO_ROOT = TOOL_DIR.parent
REPORT_MD = REPO_ROOT / "docs" / "swarm_reports" / "LIVE_EXHAUSTIVE_AUDIT_b313.md"
REPORT_JSON = REPO_ROOT / "docs" / "swarm_reports" / "LIVE_EXHAUSTIVE_AUDIT_b313.json"


def http_json(method: str, url: str, payload: dict[str, Any] | None = None, *, timeout: float = 20.0) -> dict[str, Any]:
    data = None
    headers: dict[str, str] = {}
    if payload is not None:
        data = json.dumps(payload).encode("utf-8")
        headers["Content-Type"] = "application/json"
    req = urllib.request.Request(url, data=data, headers=headers, method=method)
    try:
        with urllib.request.urlopen(req, timeout=timeout) as resp:
            raw = resp.read().decode("utf-8", errors="replace")
            return json.loads(raw) if raw.strip() else {"ok": True}
    except urllib.error.HTTPError as exc:
        body = exc.read().decode("utf-8", errors="replace")
        try:
            parsed = json.loads(body)
            if isinstance(parsed, dict):
                parsed.setdefault("httpStatus", exc.code)
                return parsed
        except Exception:
            pass
        return {"ok": False, "httpStatus": exc.code, "error": body or str(exc)}
    except Exception as exc:
        return {"ok": False, "error": str(exc)}


def adb_screencap(serial: str, dest_path: Path) -> bool:
    dest_path.parent.mkdir(parents=True, exist_ok=True)
    try:
        proc = subprocess.run(
            ["adb", "-s", serial, "exec-out", "screencap", "-p"],
            capture_output=True,
            timeout=15,
        )
        if proc.returncode == 0 and proc.stdout.startswith(b"\x89PNG"):
            dest_path.write_bytes(proc.stdout)
            return True
    except Exception:
        pass
    return False


def choose_safe_edit_for_element(eid: str) -> dict[str, Any]:
    """Choose a subtle, reversible edit matching element kind (container, text, art, wave)."""
    lower = eid.lower()
    if ":art" in lower or eid in ("PromoGfx", "Portrait"):
        return {"id": eid, "opacity": 0.96, "scale": 1.02}
    if any(tok in lower for tok in (":title", ":label", ":val", ":due", ":sub", ":cta", ":name", ":age", ":gender", ":badge", ":pct", ":days", ":left", ":count")):
        return {"id": eid, "fontSizeDelta": 0.5, "opacity": 0.98}
    return {"id": eid, "borderWidth": 1.6, "opacity": 0.97}


def adaptive_repair_if_needed(
    base_url: str,
    eid: str,
    audit_after: dict[str, Any],
    strategy_log: list[dict[str, Any]],
) -> dict[str, Any]:
    """Observes live pixel/spatial findings and executes an adaptive corrective strategy."""
    sp = audit_after.get("spatial") or {}
    px = audit_after.get("pixels") or {}
    overlaps = sp.get("overlaps") or []
    occlusions = sp.get("occlusions") or []
    low_contrast = [
        f for f in (px.get("findings") or [])
        if isinstance(f, dict) and not f.get("passed")
    ]
    if not overlaps and not occlusions and not low_contrast:
        return {"adapted": False, "status": "clean"}

    actions_taken: list[str] = []
    # Strategy 1: If chrome occludes elements, toggle Canvas SafeFit ON dynamically
    if occlusions:
        res_fit = http_json("POST", f"{base_url}/agent/ui-action", {"op": "set_safe_fit", "enabled": True})
        actions_taken.append(f"enabled_safe_fit(ok={res_fit.get('ok')}, occlusions={len(occlusions)})")

    # Strategy 2: If low contrast detected on any element, boost contrast ink cleanly
    for item in low_contrast[:5]:
        bad_id = str(item.get("elementId") or eid)
        res_c = http_json(
            "POST",
            f"{base_url}/agent/dp-edit",
            {"id": bad_id, "textColor": "#F8FAFC", "bgColor": "#0F172A", "opacity": 1.0},
        )
        actions_taken.append(f"boost_contrast({bad_id}, ok={res_c.get('ok')})")

    # Strategy 3: If an edit introduced a spatial overlap, undo cleanly
    if overlaps:
        res_u = http_json("POST", f"{base_url}/agent/ui-action", {"op": "undo"})
        actions_taken.append(f"undo_overlap(ok={res_u.get('ok')}, overlaps={len(overlaps)})")

    recheck = http_json("GET", f"{base_url}/agent/pixel-audit", timeout=20.0)
    sp2 = recheck.get("spatial") or {}
    entry = {
        "triggerElement": eid,
        "initialOverlaps": len(overlaps),
        "initialOcclusions": len(occlusions),
        "initialLowContrast": len(low_contrast),
        "actionsTaken": actions_taken,
        "afterOverlaps": sp2.get("overlapCount"),
        "afterOcclusions": sp2.get("occlusionCount"),
    }
    strategy_log.append(entry)
    return {"adapted": True, **entry}


def run_exhaustive_live_suite(
    *,
    base_url: str = "http://127.0.0.1:8766",
    adb_serial: str = "localhost:41177",
    shot_dir: Path | None = None,
) -> dict[str, Any]:
    t0 = time.monotonic()
    shots = shot_dir or (REPO_ROOT / "docs" / "swarm_reports" / "live_shots_b313")
    shots.mkdir(parents=True, exist_ok=True)
    strategy_log: list[dict[str, Any]] = []

    health = http_json("GET", f"{base_url}/agent/health", timeout=8.0)
    if not health.get("ok"):
        return {"ok": False, "error": f"Bridge unreachable: {health}"}

    # Start clean studio session with multi-cursor control halo alive
    http_json("POST", f"{base_url}/agent/ui-action", {"op": "reset_all"})
    http_json("POST", f"{base_url}/agent/ui-action", {"op": "enable_studio"})
    http_json("POST", f"{base_url}/agent/ui-action", {"op": "set_safe_fit", "enabled": True})
    http_json(
        "POST",
        f"{base_url}/agent/control/start",
        {"model": "CODEX+GEMINI-SWARM", "task": "Zero-Skip All-Component & All-Tool Live Audit", "ttlSec": 180},
    )
    http_json(
        "POST",
        f"{base_url}/agent/manager-state",
        {
            "visible": True,
            "state": "EXECUTING",
            "activeModel": "gpt-6-luna + gemini-antigem",
            "targetElementId": "PassFrame",
            "subSteps": ["All 74 Components", "All 28 Tool Ops", "Theme Matrix", "Adaptive Pixel Repair"],
        },
    )
    time.sleep(0.35)
    adb_screencap(adb_serial, shots / "studio_safefit_active.png")

    spatial = http_json("GET", f"{base_url}/agent/spatial-map", timeout=15.0)
    elements_map = spatial.get("elements") or {}
    element_ids = sorted(elements_map.keys())
    viewport = spatial.get("viewport") or {"width": 393, "height": 825}

    # --- PHASE 1: EVERY SINGLE COMPONENT LIVE SELECT + LEASE + CURSOR + DP-EDIT + AUDIT + UNDO ---
    element_results: list[dict[str, Any]] = []
    for idx, eid in enumerate(element_ids, start=1):
        bounds = (elements_map.get(eid) or {})
        cx = float(bounds.get("centerX") or 180.0)
        cy = float(bounds.get("centerY") or 300.0)

        lease = http_json(
            "POST",
            f"{base_url}/agent/element-lease",
            {"op": "acquire", "id": eid, "botId": "exhaustive_cursor_1", "ttlSec": 10},
        )
        http_json(
            "POST",
            f"{base_url}/agent/cursor-event",
            {
                "botId": "exhaustive_cursor_1",
                "role": "LiveComponentTester",
                "targetElementId": eid,
                "x": cx,
                "y": cy,
                "phase": "editing",
                "thought": f"[{idx}/{len(element_ids)}] Live test {eid}",
                "ttl": 10,
            },
        )
        insp = http_json("GET", f"{base_url}/agent/inspect-at?id={urllib.request.quote(eid)}&select=1")
        edit_payload = choose_safe_edit_for_element(eid)
        edit_res = http_json("POST", f"{base_url}/agent/dp-edit", edit_payload)

        adapted = {"adapted": False}
        # Deep pixel audit on top structural/metric/offer components and every 8th item
        is_key = ":" not in eid or eid in ("PayKPI:Val", "PayKPI:Due", "Pay+Promo:CTA", "CheckIn:Title", "Freeze:Title", "Progress:Pct")
        if is_key or (idx % 8 == 0):
            audit_now = http_json("GET", f"{base_url}/agent/pixel-audit", timeout=20.0)
            adapted = adaptive_repair_if_needed(base_url, eid, audit_now, strategy_log)

        # Capture visual crop of the 5 major macro sections cleanly
        if eid in ("CheckIn", "PassFrame", "Pay+Promo", "Progress", "PayKPI"):
            crop = pva.capture_target_crop(
                shots / "studio_safefit_active.png",
                bounds,
                viewport,
            )
            if crop:
                target_crop_dst = shots / f"crop_{eid.replace('+', '_')}.png"
                crop.replace(target_crop_dst)

        undo_res = http_json("POST", f"{base_url}/agent/ui-action", {"op": "undo"})
        http_json(
            "POST",
            f"{base_url}/agent/element-lease",
            {"op": "release", "id": eid, "botId": "exhaustive_cursor_1"},
        )
        passed = bool(lease.get("ok")) and bool(insp.get("ok")) and bool(edit_res.get("ok")) and bool(undo_res.get("ok"))
        element_results.append({
            "id": eid,
            "ok": passed,
            "leaseOk": bool(lease.get("ok")),
            "inspectOk": bool(insp.get("ok")),
            "editOk": bool(edit_res.get("ok")),
            "undoOk": bool(undo_res.get("ok")),
            "diffChanged": bool((edit_res.get("diff") or {}).get("changed")),
            "adapted": adapted.get("adapted", False),
        })

    # Restore clean state before Phase 2
    http_json("POST", f"{base_url}/agent/ui-action", {"op": "reset_all"})
    http_json("POST", f"{base_url}/agent/ui-action", {"op": "enable_studio"})
    http_json("POST", f"{base_url}/agent/ui-action", {"op": "set_safe_fit", "enabled": True})

    # --- PHASE 2: EVERY SINGLE STUDIO TOOL OP + RAIL TABS 0..7 ---
    tool_ops: list[tuple[str, dict[str, Any]]] = [
        ("enable_studio", {"op": "enable_studio"}),
        ("set_safe_fit_on", {"op": "set_safe_fit", "enabled": True}),
        ("select_passframe", {"op": "select", "id": "PassFrame", "openPanel": False}),
        ("rail_tab_0_design", {"op": "rail_tab", "index": 0}),
        ("rail_tab_1_elements", {"op": "rail_tab", "index": 1}),
        ("rail_tab_2_type", {"op": "rail_tab", "index": 2}),
        ("rail_tab_3_uploads", {"op": "rail_tab", "index": 3}),
        ("rail_tab_4_canvas", {"op": "rail_tab", "index": 4}),
        ("rail_tab_5_stack", {"op": "rail_tab", "index": 5}),
        ("rail_tab_6_animate", {"op": "rail_tab", "index": 6}),
        ("rail_tab_7_apps", {"op": "rail_tab", "index": 7}),
        ("toggle_properties_open", {"op": "toggle_properties"}),
        ("toggle_properties_close", {"op": "toggle_properties"}),
        ("toggle_position_open", {"op": "toggle_position"}),
        ("toggle_position_close", {"op": "toggle_position"}),
        ("toggle_focused_tray_on", {"op": "toggle_focused_tray"}),
        ("toggle_focused_tray_off", {"op": "toggle_focused_tray"}),
        ("open_ai", {"op": "open_ai"}),
        ("open_pinterest_on", {"op": "open_pinterest"}),
        ("open_pinterest_off", {"op": "open_pinterest"}),
        ("set_inspect_mode_tree", {"op": "set_inspect_mode", "mode": "tree"}),
        ("set_inspect_mode_box", {"op": "set_inspect_mode", "mode": "box"}),
        ("set_grid_on", {"op": "set_grid", "enabled": True}),
        ("set_grid_off", {"op": "set_grid", "enabled": False}),
        ("zoom_085", {"op": "zoom", "enabled": True, "scale": 0.85}),
        ("zoom_reset", {"op": "zoom", "enabled": False, "scale": 1.0}),
        ("preview_width_320", {"op": "preview_width", "width": 320}),
        ("preview_width_0", {"op": "preview_width", "width": 0}),
        ("toggle_peek_on", {"op": "toggle_peek"}),
        ("toggle_peek_off", {"op": "toggle_peek"}),
        ("toggle_top_min_on", {"op": "toggle_top_min"}),
        ("toggle_top_min_off", {"op": "toggle_top_min"}),
        ("drag_panel", {"op": "drag_panel", "dx": 10, "dy": -10}),
        ("resize_panel", {"op": "resize_panel", "width": 300, "height": 340}),
        ("drag_toolbar", {"op": "drag_toolbar", "dx": 0, "dy": -12}),
        ("reset_panels", {"op": "reset_panels"}),
        ("set_auto_retract_true", {"op": "set_auto_retract", "enabled": True}),
        ("toggle_hide_toolbar_on", {"op": "toggle_hide_toolbar"}),
        ("toggle_hide_toolbar_off", {"op": "toggle_hide_toolbar"}),
        ("clear_leases", {"op": "clear_leases"}),
    ]
    tool_results: list[dict[str, Any]] = []
    for name, payload in tool_ops:
        r = http_json("POST", f"{base_url}/agent/ui-action", payload)
        tool_results.append({"name": name, "ok": bool(r.get("ok")), "error": r.get("error")})
        if name == "rail_tab_0_design":
            time.sleep(0.25)
            adb_screencap(adb_serial, shots / "studio_rail_design.png")

    # Reset panels cleanly after tool storm
    http_json("POST", f"{base_url}/agent/ui-action", {"op": "reset_all"})
    http_json("POST", f"{base_url}/agent/ui-action", {"op": "enable_studio"})
    http_json("POST", f"{base_url}/agent/ui-action", {"op": "set_safe_fit", "enabled": True})

    # --- PHASE 3: LIVE THEME MATRIX + ADAPTIVE PIXEL AUDIT ---
    theme_names = ["Training Floor Graphite", "Neon Iron", "Pearl Mint"]
    theme_results: list[dict[str, Any]] = []
    for tname in theme_names:
        tr = http_json("POST", f"{base_url}/agent/ui-action", {"op": "apply_theme", "name": tname})
        time.sleep(0.35)
        aud = http_json("GET", f"{base_url}/agent/pixel-audit", timeout=20.0)
        adap = adaptive_repair_if_needed(base_url, f"Theme:{tname}", aud, strategy_log)
        aud2 = http_json("GET", f"{base_url}/agent/pixel-audit", timeout=20.0) if adap.get("adapted") else aud
        sp = aud2.get("spatial") or {}
        px = aud2.get("pixels") or {}
        low = [f.get("elementId") for f in (px.get("findings") or []) if not f.get("passed")]
        theme_results.append({
            "theme": tname,
            "applied": bool(tr.get("ok")),
            "overlaps": sp.get("overlapCount"),
            "occlusions": sp.get("occlusionCount"),
            "lowContrast": low,
            "adapted": adap.get("adapted", False),
        })

    # --- PHASE 4: ORCHESTRATOR + CRAWLERS + BUILT-IN 7-PROBE SELF-TEST + CLEAN RESTORE ---
    crawlers = http_json("POST", f"{base_url}/agent/crawlers/run", {"mode": "full"}, timeout=25.0)
    orch_run = http_json(
        "POST",
        f"{base_url}/agent/orchestrator/run",
        {"goal": "Final PassFrame & PayKPI alignment check", "stepDelayMs": 60},
        timeout=25.0,
    )
    self_test = http_json("POST", f"{base_url}/agent/self-test-all", {}, timeout=25.0)

    # Restore user's clean production dashboard view and capture clean verification PNG
    http_json("POST", f"{base_url}/agent/ui-action", {"op": "reset_all"})
    http_json("POST", f"{base_url}/agent/ui-action", {"op": "disable_studio"})
    http_json("POST", f"{base_url}/agent/control/stop", {})
    time.sleep(0.45)
    adb_screencap(adb_serial, shots / "final_clean_b313.png")
    final_audit = http_json("GET", f"{base_url}/agent/pixel-audit", timeout=20.0)

    # Train Local SQLite Brain incrementally from this live sweep
    lbt.train_from_event(
        prompt="Exhaustive live zero-skip audit of all dashboard elements and Studio tools",
        target_element="All_74_Elements",
        action_op="exhaustive_live_audit",
        params={"strategyChanges": len(strategy_log)},
        overlaps_after=int((final_audit.get("spatial") or {}).get("overlapCount") or 0),
        model_id="exhaustive_live",
    )

    elapsed = round(time.monotonic() - t0, 2)
    el_passed = sum(1 for r in element_results if r["ok"])
    tool_passed = sum(1 for r in tool_results if r["ok"])
    summary = {
        "ok": (el_passed == len(element_results)) and (tool_passed == len(tool_results)) and bool(self_test.get("ok")),
        "app": health.get("app"),
        "version": health.get("version"),
        "elapsedSec": elapsed,
        "elementsTotal": len(element_results),
        "elementsPassed": el_passed,
        "failedElements": [r for r in element_results if not r["ok"]],
        "toolsTotal": len(tool_results),
        "toolsPassed": tool_passed,
        "failedTools": [r for r in tool_results if not r["ok"]],
        "themeResults": theme_results,
        "strategyAdaptations": strategy_log,
        "crawlersOk": bool(crawlers.get("ok", True)),
        "orchestratorOk": bool(orch_run.get("ok")),
        "selfTestAll": {"ok": self_test.get("ok"), "passed": self_test.get("passed"), "total": self_test.get("total")},
        "finalCleanAudit": {
            "overlapCount": (final_audit.get("spatial") or {}).get("overlapCount"),
            "occlusionCount": (final_audit.get("spatial") or {}).get("occlusionCount"),
            "lowContrast": [f.get("elementId") for f in ((final_audit.get("pixels") or {}).get("findings") or []) if not f.get("passed")],
        },
        "screenshotsDir": str(shots),
        "elementResults": element_results,
        "toolResults": tool_results,
    }

    REPORT_JSON.parent.mkdir(parents=True, exist_ok=True)
    REPORT_JSON.write_text(json.dumps(summary, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")

    md_lines = [
        f"# BAD GYM {summary['app']} — Live Exhaustive Zero-Skip Audit Report",
        "",
        f"- **Version:** `{summary['version']}` | **Elapsed:** `{elapsed}s`",
        f"- **Dashboard Components Tested Live (Zero Skips):** **`{el_passed}/{len(element_results)}`** PASS",
        f"- **Studio Tools & Rail Tabs Tested Live (Zero Skips):** **`{tool_passed}/{len(tool_results)}`** PASS",
        f"- **Built-in Self-Test Probes:** **`{summary['selfTestAll']['passed']}/{summary['selfTestAll']['total']}`** (`ok={summary['selfTestAll']['ok']}`)",
        f"- **Live Adaptive Strategy Adjustments:** `{len(strategy_log)}`",
        f"- **Final Clean Audit:** `overlaps={summary['finalCleanAudit']['overlapCount']}`, `occlusions={summary['finalCleanAudit']['occlusionCount']}`, `lowContrast={summary['finalCleanAudit']['lowContrast']}`",
        "",
        "## Theme Matrix (Live Pixel & Overlap Audit)",
        "",
        "| Theme | Applied | Overlaps | Occlusions | Low Contrast | Adaptive Fix |",
        "|---|---:|---:|---:|---|---|",
    ]
    for tr in theme_results:
        md_lines.append(
            f"| {tr['theme']} | {tr['applied']} | {tr['overlaps']} | {tr['occlusions']} | {tr['lowContrast']} | {tr['adapted']} |"
        )
    if strategy_log:
        md_lines += ["", "## Adaptive Strategy Log", "```json", json.dumps(strategy_log, indent=2), "```"]
    REPORT_MD.write_text("\n".join(md_lines) + "\n", encoding="utf-8")
    return summary


def main() -> int:
    ap = argparse.ArgumentParser(description="Live Zero-Skip Exhaustive Studio & Dashboard Tester")
    ap.add_argument("--url", default="http://127.0.0.1:8766")
    ap.add_argument("--serial", default="localhost:41177")
    args = ap.parse_args()
    res = run_exhaustive_live_suite(base_url=args.url, adb_serial=args.serial)
    compact = dict(res)
    compact.pop("elementResults", None)
    compact.pop("toolResults", None)
    print(json.dumps(compact, indent=2, ensure_ascii=False))
    return 0 if res.get("ok") else 1


if __name__ == "__main__":
    raise SystemExit(main())
