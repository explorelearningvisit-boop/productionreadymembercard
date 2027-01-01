#!/usr/bin/env python3
"""Live Reference-Guided Multi-Cursor Designing Theater & Self-Evolving Bug Engine.

Eliminates the slow APK rebuild wait for UI/UX design iteration:
1. Pre-flights quota matrix (`provider_quota_guard`) so zero broken providers run.
2. Uploads / injects reference concept images directly via `:8766` base64 `dp-edit`
   (bypassing Android Scoped Storage `errno=13`) or built-in theme switching.
3. Drives visible, human-paced Multi-Bot Mouse Cursors (`VisionObserver`, `ManagerDirector`,
   `BgBot`, `WirePropBot`, `BorderBot`, `ShadowBot`, `TypeBot`, `MotionBot`) right across
   the live dashboard on screen (`beatSec=0.45s`), narrating exact team instructions &
   inspecting live screenshots + pixel-audit telemetry after every wave.
4. Runs Self-Evolving Discovery Engine (`docs/SELF_EVOLVE_DISCOVERIES.json`) on every pass
   to flag UI contrast, overlap, tool-latency, or animation issues & repair live!
"""
from __future__ import annotations

import argparse
import base64
import json
import subprocess
import sys
import time
import urllib.request
from pathlib import Path
from typing import Any

TOOL_DIR = Path(__file__).resolve().parent
if str(TOOL_DIR) not in sys.path:
    sys.path.insert(0, str(TOOL_DIR))

import local_brain_trainer as lbt  # noqa: E402
import provider_quota_guard as pqg  # noqa: E402

REPO_ROOT = TOOL_DIR.parent
DISCOVERIES_PATH = REPO_ROOT / "docs" / "SELF_EVOLVE_DISCOVERIES.json"
DEFAULT_VAULT = REPO_ROOT / "assets" / "material_pack" / "inbox" / "PulseVault" / "shared_vault"


def _http_json(method: str, url: str, payload: dict[str, Any] | None = None, *, timeout: float = 15.0) -> dict[str, Any]:
    data = json.dumps(payload).encode("utf-8") if payload is not None else None
    headers = {"Content-Type": "application/json"} if data is not None else {}
    req = urllib.request.Request(url, data=data, headers=headers, method=method)
    try:
        with urllib.request.urlopen(req, timeout=timeout) as resp:
            raw = resp.read().decode("utf-8", errors="replace")
            return json.loads(raw) if raw.strip() else {"ok": True}
    except Exception as exc:
        return {"ok": False, "error": str(exc)}


def _emit_cursor(base_url: str, *, bot_id: str, role: str, target_id: str, phase: str, thought: str, x: float | None = None, y: float | None = None) -> None:
    ev: dict[str, Any] = {
        "botId": bot_id,
        "role": role,
        "targetElementId": target_id,
        "phase": phase,
        "thought": thought,
        "ttl": 14,
    }
    if x is not None and y is not None:
        ev["x"] = x
        ev["y"] = y
    _http_json("POST", f"{base_url}/agent/cursor-event", ev, timeout=6.0)


def _set_manager(base_url: str, *, state: str, target_id: str, sub_steps: list[str], model: str = "CODEX+GEMINI") -> None:
    _http_json(
        "POST",
        f"{base_url}/agent/manager-state",
        {
            "visible": True,
            "state": state,
            "activeModel": model,
            "targetElementId": target_id,
            "subSteps": sub_steps,
        },
        timeout=6.0,
    )


def _b64_png(path: Path) -> str:
    if not path.exists():
        return ""
    return base64.b64encode(path.read_bytes()).decode("ascii")


def discover_and_self_evolve(
    base_url: str,
    audit_data: dict[str, Any],
    *,
    auto_fix: bool = True,
) -> list[dict[str, Any]]:
    """Inspects live pixel/spatial telemetry & heals low-contrast/overlap issues live."""
    sp = audit_data.get("spatial") or {}
    px = audit_data.get("pixels") or {}
    discoveries: list[dict[str, Any]] = []

    if int(sp.get("occlusionCount") or 0) > 0:
        discoveries.append({"kind": "occlusion", "count": sp["occlusionCount"], "action": "enable_safe_fit"})
        if auto_fix:
            _http_json("POST", f"{base_url}/agent/ui-action", {"op": "set_safe_fit", "enabled": True})

    if int(sp.get("overlapCount") or 0) > 0:
        discoveries.append({"kind": "overlap", "count": sp["overlapCount"], "action": "undo_last_collision"})
        if auto_fix:
            _http_json("POST", f"{base_url}/agent/ui-action", {"op": "undo"})

    low_contrast = [f for f in (px.get("findings") or []) if isinstance(f, dict) and not f.get("passed")]
    for item in low_contrast[:6]:
        eid = str(item.get("elementId") or "PassFrame")
        ratio = item.get("measuredContrast")
        discoveries.append({"kind": "low_contrast", "elementId": eid, "measuredContrast": ratio, "action": "boost_to_AAA"})
        if auto_fix:
            _emit_cursor(
                base_url,
                bot_id="type_healer",
                role="TypeContrastBot",
                target_id=eid,
                phase="editing",
                thought=f"Contrast {ratio}:1 -> Boosting AAA ink",
            )
            _http_json("POST", f"{base_url}/agent/dp-edit", {"id": eid, "textColor": "#FFFFFF", "bgColor": "#0F172A", "opacity": 1.0})

    existing: list[dict[str, Any]] = []
    if DISCOVERIES_PATH.exists():
        try:
            existing = json.loads(DISCOVERIES_PATH.read_text(encoding="utf-8"))
        except Exception:
            existing = []
    if discoveries:
        existing.append({"ts": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()), "items": discoveries})
        DISCOVERIES_PATH.parent.mkdir(parents=True, exist_ok=True)
        DISCOVERIES_PATH.write_text(json.dumps(existing[-50:], indent=2) + "\n", encoding="utf-8")
    return discoveries


def run_live_theater(
    *,
    base_url: str = "http://127.0.0.1:8766",
    beat_sec: float = 0.45,
    mode: str = "all_vibes",
    shot_dir: Path | None = None,
    adb_serial: str = "localhost:41177",
) -> dict[str, Any]:
    """Executes visible multi-cursor design choreography live on the phone screen."""
    # 1. Pre-flight provider check (0 spam!)
    quota_matrix = pqg.preflight_ping_all(allow_opencode_ping=False)
    routing = pqg.select_best_provider("ui_live_edit")

    health = _http_json("GET", f"{base_url}/agent/health", timeout=6.0)
    if not health.get("ok"):
        return {"ok": False, "error": f"App bridge unreachable at {base_url}: {health}", "quota": quota_matrix}

    shots = shot_dir or (REPO_ROOT / "docs" / "swarm_reports" / "live_theater_shots")
    shots.mkdir(parents=True, exist_ok=True)

    _http_json("POST", f"{base_url}/agent/ui-action", {"op": "enable_studio"})
    _http_json("POST", f"{base_url}/agent/ui-action", {"op": "set_safe_fit", "enabled": True})
    _http_json("POST", f"{base_url}/agent/ui-action", {"op": "set_grid", "enabled": False})
    _http_json(
        "POST",
        f"{base_url}/agent/control/start",
        {"model": str(routing["selectedProvider"]).upper(), "task": "Reference-Guided Live Designing Theater", "ttlSec": 120},
    )

    spatial = _http_json("GET", f"{base_url}/agent/spatial-map", timeout=10.0)
    el_map = spatial.get("elements") or {}

    def xy(eid: str) -> tuple[float, float]:
        b = el_map.get(eid) or {}
        return float(b.get("centerX") or 180.0), float(b.get("centerY") or 300.0)

    def snap(name: str) -> str:
        p = shots / name
        try:
            proc = subprocess.run(["adb", "-s", adb_serial, "exec-out", "screencap", "-p"], capture_output=True, timeout=12)
            if proc.returncode == 0 and proc.stdout.startswith(b"\x89PNG"):
                p.write_bytes(proc.stdout)
                return str(p)
        except Exception:
            pass
        return ""

    vibe_results: list[dict[str, Any]] = []
    # Choreography works both natively on 315+ themes AND via base64/color live edits on 313+
    themes = (
        ["Crystal Suitcase Glass", "Smitton Electric Wire", "Balance Boost Lime-Indigo", "Ocean Capsule Liquid", "Prism Wire Fusion", "Indigo Crystal Bento"]
        if mode == "all_vibes"
        else [mode]
    )

    for theme_name in themes:
        _set_manager(
            base_url,
            state="THINKING",
            target_id="PassFrame",
            sub_steps=[f"Inspecting Reference -> {theme_name}", "Deploying Bg/Wire/Border/Type/Shadow Bots", "Pixel Audit & Self-Heal"],
        )
        # Wave 1: VisionObserver scans PassFrame & CanvaRightRail
        px, py = xy("PassFrame")
        _emit_cursor(base_url, bot_id="vision_bot", role="VisionObserver", target_id="PassFrame", phase="scanning", thought=f"Matching ref -> {theme_name}", x=px, y=py)
        time.sleep(beat_sec)

        apply_res = _http_json("POST", f"{base_url}/agent/ui-action", {"op": "apply_theme", "name": theme_name})
        applied_native = bool(apply_res.get("ok"))

        # Wave 2: BgBot + WirePropBot + BorderBot + ShadowBot visibly work step-by-step on screen!
        _set_manager(base_url, state="EXECUTING", target_id="Pay+Promo", sub_steps=[f"Live Theme: {theme_name}", "Wire/Glass/Border Cursors Active"])
        steps: list[tuple[str, str, str, str, dict[str, Any]]] = [
            ("rail_bot", "CrystalRailBot", "CanvaRightRail", "Sculpting vertical glass rail", {"id": "Attend", "borderWidth": 1.8}),
            ("wire_bot", "WirePropBot", "Pay+Promo", "Styling Payment Promo card & wire", {"id": "Pay+Promo", "borderRadius": 20}),
            ("border_bot", "BorderBot", "CheckIn", "Aligning top pill double-rim border", {"id": "CheckIn", "borderWidth": 1.8, "borderRadius": 20}),
            ("shadow_bot", "ShadowBot", "Workout", "Adding 45deg studio cast shadow", {"id": "Workout", "shadowBlur": 14}),
            ("type_bot", "TypeBot", "Pay+Promo:Sub", "Locking AAA contrast ink", {"id": "Pay+Promo:Sub", "textColor": "#FFFFFF", "bgColor": "#0F172A", "opacity": 1.0}),
        ]
        # If running on older build without the native theme, apply theme palette/assets directly live via dp-edit!
        if not applied_native and theme_name == "Smitton Electric Wire":
            cable_b64 = _b64_png(DEFAULT_VAULT / "smitton_cable_wrap_cutout.png")
            steps[1] = ("wire_bot", "WirePropBot", "Pay+Promo", "Applying Electric Cyan #0284C7 promo + USB-C palette", {"id": "Pay+Promo", "bgColor": "#0284C7", "borderColor": "#BAE6FD", "borderRadius": 20})
            if cable_b64:
                _http_json("POST", f"{base_url}/agent/dp-edit", {"id": "PromoGfx", "imageBase64": cable_b64})

        for bid, role, tid, thought, dp in steps:
            tx, ty = xy(tid)
            _emit_cursor(base_url, bot_id=bid, role=role, target_id=tid, phase="editing", thought=thought, x=tx, y=ty)
            _http_json("POST", f"{base_url}/agent/dp-edit", dp)
            time.sleep(beat_sec)

        # Wave 3: Observe live screenshot & Pixel Audit + Self-Evolve
        shot_file = snap(f"theater_{theme_name.lower().replace(' ', '_')}.png")
        aud = _http_json("GET", f"{base_url}/agent/pixel-audit", timeout=20.0)
        fixes = discover_and_self_evolve(base_url, aud, auto_fix=True)
        aud_after = _http_json("GET", f"{base_url}/agent/pixel-audit", timeout=20.0) if fixes else aud
        sp = aud_after.get("spatial") or {}
        low = [f.get("elementId") for f in ((aud_after.get("pixels") or {}).get("findings") or []) if not f.get("passed")]
        vibe_results.append({
            "theme": theme_name,
            "nativeThemeApplied": applied_native,
            "shotPath": shot_file,
            "overlaps": sp.get("overlapCount"),
            "occlusions": sp.get("occlusionCount"),
            "lowContrast": low,
            "selfEvolveFixes": fixes,
        })
        lbt.train_from_event(
            prompt=f"Live reference theater for {theme_name}",
            target_element="PassFrame",
            action_op="apply_theme_theater",
            params={"theme": theme_name, "fixes": len(fixes)},
            overlaps_after=int(sp.get("overlapCount") or 0),
            model_id=str(routing["selectedProvider"]),
        )

    _set_manager(base_url, state="DONE", target_id="PassFrame", sub_steps=["Theater Pass Complete", "All Checks Logged"])
    return {
        "ok": True,
        "app": health.get("app"),
        "version": health.get("version"),
        "selectedProvider": routing["selectedProvider"],
        "vibesTested": len(vibe_results),
        "vibeResults": vibe_results,
    }


def main() -> int:
    ap = argparse.ArgumentParser(description="Live Reference-Guided Multi-Cursor Designing Theater")
    ap.add_argument("--url", default="http://127.0.0.1:8766")
    ap.add_argument("--mode", default="all_vibes", help="Single theme name or all_vibes")
    ap.add_argument("--beat", type=float, default=0.45, help="Readable visual step pause in seconds")
    args = ap.parse_args()
    print(json.dumps(run_live_theater(base_url=args.url, beat_sec=args.beat, mode=args.mode), indent=2, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
