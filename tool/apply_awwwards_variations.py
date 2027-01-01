#!/usr/bin/env python3
"""Applies 4 distinct Awwwards / MotionSites-inspired variations live to BAD GYM Studio (:8766)."""
from __future__ import annotations

import argparse
import base64
import json
import os
import time
import urllib.request
from pathlib import Path
from typing import Any

DEFAULT_AGENT = os.environ.get("BADGYM_AGENT_URL", "http://127.0.0.1:8766")

VARIATIONS: dict[str, dict[str, Any]] = {
    "copperline_obsidian": {
        "name": "Copperline Gym Obsidian",
        "source": "MotionSites gym-flythrough.md + surfaces-and-buttons.md (MIT)",
        "schema": {
            "topBarTitle": "Copperline · Obsidian",
            "topBarStartHex": 0xFF1F1612,
            "topBarEndHex": 0xFF0F0B0A,
        },
        "edits": [
            {"id": "PassFrame", "bgColor": "#F214100E", "borderColor": "#FFE8B48A", "borderWidth": 1.8, "borderRadius": 22, "frostBlur": 12, "glassOpacity": 0.94, "textColor": "#FFFFFFFF", "save": True},
            {"id": "CheckIn", "bgColor": "#EB281A12", "borderColor": "#FFE8B48A", "borderWidth": 1.6, "borderRadius": 18, "frostBlur": 6, "textColor": "#FFFFFFFF", "widthScale": 0.98, "save": True},
            {"id": "Freeze", "bgColor": "#EB1D1714", "borderColor": "#BFE8B48A", "borderWidth": 1.4, "borderRadius": 18, "frostBlur": 6, "textColor": "#FFFFFFFF", "widthScale": 0.98, "save": True},
            {"id": "Info:Name", "textColor": "#FF0F172A", "fontSizeDelta": 0.5, "textFxStyle": 0, "save": True},
            {"id": "Pay+Promo", "bgColor": "#EB1F1713", "borderColor": "#FFE8B48A", "borderWidth": 1.3, "borderRadius": 16, "textColor": "#FFFFFFFF", "save": True},
            {"id": "Pay+Promo:Label", "textColor": "#FFFFFFFF", "fontSizeDelta": 0.5, "textFxStyle": 0, "save": True},
            {"id": "Progress", "bgColor": "#EB191411", "borderColor": "#FFE8B48A", "borderWidth": 1.3, "borderRadius": 16, "textColor": "#FFFFFFFF", "save": True},
            {"id": "Progress:Pct", "bgColor": "#E614100E", "textColor": "#FFFFE2C4", "borderRadius": 8, "save": True},
            {"id": "Progress:Bar", "borderRadius": 999, "save": True},
            {"id": "Attend", "bgColor": "#EB1B1512", "borderColor": "#CCE8B48A", "borderWidth": 1.4, "borderRadius": 18, "widthScale": 0.97, "save": True},
            {"id": "Attend:Trend", "bgColor": "#E614100E", "textColor": "#FFFFE2C4", "borderRadius": 999, "save": True},
            {"id": "Workout", "bgColor": "#EB1B1512", "borderColor": "#CCE8B48A", "borderWidth": 1.4, "borderRadius": 18, "widthScale": 0.97, "save": True},
            {"id": "PayKPI", "bgColor": "#EB1B1512", "borderColor": "#FFE8B48A", "borderWidth": 1.8, "borderRadius": 18, "widthScale": 0.97, "save": True},
            {"id": "Body", "bgColor": "#EB1B1512", "borderColor": "#CCE8B48A", "borderWidth": 1.4, "borderRadius": 18, "widthScale": 0.97, "save": True},
        ],
    },
    "liquid_emerald": {
        "name": "Liquid-Glass Hairline Emerald",
        "source": "MotionSites surfaces-and-buttons.md Technique 1 (MIT)",
        "schema": {
            "topBarTitle": "Liquid Emerald · Glass",
            "topBarStartHex": 0xFF064E3B,
            "topBarEndHex": 0xFF0F172A,
        },
        "edits": [
            {"id": "PassFrame", "bgColor": "#E8072326", "borderColor": "#FF10B981", "borderWidth": 2.0, "borderRadius": 26, "frostBlur": 18, "glassOpacity": 0.86, "save": True},
            {"id": "CheckIn", "bgColor": "#E0093830", "borderColor": "#FF34D399", "borderWidth": 1.8, "borderRadius": 22, "frostBlur": 8, "textColor": "#FFFFFFFF", "widthScale": 1.0, "save": True},
            {"id": "Freeze", "bgColor": "#E00B2B3E", "borderColor": "#FF38BDF8", "borderWidth": 1.6, "borderRadius": 22, "frostBlur": 8, "textColor": "#FFFFFFFF", "widthScale": 1.0, "save": True},
            {"id": "Info:Name", "textColor": "#FF064E3B", "fontSizeDelta": 0.0, "textFxStyle": 0, "save": True},
            {"id": "Pay+Promo", "bgColor": "#DE0B262C", "borderColor": "#AA34D399", "borderWidth": 1.5, "borderRadius": 18, "save": True},
            {"id": "Pay+Promo:Label", "textColor": "#FFFFFFFF", "fontSizeDelta": 0.0, "textFxStyle": 0, "save": True},
            {"id": "Progress", "bgColor": "#DE082026", "borderColor": "#FF10B981", "borderWidth": 1.5, "borderRadius": 20, "textColor": "#FFFFFFFF", "save": True},
            {"id": "Progress:Pct", "bgColor": "#E6061C20", "textColor": "#FFA7F3D0", "borderRadius": 8, "save": True},
            {"id": "Progress:Bar", "borderRadius": 999, "save": True},
            {"id": "Attend", "bgColor": "#DD082226", "borderColor": "#CC34D399", "borderWidth": 1.6, "borderRadius": 22, "widthScale": 0.99, "save": True},
            {"id": "Attend:Trend", "bgColor": "#E6062E2A", "textColor": "#FFA7F3D0", "borderRadius": 999, "save": True},
            {"id": "Workout", "bgColor": "#DD082226", "borderColor": "#CC38BDF8", "borderWidth": 1.6, "borderRadius": 22, "widthScale": 0.99, "save": True},
            {"id": "PayKPI", "bgColor": "#DD082226", "borderColor": "#FF10B981", "borderWidth": 2.0, "borderRadius": 22, "widthScale": 0.99, "save": True},
            {"id": "Body", "bgColor": "#DD082226", "borderColor": "#CC34D399", "borderWidth": 1.6, "borderRadius": 22, "widthScale": 0.99, "save": True},
        ],
    },
    "editorial_bone": {
        "name": "Editorial Bone & Forest Couture",
        "source": "MotionSites light editorial craft + Novu/Matcha palette (MIT)",
        "schema": {
            "topBarTitle": "Atelier Bone · Couture",
            "topBarStartHex": 0xFF1B4332,
            "topBarEndHex": 0xFF2D6A4F,
        },
        "edits": [
            {"id": "PassFrame", "bgColor": "#F7FAF6EE", "borderColor": "#FF1B4332", "borderWidth": 1.6, "borderRadius": 14, "frostBlur": 2, "glassOpacity": 0.96, "save": True},
            {"id": "CheckIn", "bgColor": "#FF1B4332", "borderColor": "#FF0F291E", "borderWidth": 1.4, "borderRadius": 12, "frostBlur": 0, "textColor": "#FFFFFFFF", "widthScale": 0.98, "save": True},
            {"id": "Freeze", "bgColor": "#FFFDFBF7", "borderColor": "#FF948B7B", "borderWidth": 1.4, "borderRadius": 12, "frostBlur": 0, "textColor": "#FF181614", "widthScale": 0.98, "save": True},
            {"id": "Info:Name", "textColor": "#FF181614", "fontSizeDelta": 0.5, "textFxStyle": 0, "save": True},
            {"id": "Pay+Promo", "bgColor": "#FFFDFBF7", "borderColor": "#FFB5AC9B", "borderWidth": 1.3, "borderRadius": 12, "save": True},
            {"id": "Pay+Promo:Label", "textColor": "#FF1B4332", "fontSizeDelta": 0.0, "textFxStyle": 0, "save": True},
            {"id": "Progress", "bgColor": "#FFFDFBF7", "borderColor": "#FF1B4332", "borderWidth": 1.4, "borderRadius": 12, "textColor": "#FF181614", "save": True},
            {"id": "Progress:Pct", "bgColor": "#FFFDFBF7", "textColor": "#FF1B4332", "borderRadius": 8, "save": True},
            {"id": "Progress:Bar", "borderRadius": 8, "save": True},
            {"id": "Attend", "bgColor": "#FFFDFBF7", "borderColor": "#FFB5AC9B", "borderWidth": 1.3, "borderRadius": 12, "widthScale": 0.98, "save": True},
            {"id": "Attend:Trend", "bgColor": "#FF1B4332", "textColor": "#FFFFFFFF", "borderRadius": 999, "save": True},
            {"id": "Workout", "bgColor": "#FFFDFBF7", "borderColor": "#FFB5AC9B", "borderWidth": 1.3, "borderRadius": 12, "widthScale": 0.98, "save": True},
            {"id": "PayKPI", "bgColor": "#FFFDFBF7", "borderColor": "#FF1B4332", "borderWidth": 1.7, "borderRadius": 12, "widthScale": 0.98, "save": True},
            {"id": "Body", "bgColor": "#FFFDFBF7", "borderColor": "#FFB5AC9B", "borderWidth": 1.3, "borderRadius": 12, "widthScale": 0.98, "save": True},
        ],
    },
    "cyber_bento_lime": {
        "name": "Cyber Midnight Bento & Electric Lime",
        "source": "Training Floor Graphite + Ambrel Energy Fibres (MIT)",
        "schema": {
            "topBarTitle": "Graphite Bento · Lime",
            "topBarStartHex": 0xFF0B0E14,
            "topBarEndHex": 0xFF1E293B,
        },
        "edits": [
            {"id": "PassFrame", "bgColor": "#F20B0E14", "borderColor": "#FFB6FF2B", "borderWidth": 1.8, "borderRadius": 16, "frostBlur": 10, "glassOpacity": 0.94, "save": True},
            {"id": "CheckIn", "bgColor": "#EE131A26", "borderColor": "#FFB6FF2B", "borderWidth": 1.7, "borderRadius": 14, "frostBlur": 4, "textColor": "#FFFFFFFF", "widthScale": 0.97, "save": True},
            {"id": "Freeze", "bgColor": "#EE131A26", "borderColor": "#FF38BDF8", "borderWidth": 1.5, "borderRadius": 14, "frostBlur": 4, "textColor": "#FFFFFFFF", "widthScale": 0.97, "save": True},
            {"id": "Info:Name", "textColor": "#FF0F172A", "fontSizeDelta": 0.5, "textFxStyle": 0, "save": True},
            {"id": "Pay+Promo", "bgColor": "#EC161D2B", "borderColor": "#CCB6FF2B", "borderWidth": 1.4, "borderRadius": 14, "save": True},
            {"id": "Pay+Promo:Label", "textColor": "#FFFFFFFF", "fontSizeDelta": 0.0, "textFxStyle": 0, "save": True},
            {"id": "Progress", "bgColor": "#EC151B26", "borderColor": "#FFB6FF2B", "borderWidth": 1.4, "borderRadius": 14, "textColor": "#FFFFFFFF", "save": True},
            {"id": "Progress:Pct", "bgColor": "#EB0B0E14", "textColor": "#FFB6FF2B", "borderRadius": 8, "save": True},
            {"id": "Progress:Bar", "borderRadius": 999, "save": True},
            {"id": "Attend", "bgColor": "#EB131924", "borderColor": "#AA38BDF8", "borderWidth": 1.5, "borderRadius": 14, "widthScale": 0.97, "save": True},
            {"id": "Attend:Trend", "bgColor": "#EB0B0E14", "textColor": "#FFB6FF2B", "borderRadius": 999, "save": True},
            {"id": "Workout", "bgColor": "#EB131924", "borderColor": "#AAB6FF2B", "borderWidth": 1.5, "borderRadius": 14, "widthScale": 0.97, "save": True},
            {"id": "PayKPI", "bgColor": "#EB131924", "borderColor": "#FFB6FF2B", "borderWidth": 1.9, "borderRadius": 14, "widthScale": 0.97, "save": True},
            {"id": "Body", "bgColor": "#EB131924", "borderColor": "#AA38BDF8", "borderWidth": 1.5, "borderRadius": 14, "widthScale": 0.97, "save": True},
        ],
    },
}


def _http_json(method: str, url: str, payload: dict[str, Any] | None = None, timeout: float = 6.0) -> dict[str, Any]:
    data = json.dumps(payload).encode("utf-8") if payload is not None else None
    headers = {"Content-Type": "application/json"} if payload is not None else {}
    req = urllib.request.Request(url, data=data, headers=headers, method=method)
    with urllib.request.urlopen(req, timeout=timeout) as resp:
        return json.loads(resp.read().decode("utf-8"))


def apply_variation(key: str, agent_url: str = DEFAULT_AGENT, capture_dir: Path | None = None) -> dict[str, Any]:
    spec = VARIATIONS[key]
    base = agent_url.rstrip("/")
    _http_json("POST", f"{base}/agent/ui-action", {"op": "enable_studio"}, timeout=4.0)
    if spec.get("schema"):
        _http_json("POST", f"{base}/agent/ui-schema", spec["schema"], timeout=4.0)
    applied = 0
    for ed in spec["edits"]:
        res = _http_json("POST", f"{base}/agent/dp-edit", ed, timeout=4.0)
        if res.get("ok"):
            applied += 1
    _http_json("POST", f"{base}/agent/cursors/clear", {}, timeout=3.0)
    time.sleep(0.35)
    px = _http_json("GET", f"{base}/agent/pixel-audit?pixelRatio=0.5", timeout=6.0)
    findings = (px.get("pixels") or {}).get("findings") or []
    low_contrast = [f for f in findings if isinstance(f, dict) and not f.get("passed", True)]
    out: dict[str, Any] = {
        "ok": True,
        "key": key,
        "name": spec["name"],
        "appliedEdits": applied,
        "lowContrastCount": len(low_contrast),
        "overlapCount": int((px.get("spatial") or {}).get("overlapCount") or 0),
    }
    if capture_dir is not None:
        capture_dir.mkdir(parents=True, exist_ok=True)
        sc = _http_json("GET", f"{base}/agent/full-screenshot?pixelRatio=1.0&clean=1", timeout=6.0)
        b64 = str(sc.get("pngBase64") or "")
        if b64:
            png_path = capture_dir / f"variation_{key}.png"
            png_path.write_bytes(base64.b64decode(b64))
            out["screenshot"] = str(png_path)
    return out


if __name__ == "__main__":
    ap = argparse.ArgumentParser(description="Apply Awwwards / MotionSites dashboard variations live")
    ap.add_argument("--list", action="store_true")
    ap.add_argument("--key", choices=list(VARIATIONS.keys()), default="copperline_obsidian")
    ap.add_argument("--apply-all", action="store_true")
    ap.add_argument("--capture", action="store_true")
    ap.add_argument("--url", default=DEFAULT_AGENT)
    args = ap.parse_args()
    if args.list:
        print(json.dumps({k: {"name": v["name"], "source": v["source"], "editsCount": len(v["edits"])} for k, v in VARIATIONS.items()}, indent=2))
    else:
        cap = Path(os.environ.get("TMPDIR", "/tmp")) / "badgym_variations" if args.capture else None
        if args.apply_all:
            results = [apply_variation(k, agent_url=args.url, capture_dir=cap) for k in VARIATIONS]
            print(json.dumps({"ok": True, "variations": results}, indent=2))
        else:
            print(json.dumps(apply_variation(args.key, agent_url=args.url, capture_dir=cap), indent=2))
