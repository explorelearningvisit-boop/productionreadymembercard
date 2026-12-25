"""Prepare owner reference assets without destroying opaque artwork.

Transparent source PNGs are tight-cropped into reusable cutouts. Opaque JPG/PNG
references stay untouched and are registered as backgrounds/textures because a
blind flood-fill would remove typography, products, and editorial details.

With ``--aggressive`` the script also emits a reversible experimental cutout
for every opaque source. Originals are never overwritten and the manifest marks
these variants as experimental so Studio can expose them without silently
promoting a poor segmentation result.
"""

from __future__ import annotations

import argparse
import json
from pathlib import Path

from PIL import Image
from collections import deque


def motion_hint(stem: str, has_alpha: bool) -> str:
    if has_alpha:
        return "floatY" if stem.endswith(("9439", "9440", "9443", "9444")) else "pop"
    if stem.startswith("10003389"):
        return "arcGlow"
    if stem.startswith("10003383"):
        return "parallaxSweep"
    if stem.startswith("10003382"):
        return "ribbonDrift"
    if stem.startswith("10003387"):
        return "productReveal"
    return "softFloat"


def aggressive_cutout(image: Image.Image, tolerance: float = 72.0) -> Image.Image:
    """Remove only border-connected pixels close to the averaged corner color.

    This is deliberately conservative compared with a subject-segmentation
    model: enclosed light products/text survive, while flat poster corners are
    made transparent. The original remains the canonical background asset.
    """
    rgba = image.convert("RGBA")
    pixels = rgba.load()
    w, h = rgba.size
    if w < 2 or h < 2:
        return rgba
    corners = [pixels[0, 0], pixels[w - 1, 0], pixels[0, h - 1], pixels[w - 1, h - 1]]
    cr = sum(p[0] for p in corners) / 4
    cg = sum(p[1] for p in corners) / 4
    cb = sum(p[2] for p in corners) / 4

    def is_background(x: int, y: int) -> bool:
        r, g, b, _ = pixels[x, y]
        return ((r - cr) ** 2 + (g - cg) ** 2 + (b - cb) ** 2) ** 0.5 <= tolerance

    queue = deque()
    seen = set()
    for x in range(w):
        queue.extend(((x, 0), (x, h - 1)))
    for y in range(h):
        queue.extend(((0, y), (w - 1, y)))
    while queue:
        x, y = queue.popleft()
        if (x, y) in seen or not is_background(x, y):
            continue
        seen.add((x, y))
        r, g, b, _ = pixels[x, y]
        pixels[x, y] = (r, g, b, 0)
        if x:
            queue.append((x - 1, y))
        if x + 1 < w:
            queue.append((x + 1, y))
        if y:
            queue.append((x, y - 1))
        if y + 1 < h:
            queue.append((x, y + 1))
    return rgba


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--root", type=Path, default=Path("assets/material_pack/inbox/PulseVault/owner_reference_batch"))
    parser.add_argument("--output", type=Path, default=Path("assets/material_pack/inbox/PulseVault/owner_reference_batch/processed"))
    parser.add_argument("--aggressive", action="store_true", help="also emit reversible experimental cutouts for opaque sources")
    args = parser.parse_args()

    args.output.mkdir(parents=True, exist_ok=True)
    records = []
    for source in sorted(args.root.iterdir()):
        if source.parent == args.output or source.suffix.lower() not in {".png", ".jpg", ".jpeg"}:
            continue
        with Image.open(source) as image:
            rgba = image.convert("RGBA")
            alpha = rgba.getchannel("A")
            alpha_bbox = alpha.getbbox()
            has_alpha = alpha_bbox is not None and alpha.getextrema()[0] < 255
            record = {
                "source": source.as_posix(),
                "themeId": f"owner-image-{source.stem.removeprefix('owner_ref_batch_').split('_', 1)[0]}",
                "kind": "transparent-cutout" if has_alpha else "background-texture",
                "motionPreset": motion_hint(source.stem, has_alpha),
                "sourceSize": [image.width, image.height],
            }
            if has_alpha and alpha_bbox:
                cropped = rgba.crop(alpha_bbox)
                target = args.output / f"{source.stem}_cutout.png"
                cropped.save(target, format="PNG", optimize=True)
                record["processed"] = target.as_posix()
                record["processedSize"] = [cropped.width, cropped.height]
                record["alpha"] = "true-alpha"
            else:
                record["processed"] = source.as_posix()
                record["processedSize"] = [image.width, image.height]
                record["alpha"] = "opaque-by-design"
                if args.aggressive:
                    experimental = aggressive_cutout(rgba)
                    target = args.output / f"{source.stem}_experimental_cutout.png"
                    experimental.save(target, format="PNG", optimize=True)
                    alpha = experimental.getchannel("A")
                    record["experimentalCutout"] = target.as_posix()
                    record["experimentalCutoutSize"] = [experimental.width, experimental.height]
                    record["experimentalTransparentPixels"] = sum(
                        1 for value in alpha.getdata() if value == 0
                    )
                    record["experimentalAlpha"] = "review-required"
            records.append(record)

    manifest = {
        "schema": "bad-gym.owner-reference-assets.v2",
        "aggressiveExperimental": args.aggressive,
        "sourceCount": len(records),
        "transparentCutouts": sum(r["kind"] == "transparent-cutout" for r in records),
        "backgroundTextures": sum(r["kind"] == "background-texture" for r in records),
        "records": records,
    }
    manifest_path = args.output / "manifest.json"
    manifest_path.write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
    print(f"Prepared {len(records)} references: {manifest['transparentCutouts']} cutouts, {manifest['backgroundTextures']} backgrounds")
    print(f"Manifest: {manifest_path}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
