#!/usr/bin/env python3
"""Dual-Engine Mobile Screencast Agent: Gemini Live WebSocket + NVIDIA NOCA Desktop-Cast Bridge.

Streams the live Android BAD GYM screen (`127.0.0.1:8766` / `adb screencap`) to:
1. A local NOCA Virtual-Desktop Screencast Server (`http://127.0.0.1:8788/screen.jpg`
   and `/noca-view` HTML monitor with 0..1000 NOCA coordinate grid), letting any
   desktop NOCA / sandbox observer view the phone display like a live monitor.
2. Google Gemini (`GEMINI_API_KEY` -> Gemini Live `BidiGenerateContent` / `generateContent`)
   and NVIDIA NIM Nemotron-VL (`NVIDIA_API_KEY` -> `integrate.api.nvidia.com/v1`)
   collaborating round-by-round to critique UI, compute NOCA `0..1000` coordinates,
   drive visible multi-cursors on `:8766`, apply live `dp-edit` fixes, and record
   outcomes into `tool/local_brain_trainer.py`.
3. Graceful fallback: if either key is missing or hits quota (`provider_quota_guard`),
   switches seamlessly to the healthy partner or deterministic `:8766/agent/pixel-audit`.
"""
from __future__ import annotations

import argparse
import base64
import http.server
import io
import json
import os
import subprocess
import sys
import threading
import time
import urllib.error
import urllib.request
from pathlib import Path
from typing import Any

from PIL import Image, ImageDraw

TOOL_DIR = Path(__file__).resolve().parent
if str(TOOL_DIR) not in sys.path:
    sys.path.insert(0, str(TOOL_DIR))

import local_brain_trainer as lbt  # noqa: E402
import provider_quota_guard as pqg  # noqa: E402

REPO_ROOT = TOOL_DIR.parent
SESSION_LOG = REPO_ROOT / "docs" / "GEMINI_NOCA_LIVE_SESSION.jsonl"
ENV_FILE = Path.home() / ".config" / "badgym" / "ai_keys.env"

_LATEST_FRAME: dict[str, Any] = {"bytes": b"", "nocaBytes": b"", "width": 393, "height": 825, "ts": 0.0}
_FRAME_LOCK = threading.Lock()


def load_saved_keys() -> dict[str, str]:
    """Loads GEMINI_API_KEY and NVIDIA_API_KEY from env or ~/.config/badgym/ai_keys.env."""
    keys = {
        "GEMINI_API_KEY": os.environ.get("GEMINI_API_KEY", "").strip(),
        "NVIDIA_API_KEY": os.environ.get("NVIDIA_API_KEY", "").strip(),
        "OPENROUTER_API_KEY": os.environ.get("OPENROUTER_API_KEY", "").strip(),
    }
    if ENV_FILE.exists():
        for line in ENV_FILE.read_text(encoding="utf-8", errors="ignore").splitlines():
            line = line.strip()
            if not line or line.startswith("#") or "=" not in line:
                continue
            k, v = line.split("=", 1)
            k = k.strip()
            v = v.strip().strip('"').strip("'")
            if k in keys and not keys[k] and v:
                keys[k] = v
                os.environ[k] = v
    return keys


def _http_json(method: str, url: str, payload: dict[str, Any] | None = None, *, headers: dict[str, str] | None = None, timeout: float = 15.0) -> dict[str, Any]:
    data = json.dumps(payload).encode("utf-8") if payload is not None else None
    hdrs = {"Content-Type": "application/json"}
    if headers:
        hdrs.update(headers)
    req = urllib.request.Request(url, data=data, headers=hdrs, method=method)
    try:
        with urllib.request.urlopen(req, timeout=timeout) as resp:
            raw = resp.read().decode("utf-8", errors="replace")
            return json.loads(raw) if raw.strip() else {"ok": True}
    except urllib.error.HTTPError as exc:
        body = exc.read().decode("utf-8", errors="replace")
        return {"ok": False, "httpStatus": exc.code, "error": body[:500]}
    except Exception as exc:
        return {"ok": False, "error": str(exc)}


def noca_grid_to_dp(nx: float, ny: float, *, width: int = 393, height: int = 825) -> tuple[float, float]:
    """Maps NVIDIA NOCA's normalized 0..1000 grid coordinates cleanly to phone dp."""
    x = round(max(0.0, min(1000.0, float(nx))) * float(width) / 1000.0, 1)
    y = round(max(0.0, min(1000.0, float(ny))) * float(height) / 1000.0, 1)
    return x, y


def render_noca_grid_frame(png_bytes: bytes) -> bytes:
    """Overlays lightweight 0..1000 NOCA coordinate guides for desktop/VLM cast."""
    im = Image.open(io.BytesIO(png_bytes)).convert("RGB")
    im.thumbnail((720, 1280), Image.Resampling.LANCZOS)
    draw = ImageDraw.Draw(im)
    w, h = im.size
    for frac in (200, 400, 500, 600, 800):
        x = int(w * frac / 1000.0)
        y = int(h * frac / 1000.0)
        draw.line([(x, 0), (x, h)], fill=(56, 189, 248), width=1)
        draw.line([(0, y), (w, y)], fill=(56, 189, 248), width=1)
        draw.text((x + 3, 4), f"{frac}", fill=(250, 204, 21))
        draw.text((4, y + 3), f"{frac}", fill=(250, 204, 21))
    buf = io.BytesIO()
    im.save(buf, format="JPEG", quality=82)
    return buf.getvalue()


def _detect_adb_serial(preferred: str = "") -> str:
    if preferred:
        return preferred
    try:
        out = subprocess.run(["adb", "devices"], capture_output=True, text=True, timeout=5).stdout
        for line in out.splitlines()[1:]:
            parts = line.split()
            if len(parts) >= 2 and parts[1] == "device":
                return parts[0]
    except Exception:
        pass
    return "localhost:41177"


def grab_mobile_frame(base_url: str = "http://127.0.0.1:8766", adb_serial: str = "") -> dict[str, Any]:
    """Captures crisp mobile frame via :8766 full-screenshot or auto-detected ADB screencap."""
    raw = b""
    source = "none"
    serial = _detect_adb_serial(adb_serial)
    res = _http_json("GET", f"{base_url}/agent/full-screenshot?pixelRatio=1.0&format=base64", timeout=5.0)
    if res.get("ok") and res.get("pngBase64"):
        try:
            raw = base64.b64decode(str(res["pngBase64"]))
            source = "8766_full"
        except Exception:
            raw = b""
    if not raw.startswith(b"\x89PNG"):
        try:
            pr = subprocess.run(["adb", "-s", serial, "exec-out", "screencap", "-p"], capture_output=True, timeout=10)
            if pr.returncode == 0 and pr.stdout.startswith(b"\x89PNG"):
                raw = pr.stdout
                source = "adb_screencap"
        except Exception:
            pass
    if not raw.startswith(b"\x89PNG"):
        return {"ok": False, "error": "Unable to grab mobile frame"}

    im = Image.open(io.BytesIO(raw)).convert("RGB")
    buf = io.BytesIO()
    im.thumbnail((720, 1280), Image.Resampling.LANCZOS)
    im.save(buf, format="JPEG", quality=82)
    jpg_bytes = buf.getvalue()
    noca_jpg = render_noca_grid_frame(raw)
    with _FRAME_LOCK:
        _LATEST_FRAME["bytes"] = jpg_bytes
        _LATEST_FRAME["nocaBytes"] = noca_jpg
        _LATEST_FRAME["ts"] = time.time()
    return {"ok": True, "source": source, "jpgBytes": jpg_bytes, "nocaJpgBytes": noca_jpg}


class _ScreencastHandler(http.server.BaseHTTPRequestHandler):
    def log_message(self, format: str, *args: Any) -> None:
        return

    def do_GET(self) -> None:
        if self.path in ("/", "/noca-view"):
            html = (
                "<!doctype html><html><head><title>BAD GYM NOCA Mobile Cast</title>"
                "<style>body{margin:0;background:#0b1220;color:#e2e8f0;font-family:sans-serif;text-align:center}"
                "img{max-height:94vh;border:2px solid #38bdf8;border-radius:14px;margin-top:8px}</style></head>"
                "<body><div>NVIDIA NOCA 0-1000 Mobile Screencast Monitor (:8788)</div>"
                "<img id='s' src='/noca-grid.jpg'/>"
                "<script>setInterval(()=>{document.getElementById('s').src='/noca-grid.jpg?t='+Date.now()},1000)</script>"
                "</body></html>"
            ).encode("utf-8")
            self.send_response(200)
            self.send_header("Content-Type", "text/html; charset=utf-8")
            self.end_headers()
            self.wfile.write(html)
            return
        if self.path.startswith("/screen.jpg") or self.path.startswith("/noca-grid.jpg"):
            with _FRAME_LOCK:
                body = _LATEST_FRAME["nocaBytes"] if "noca-grid" in self.path else _LATEST_FRAME["bytes"]
            if not body:
                self.send_response(404)
                self.end_headers()
                return
            self.send_response(200)
            self.send_header("Content-Type", "image/jpeg")
            self.send_header("Cache-Control", "no-store")
            self.end_headers()
            self.wfile.write(body)
            return
        self.send_response(404)
        self.end_headers()


def start_cast_server(port: int = 8788) -> http.server.ThreadingHTTPServer:
    srv = http.server.ThreadingHTTPServer(("127.0.0.1", port), _ScreencastHandler)
    t = threading.Thread(target=srv.serve_forever, daemon=True)
    t.start()
    return srv


def _parse_json_reply(txt: str) -> dict[str, Any]:
    cleaned = txt.strip()
    if cleaned.startswith("```"):
        cleaned = cleaned.strip("`")
        if cleaned.startswith("json"):
            cleaned = cleaned[4:].strip()
    if cleaned.startswith("{"):
        return json.loads(cleaned)
    return {"raw": txt}


def ask_gemini_vision(jpg_bytes: bytes, prompt: str, api_key: str) -> dict[str, Any]:
    """Queries Google Gemini Flash Multimodal API directly with mobile screencast frame."""
    if not api_key:
        return {"ok": False, "error": "GEMINI_API_KEY missing"}
    models = (
        os.environ.get("BADGYM_GEMINI_VISION_MODEL", "gemini-3.5-flash-lite"),
        "gemini-flash-latest",
    )
    payload = {
        "contents": [{
            "parts": [
                {"text": prompt},
                {"inline_data": {"mime_type": "image/jpeg", "data": base64.b64encode(jpg_bytes).decode("ascii")}},
            ]
        }],
        "generationConfig": {"temperature": 0.15, "responseMimeType": "application/json"},
    }
    last_err = "unknown"
    for model in models:
        url = f"https://generativelanguage.googleapis.com/v1beta/models/{model}:generateContent"
        res = _http_json("POST", url, payload, headers={"x-goog-api-key": api_key}, timeout=35.0)
        try:
            txt = res["candidates"][0]["content"]["parts"][0]["text"]
            return {"ok": True, "engine": model, "decision": _parse_json_reply(txt)}
        except Exception:
            last_err = res.get("error") or str(res)[:240]
    return {"ok": False, "engine": models[0], "error": last_err}


def _extract_nim_decision(res: dict[str, Any]) -> dict[str, Any] | None:
    try:
        msg = res["choices"][0]["message"]
        txt = str(msg.get("content") or msg.get("reasoning_content") or "").strip()
        if not txt:
            return None
        start = txt.find("{")
        end = txt.rfind("}")
        if start != -1 and end > start:
            return _parse_json_reply(txt[start : end + 1])
        return _parse_json_reply(txt)
    except Exception:
        return None


def ask_nvidia_noca_vl(
    noca_jpg_bytes: bytes,
    prompt: str,
    api_key: str,
    *,
    scene_context: str = "",
) -> dict[str, Any]:
    """Queries NVIDIA NIM Nemotron-VL over NOCA 0..1000 cast frame, with 503-safe scene fallback."""
    if not api_key:
        return {"ok": False, "error": "NVIDIA_API_KEY missing"}
    url = "https://integrate.api.nvidia.com/v1/chat/completions"
    hdrs = {"Authorization": f"Bearer {api_key}"}
    primary_vl = os.environ.get("BADGYM_NVIDIA_VL_MODEL", "nvidia/nemotron-3.5-super-vl-120b-a12b")
    b64 = base64.b64encode(noca_jpg_bytes).decode("ascii")

    # 1) Direct Multimodal Vision attempt (passes raw NOCA gridded pixels to Nemotron-VL)
    vl_payload = {
        "model": primary_vl,
        "messages": [{
            "role": "user",
            "content": [
                {"type": "text", "text": prompt},
                {"type": "image_url", "image_url": {"url": f"data:image/jpeg;base64,{b64}"}},
            ],
        }],
        "temperature": 0.15,
        "max_tokens": 2400,
    }
    res = _http_json("POST", url, vl_payload, headers=hdrs, timeout=45.0)
    dec = _extract_nim_decision(res)
    if dec is not None:
        return {"ok": True, "engine": f"{primary_vl} (vision)", "decision": dec}

    # 2) Graceful fallback when NIM upstream image safety (HTTP 503) is degraded:
    # feed live Gemini visual scene + spatial-map telemetry to Nemotron reasoning models.
    err_str = str(res.get("error") or res)[:240]
    grounded_prompt = (
        f"{prompt}\n\nLIVE PHONE SCENE CONTEXT (because upstream NIM image safety returned {res.get('httpStatus', 'err')}):\n"
        f"{scene_context or 'No visual context supplied; analyze layout IDs cleanly.'}"
    )
    for model in (primary_vl, "nvidia/nemotron-3-ultra-550b-a55b"):
        txt_payload = {
            "model": model,
            "messages": [
                {"role": "system", "content": "Think very briefly (<=3 sentences) then output ONLY one valid JSON object. No markdown."},
                {"role": "user", "content": grounded_prompt},
            ],
            "temperature": 0.15,
            "max_tokens": 2400,
        }
        r2 = _http_json("POST", url, txt_payload, headers=hdrs, timeout=45.0)
        d2 = _extract_nim_decision(r2)
        if d2 is not None:
            return {"ok": True, "engine": f"{model} (noca-scene)", "visionFallbackReason": err_str[:120], "decision": d2}
        err_str = str(r2.get("error") or r2)[:240]
    return {"ok": False, "engine": primary_vl, "error": err_str}


def run_hybrid_screencast_cycle(
    *,
    base_url: str = "http://127.0.0.1:8766",
    adb_serial: str = "",
    goal: str = "Observe live screen and eliminate UI clutter/contrast/overlap defects",
    cycles: int = 3,
    interval_sec: float = 2.0,
) -> dict[str, Any]:
    """Runs continuous Gemini + NOCA dual-vision inspection loop with multi-cursor sync."""
    keys = load_saved_keys()
    frame = grab_mobile_frame(base_url, adb_serial)
    if not frame.get("ok"):
        return frame

    spatial = _http_json("GET", f"{base_url}/agent/spatial-map", timeout=8.0)
    vp = spatial.get("viewport") or {"width": 393, "height": 825}
    vw, vh = int(vp.get("width") or 393), int(vp.get("height") or 825)

    prompt = (
        f"You are inspecting the live BAD GYM mobile dashboard ({vw}x{vh}dp). Goal: {goal}. "
        "Valid IDs: PassFrame, CheckIn, CheckIn:Title, Freeze, Freeze:Title, Info:Name, Info:Badge, Info:Age, Info:Gender, "
        "Pay+Promo, Pay+Promo:Label, Pay+Promo:Val, Pay+Promo:OfferLead, Progress, Progress:Days, Progress:Pct, "
        "Attend, Attend:Val, Workout, Workout:Val, PayKPI, PayKPI:Val, Body, Body:Val. "
        "Valid dpEdit fields ONLY: id or targets (list), bgColor, borderColor, textColor (#RRGGBB hex), "
        "clearBorder (bool), borderWidth (0..4), borderRadius (6..28), frostBlur (0..24), glassOpacity (0.1..1.0), opacity (0.1..1.0), "
        "fontFamily (PlusJakartaSans|SpaceGrotesk|Outfit|Poppins|Sora|Montserrat|PlayfairDisplay|gf:Orbitron), "
        "fontSizeDelta (-4..8), letterSpacingDelta (-1..4), fontWeightLevel (0..3), paddingDelta (0..12). "
        'Reply ONLY strict JSON: {"summary":"...","targetId":"...","nx":500,"ny":300,"dpEdits":[{"targets":["Pay+Promo:Label","Pay+Promo:Val"],"textColor":"#09111E"}],"thought":"..."}'
    )
    history: list[dict[str, Any]] = []
    for c in range(1, max(1, cycles) + 1):
        frame = grab_mobile_frame(base_url, adb_serial)
        if not frame.get("ok"):
            break

        gem = ask_gemini_vision(frame["jpgBytes"], prompt, keys["GEMINI_API_KEY"])
        aud_snap = _http_json("GET", f"{base_url}/agent/pixel-audit", timeout=10.0)
        sp_snap = aud_snap.get("spatial") or {}
        px_snap = aud_snap.get("pixels") or {}
        low_snap = [
            f"{f.get('elementId')}:{f.get('measuredContrast')}"
            for f in (px_snap.get("findings") or [])
            if not f.get("passed")
        ]
        gem_summary = ""
        if gem.get("ok") and isinstance(gem.get("decision"), dict):
            gd = gem["decision"]
            gem_summary = f"GeminiVision observed: {gd.get('summary') or gd.get('thought') or ''} (target={gd.get('targetId')}, nx={gd.get('nx')}, ny={gd.get('ny')})"
        scene_ctx = (
            f"{gem_summary}\n"
            f"PixelAudit: checked={px_snap.get('checked')}, failures={px_snap.get('failures')}, lowContrast={low_snap}, "
            f"overlaps={sp_snap.get('overlapCount')}, occlusions={sp_snap.get('occlusionCount')}"
        ).strip()

        noca = ask_nvidia_noca_vl(frame["nocaJpgBytes"], prompt, keys["NVIDIA_API_KEY"], scene_context=scene_ctx)

        engines_used: list[str] = []
        participants: list[tuple[str, str, dict[str, Any]]] = []
        if gem.get("ok") and isinstance(gem.get("decision"), dict):
            engines_used.append(gem.get("engine") or "gemini-live")
            participants.append(("GeminiVisionBot", "GEMINI-VISION", gem["decision"]))
        if noca.get("ok") and isinstance(noca.get("decision"), dict):
            engines_used.append(noca.get("engine") or "nvidia-noca-vl")
            participants.append(("NocaNemotronBot", "NVIDIA-NOCA", noca["decision"]))

        if participants:
            applied_edits = []
            primary_tid = str(participants[0][2].get("targetId") or "PassFrame")
            primary_xy = [0.0, 0.0]
            thoughts = []
            for idx, (bot_id, role_tag, dec) in enumerate(participants):
                nx = float(dec.get("nx") or (420.0 if idx == 0 else 580.0))
                ny = float(dec.get("ny") or (280.0 if idx == 0 else 360.0))
                dx_dp, dy_dp = noca_grid_to_dp(nx, ny, width=vw, height=vh)
                if idx == 0:
                    primary_xy = [dx_dp, dy_dp]
                tid = str(dec.get("targetId") or "PassFrame")
                thought = str(dec.get("thought") or dec.get("summary") or "Inspecting UI")
                thoughts.append(f"{role_tag}: {thought}")
                _http_json("POST", f"{base_url}/agent/cursor-event", {
                    "botId": bot_id,
                    "role": role_tag,
                    "targetElementId": tid,
                    "x": dx_dp,
                    "y": dy_dp,
                    "phase": "editing",
                    "thought": thought[:120],
                    "ttl": 4,
                })
                edits = list(dec.get("dpEdits") or [])
                if isinstance(dec.get("dpEdit"), dict) and (dec["dpEdit"].get("id") or dec["dpEdit"].get("targets")):
                    edits.append(dec["dpEdit"])
                for raw_ed in edits:
                    if isinstance(raw_ed, dict) and (raw_ed.get("id") or raw_ed.get("targets")):
                        ed = dict(raw_ed)
                        if "backgroundColor" in ed and "bgColor" not in ed:
                            ed["bgColor"] = ed.pop("backgroundColor")
                        # Guard: never paint opaque bgColor directly onto leaf text elements
                        # (DebugBoundsTag overlay covers text glyphs when bgColor is set on leaf text IDs).
                        targets = list(ed.get("targets") or ([] if not ed.get("id") else [ed.get("id")]))
                        text_suffixes = (":Days", ":Pct", ":Val", ":Title", ":Label", ":Name", ":Age", ":Gender", ":Badge", ":Sub", ":Date", ":Due", ":Left", ":Time", ":OfferLead", ":OfferVal")
                        if ed.get("bgColor") and any(str(t).endswith(text_suffixes) for t in targets):
                            card_targets = [t for t in targets if not str(t).endswith(text_suffixes)]
                            text_targets = [t for t in targets if str(t).endswith(text_suffixes)]
                            if card_targets:
                                ed_card = {**ed, "targets": card_targets}
                                ed_card.pop("id", None)
                                res = _http_json("POST", f"{base_url}/agent/dp-edit", ed_card)
                                applied_edits.append({"by": bot_id, "edit": ed_card, "ok": res.get("ok", False)})
                            if text_targets:
                                ed_txt = {k: v for k, v in ed.items() if k not in ("bgColor", "bg", "bgColorValue", "id", "targets")}
                                ed_txt["targets"] = text_targets
                                ed_txt["clearBg"] = True
                                res = _http_json("POST", f"{base_url}/agent/dp-edit", ed_txt)
                                applied_edits.append({"by": bot_id, "edit": ed_txt, "ok": res.get("ok", False)})
                            continue
                        res = _http_json("POST", f"{base_url}/agent/dp-edit", ed)
                        applied_edits.append({"by": bot_id, "edit": ed, "ok": res.get("ok", False)})
            rec = {
                "cycle": c,
                "engines": engines_used,
                "targetId": primary_tid,
                "xy": primary_xy,
                "appliedEdits": applied_edits,
                "thought": " | ".join(thoughts),
            }
        else:
            # Deterministic pixel-audit fallback when remote vision keys are absent/exhausted
            aud = _http_json("GET", f"{base_url}/agent/pixel-audit", timeout=15.0)
            sp = aud.get("spatial") or {}
            px = aud.get("pixels") or {}
            low = [f for f in (px.get("findings") or []) if not f.get("passed")]
            rec = {
                "cycle": c,
                "engines": ["local_pixel_fallback"],
                "geminiStatus": gem.get("error"),
                "nocaStatus": noca.get("error"),
                "overlaps": sp.get("overlapCount"),
                "occlusions": sp.get("occlusionCount"),
                "lowContrastCount": len(low),
            }
            if low:
                bad_id = str(low[0].get("elementId") or "PassFrame")
                _http_json("POST", f"{base_url}/agent/cursor-event", {
                    "botId": "local_audit_cursor",
                    "role": "LocalVisionAudit",
                    "targetElementId": bad_id,
                    "phase": "editing",
                    "thought": f"Auto-fixing contrast on {bad_id}",
                    "ttl": 10,
                })
                _http_json("POST", f"{base_url}/agent/dp-edit", {"id": bad_id, "textColor": "#FFFFFF", "bgColor": "#0F172A"})

        lbt.train_from_event(
            prompt=goal,
            target_element=str(rec.get("targetId") or "PassFrame"),
            action_op="hybrid_screencast",
            model_id=",".join(rec["engines"]),
        )
        history.append(rec)
        with SESSION_LOG.open("a", encoding="utf-8") as fh:
            fh.write(json.dumps({"ts": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()), **rec}) + "\n")
        if c < cycles:
            time.sleep(interval_sec)

    return {
        "ok": True,
        "keysPresent": {k: bool(v) for k, v in keys.items()},
        "cyclesRun": len(history),
        "history": history,
    }


def main() -> int:
    ap = argparse.ArgumentParser(description="Hybrid Gemini Live + NVIDIA NOCA Mobile Screencast Bridge")
    ap.add_argument("--serve-cast", action="store_true", help="Serve live NOCA 0..1000 mobile mirror on :8788")
    ap.add_argument("--cycles", type=int, default=2)
    ap.add_argument("--interval", type=float, default=1.5)
    ap.add_argument("--goal", default="Inspect mobile dashboard visually & coordinate multi-cursor refinements")
    args = ap.parse_args()
    srv = start_cast_server(8788) if args.serve_cast else None
    try:
        res = run_hybrid_screencast_cycle(goal=args.goal, cycles=args.cycles, interval_sec=args.interval)
        print(json.dumps(res, indent=2, ensure_ascii=False))
        return 0 if res.get("ok") else 1
    finally:
        if srv:
            srv.shutdown()


if __name__ == "__main__":
    raise SystemExit(main())
