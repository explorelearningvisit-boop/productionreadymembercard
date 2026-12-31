#!/usr/bin/env python3
"""Targeted Region-Crop & Pixel Delta Verifier (Phase 4 / Part 6 & Part 12).

Uses measured element bounds (`[x, y, w, h]`) to crop ONLY the edited widget
from before/after screenshots, minimizing cloud vision token cost (~70-85%
smaller uploads) and verifying real visual change locally!
"""
from __future__ import annotations

import argparse
import json
from pathlib import Path

try:
    from PIL import Image, ImageChops, ImageStat  # type: ignore
    HAS_PIL = True
except Exception:
    HAS_PIL = False


def crop_region(
    image_path: str | Path,
    out_path: str | Path,
    *,
    x: int,
    y: int,
    w: int,
    h: int,
    dpr: float = 3.0,
    pad_dp: int = 8,
) -> dict:
    if not HAS_PIL:
        return {"ok": False, "error": "Pillow not installed"}
    im = Image.open(image_path).convert("RGBA")
    iw, ih = im.size
    left = max(0, int((x - pad_dp) * dpr))
    top = max(0, int((y - pad_dp) * dpr))
    right = min(iw, int((x + w + pad_dp) * dpr))
    bottom = min(ih, int((y + h + pad_dp) * dpr))
    if right <= left or bottom <= top:
        return {"ok": False, "error": "Invalid crop bounds"}
    cropped = im.crop((left, top, right, bottom))
    Path(out_path).parent.mkdir(parents=True, exist_ok=True)
    cropped.save(out_path)
    return {
        "ok": True,
        "full_size": [iw, ih],
        "crop_size": list(cropped.size),
        "area_pct": round((cropped.size[0] * cropped.size[1]) / max(1, iw * ih) * 100.0, 2),
        "out": str(out_path),
    }


def compare_regions(before_path: str | Path, after_path: str | Path) -> dict:
    if not HAS_PIL:
        return {"ok": False, "error": "Pillow not installed"}
    a = Image.open(before_path).convert("RGB")
    b = Image.open(after_path).convert("RGB")
    if a.size != b.size:
        b = b.resize(a.size)
    diff = ImageChops.difference(a, b)
    stat = ImageStat.Stat(diff)
    mean_delta = sum(stat.mean) / 3.0
    res = {
        "ok": True,
        "size": list(a.size),
        "mean_channel_delta": round(mean_delta, 3),
        "changed": mean_delta > 0.35,
    }
    try:
        import screen_vision_engine as _sve

        grid = _sve.grid_ssim_compare(before_path, after_path)
        if grid.get("ok"):
            res["min_tile_ssim"] = grid.get("min_tile_ssim", 1.0)
            res["max_tile_delta"] = grid.get("max_tile_delta", 0.0)
            res["changed_bbox"] = grid.get("changed_bbox")
            res["changed"] = bool(grid.get("changed") or res["changed"])
    except Exception:
        pass
    return res


if __name__ == "__main__":
    ap = argparse.ArgumentParser(description="Targeted element region cropper & diff verifier")
    ap.add_argument("--image", required=True)
    ap.add_argument("--out", required=True)
    ap.add_argument("--x", type=int, required=True)
    ap.add_argument("--y", type=int, required=True)
    ap.add_argument("--w", type=int, required=True)
    ap.add_argument("--h", type=int, required=True)
    ap.add_argument("--dpr", type=float, default=3.0)
    args = ap.parse_args()
    print(json.dumps(crop_region(args.image, args.out, x=args.x, y=args.y, w=args.w, h=args.h, dpr=args.dpr), indent=2))
