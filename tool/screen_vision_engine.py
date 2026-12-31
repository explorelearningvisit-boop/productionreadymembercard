#!/usr/bin/env python3
"""Multi-Region Screen Vision Engine for BAD GYM (299 BADGYM).

Combines Pillow 13.0.0 pixel analytics (plus pure-stdlib PNG fallback) with live
`:8766/agent/spatial-map` bounding geometry so AI agents detect:
  1. Localized corner/clipping defects via N x M tile SSIM (no dilution bug).
  2. Real WCAG P10/P90 pixel contrast & 2px boundary clip energy per widget.
  3. Sibling box overlaps & open-drawer/toolbar occlusions + auto defect crops.
"""
from __future__ import annotations

import json
import math
import struct
import zlib
from pathlib import Path
from typing import Any

try:
    from PIL import Image, ImageChops, ImageFilter, ImageStat  # type: ignore
    HAS_PIL = True
except Exception:
    HAS_PIL = False

import vision_region_diff as _vrd


def _read_png_rgb_fallback(path: str | Path) -> tuple[int, int, bytes]:
    """Minimal pure-stdlib PNG RGB reader fallback when Pillow is absent."""
    raw = Path(path).read_bytes()
    if raw[:8] != b"\x89PNG\r\n\x1a\n":
        raise ValueError("Not a PNG file")
    pos = 8
    width = height = 0
    color_type = 2
    idat = bytearray()
    while pos + 8 <= len(raw):
        length = struct.unpack(">I", raw[pos : pos + 4])[0]
        ctype = raw[pos + 4 : pos + 8]
        chunk = raw[pos + 8 : pos + 8 + length]
        pos += 12 + length
        if ctype == b"IHDR":
            width, height, _depth, color_type = struct.unpack(">IIBB", chunk[:10])
        elif ctype == b"IDAT":
            idat.extend(chunk)
        elif ctype == b"IEND":
            break
    bpp = 4 if color_type == 6 else 3
    decomp = zlib.decompress(bytes(idat))
    stride = width * bpp
    out = bytearray(width * height * 3)
    prev = bytearray(stride)
    idx = 0
    for y in range(height):
        filt = decomp[idx]
        idx += 1
        row = bytearray(decomp[idx : idx + stride])
        idx += stride
        if filt == 1:
            for x in range(bpp, stride):
                row[x] = (row[x] + row[x - bpp]) & 0xFF
        elif filt == 2:
            for x in range(stride):
                row[x] = (row[x] + prev[x]) & 0xFF
        elif filt == 3:
            for x in range(stride):
                a = row[x - bpp] if x >= bpp else 0
                row[x] = (row[x] + ((a + prev[x]) >> 1)) & 0xFF
        elif filt == 4:
            for x in range(stride):
                a = row[x - bpp] if x >= bpp else 0
                b = prev[x]
                c = prev[x - bpp] if x >= bpp else 0
                p = a + b - c
                pa, pb, pc = abs(p - a), abs(p - b), abs(p - c)
                pr = a if pa <= pb and pa <= pc else (b if pb <= pc else c)
                row[x] = (row[x] + pr) & 0xFF
        prev = row
        for x in range(width):
            out[(y * width + x) * 3 : (y * width + x) * 3 + 3] = row[x * bpp : x * bpp + 3]
    return width, height, bytes(out)


def _srgb_lum(r: int, g: int, b: int) -> float:
    def _lin(ch: int) -> float:
        c = ch / 255.0
        return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4

    return 0.2126 * _lin(r) + 0.7152 * _lin(g) + 0.0722 * _lin(b)


def _image_data(im: Image.Image) -> list:
    fn = getattr(im, "get_flattened_data", None)
    return list(fn() if callable(fn) else im.getdata())


def _tile_ssim(tile_a: Image.Image, tile_b: Image.Image) -> float:
    ga = _image_data(tile_a)
    gb = _image_data(tile_b)
    n = len(ga)
    if n == 0:
        return 1.0
    mu_a = sum(ga) / n
    mu_b = sum(gb) / n
    var_a = sum((x - mu_a) ** 2 for x in ga) / n
    var_b = sum((y - mu_b) ** 2 for y in gb) / n
    cov = sum((x - mu_a) * (y - mu_b) for x, y in zip(ga, gb)) / n
    c1, c2 = 6.5025, 58.5225
    denom = (mu_a * mu_a + mu_b * mu_b + c1) * (var_a + var_b + c2)
    if denom <= 0:
        return 1.0
    return max(-1.0, min(1.0, ((2.0 * mu_a * mu_b + c1) * (2.0 * cov + c2)) / denom))


def grid_ssim_compare(
    before_path: str | Path,
    after_path: str | Path,
    *,
    tile_grid: tuple[int, int] = (8, 8),
    ssim_threshold: float = 0.94,
) -> dict[str, Any]:
    if not HAS_PIL:
        wa, ha, ba = _read_png_rgb_fallback(before_path)
        wb, hb, bb = _read_png_rgb_fallback(after_path)
        if (wa, ha) != (wb, hb) or len(ba) != len(bb):
            return {"ok": True, "changed": True, "fallback": "stdlib", "min_tile_ssim": 0.0}
        diff_sum = sum(abs(x - y) for x, y in zip(ba, bb)) / max(1, len(ba))
        return {
            "ok": True,
            "fallback": "stdlib",
            "size": [wa, ha],
            "mean_channel_delta": round(diff_sum, 3),
            "min_tile_ssim": round(max(0.0, 1.0 - diff_sum / 128.0), 4),
            "changed": diff_sum > 0.35,
            "failing_tiles": [],
        }

    with Image.open(before_path) as _ia, Image.open(after_path) as _ib:
        a = _ia.convert("RGB")
        b = _ib.convert("RGB")
    if a.size != b.size:
        b = b.resize(a.size, Image.Resampling.BILINEAR)
    w, h = a.size
    ga = a.convert("L")
    gb = b.convert("L")
    cols, rows = max(2, tile_grid[0]), max(2, tile_grid[1])
    tw = max(4, w // cols)
    th = max(4, h // rows)

    failing: list[dict[str, Any]] = []
    min_ssim = 1.0
    max_delta = 0.0
    min_x, min_y, max_x, max_y = w, h, 0, 0

    for ty in range(rows):
        for tx in range(cols):
            x0 = tx * tw
            y0 = ty * th
            x1 = w if tx == cols - 1 else min(w, (tx + 1) * tw)
            y1 = h if ty == rows - 1 else min(h, (ty + 1) * th)
            if x1 <= x0 or y1 <= y0:
                continue
            box = (x0, y0, x1, y1)
            ta = ga.crop(box)
            tb = gb.crop(box)
            ssim = _tile_ssim(ta, tb)
            delta = sum(ImageStat.Stat(ImageChops.difference(a.crop(box), b.crop(box))).mean) / 3.0
            min_ssim = min(min_ssim, ssim)
            max_delta = max(max_delta, delta)
            if ssim < ssim_threshold or delta > 3.0:
                min_x = min(min_x, x0)
                min_y = min(min_y, y0)
                max_x = max(max_x, x1)
                max_y = max(max_y, y1)
                failing.append(
                    {
                        "tx": tx,
                        "ty": ty,
                        "x": x0,
                        "y": y0,
                        "w": x1 - x0,
                        "h": y1 - y0,
                        "ssim": round(ssim, 4),
                        "mean_delta": round(delta, 3),
                    }
                )

    mean_delta = sum(ImageStat.Stat(ImageChops.difference(a, b)).mean) / 3.0
    changed_bbox = [min_x, min_y, max_x - min_x, max_y - min_y] if failing else None
    return {
        "ok": True,
        "size": [w, h],
        "mean_channel_delta": round(mean_delta, 3),
        "max_tile_delta": round(max_delta, 3),
        "min_tile_ssim": round(min_ssim, 4),
        "changed": bool(failing) or mean_delta > 0.35,
        "changed_bbox": changed_bbox,
        "failing_tiles": failing[:16],
    }


def sample_box_contrast_and_clip(
    image_path: str | Path,
    rect_dp: dict[str, Any],
    *,
    dpr: float = 3.0,
) -> dict[str, Any]:
    if not HAS_PIL:
        return {"ok": False, "error": "Pillow not installed"}
    with Image.open(image_path) as _im:
        im = _im.convert("RGB")
    iw, ih = im.size
    x = int(float(rect_dp.get("x", 0)) * dpr)
    y = int(float(rect_dp.get("y", 0)) * dpr)
    w = max(4, int(float(rect_dp.get("w", 24)) * dpr))
    h = max(4, int(float(rect_dp.get("h", 16)) * dpr))
    x0 = max(0, x)
    y0 = max(0, y)
    x1 = min(iw, x + w)
    y1 = min(ih, y + h)
    if x1 - x0 < 3 or y1 - y0 < 3:
        return {"ok": False, "error": "Box outside image"}

    crop = im.crop((x0, y0, x1, y1))
    cw, ch = crop.size
    if cw * ch > 2500:
        crop = crop.resize((48, max(8, int(48 * ch / max(1, cw)))), Image.Resampling.BILINEAR)
    pixels = _image_data(crop)
    lums = sorted(_srgb_lum(r, g, b) for (r, g, b) in pixels)
    p02 = lums[max(0, int(len(lums) * 0.02))]
    p98 = lums[min(len(lums) - 1, int(len(lums) * 0.98))]
    contrast = (p98 + 0.05) / (p02 + 0.05)

    # Edge energy on perimeter strip hints at text/artwork being cleanly sliced
    edges = crop.convert("L").filter(ImageFilter.FIND_EDGES)
    ew, eh = edges.size
    epx = _image_data(edges)
    border_vals: list[int] = []
    for yy in range(eh):
        for xx in range(ew):
            if xx in (0, ew - 1) or yy in (0, eh - 1):
                border_vals.append(epx[yy * ew + xx])
    border_energy = (sum(border_vals) / max(1, len(border_vals))) / 255.0
    return {
        "ok": True,
        "contrast": round(contrast, 2),
        "p02Lum": round(p02, 3),
        "p98Lum": round(p98, 3),
        # Legacy keys kept for older callers; values are now true P02/P98.
        "p10Lum": round(p02, 3),
        "p90Lum": round(p98, 3),
        "borderClipScore": round(border_energy, 3),
    }


def _find_box_overlaps(elements: dict[str, Any]) -> list[dict[str, Any]]:
    items = []
    for eid, box in elements.items():
        if ":" in eid or eid.endswith("Art") or eid == "PromoGfx":
            continue
        if eid in ("PassFrame", "Info", "KPIStats", "KPIStats:StageBg", "TopActionRow", "Progress"):
            continue
        w = float(box.get("w", 0))
        h = float(box.get("h", 0))
        if w <= 2 or h <= 2:
            continue
        items.append((eid, float(box.get("x", 0)), float(box.get("y", 0)), w, h))

    overlaps = []
    for i in range(len(items)):
        id_a, ax, ay, aw, ah = items[i]
        for j in range(i + 1, len(items)):
            id_b, bx, by, bw, bh = items[j]
            ix = max(0.0, min(ax + aw, bx + bw) - max(ax, bx))
            iy = max(0.0, min(ay + ah, by + bh) - max(ay, by))
            if ix > 4.0 and iy > 4.0:
                ratio = (ix * iy) / max(1.0, min(aw * ah, bw * bh))
                if ratio >= 0.08:
                    overlaps.append({"a": id_a, "b": id_b, "ratio": round(ratio, 3)})
    return overlaps


def audit_screen_with_spatial_map(
    image_path: str | Path,
    spatial_map: dict[str, Any],
    *,
    out_crop_dir: str | Path | None = None,
) -> dict[str, Any]:
    if not HAS_PIL:
        return {"ok": False, "error": "Pillow not installed"}
    with Image.open(image_path) as im:
        iw, _ih = im.size
    elements = spatial_map.get("elements") or {}
    vp_w = float((spatial_map.get("viewport") or {}).get("width") or 393.0)
    dpr = max(1.0, iw / max(1.0, vp_w))

    pixel_contrast_failures: list[dict[str, Any]] = []
    boundary_clips: list[dict[str, Any]] = []
    occluded: list[dict[str, Any]] = []
    defect_crops: list[str] = []

    for eid, box in elements.items():
        if box.get("occludedBy"):
            occluded.append({"id": eid, "occludedBy": box["occludedBy"]})
            continue
        if ":" in eid or eid.endswith("Label") or eid.endswith("Val") or eid.endswith("Title"):
            sample = sample_box_contrast_and_clip(image_path, box, dpr=dpr)
            if sample.get("ok"):
                if sample["contrast"] < 3.0:
                    pixel_contrast_failures.append({"id": eid, **sample})
                if sample["borderClipScore"] > 0.42:
                    boundary_clips.append({"id": eid, **sample})
                    if out_crop_dir:
                        crop_file = Path(out_crop_dir) / f"defect_{eid.replace(':', '_')}.png"
                        c = _vrd.crop_region(
                            image_path,
                            crop_file,
                            x=int(box.get("x", 0)),
                            y=int(box.get("y", 0)),
                            w=int(box.get("w", 40)),
                            h=int(box.get("h", 24)),
                            dpr=dpr,
                        )
                        if c.get("ok"):
                            defect_crops.append(str(crop_file))

    overlaps = _find_box_overlaps(elements)
    penalty = (
        len(pixel_contrast_failures) * 8
        + len(overlaps) * 10
        + len(boundary_clips) * 4
    )
    score = max(10, min(100, 100 - penalty))
    return {
        "ok": True,
        "score": score,
        "dpr": round(dpr, 2),
        "elementCount": len(elements),
        "pixelContrastFailures": pixel_contrast_failures,
        "boundaryClipSuspects": boundary_clips,
        "geometryOverlaps": overlaps,
        "occludedElements": occluded,
        "defectCrops": defect_crops,
    }


def verify_before_after(
    before_img: str | Path,
    after_img: str | Path,
    before_map: dict[str, Any] | None = None,
    after_map: dict[str, Any] | None = None,
    *,
    target_id: str | None = None,
) -> dict[str, Any]:
    tile_diff = grid_ssim_compare(before_img, after_img)
    b_elems = (before_map or {}).get("elements") or {}
    a_elems = (after_map or {}).get("elements") or {}
    b_overlaps = len(_find_box_overlaps(b_elems))
    a_overlaps = len(_find_box_overlaps(a_elems))
    b_occl = sum(1 for v in b_elems.values() if isinstance(v, dict) and v.get("occludedBy"))
    a_occl = sum(1 for v in a_elems.values() if isinstance(v, dict) and v.get("occludedBy"))

    b_contrast_fail = 0
    a_contrast_fail = 0
    if before_map and Path(before_img).exists():
        b_audit = audit_screen_with_spatial_map(before_img, before_map)
        b_contrast_fail = len(b_audit.get("pixelContrastFailures") or [])
    if after_map and Path(after_img).exists():
        a_audit = audit_screen_with_spatial_map(after_img, after_map)
        a_contrast_fail = len(a_audit.get("pixelContrastFailures") or [])

    new_overlaps = max(0, a_overlaps - b_overlaps)
    new_occlusions = max(0, a_occl - b_occl)
    contrast_regressions = max(0, a_contrast_fail - b_contrast_fail)
    target_changed = bool(tile_diff.get("changed"))
    passed = (
        new_overlaps == 0
        and contrast_regressions == 0
        and tile_diff.get("ok", False)
    )
    return {
        "ok": True,
        "passed": passed,
        "targetId": target_id,
        "targetChanged": target_changed,
        "newOverlaps": new_overlaps,
        "newOcclusions": new_occlusions,
        "contrastRegressions": contrast_regressions,
        "minTileSsim": tile_diff.get("min_tile_ssim", 1.0),
        "maxTileDelta": tile_diff.get("max_tile_delta", 0.0),
        "tileDiff": tile_diff,
    }
