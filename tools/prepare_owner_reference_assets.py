"""Prepare owner reference assets without destroying opaque artwork.

Transparent source PNGs are tight-cropped into reusable cutouts. Opaque JPG/PNG
references stay untouched and are registered as backgrounds/textures because a
blind flood-fill would remove typography, products, and editorial details.
"""

from __future__ import annotations

import argparse
import json
from pathlib import Path

from PIL import Image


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


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--root", type=Path, default=Path("assets/material_pack/inbox/PulseVault/owner_reference_batch"))
    parser.add_argument("--output", type=Path, default=Path("assets/material_pack/inbox/PulseVault/owner_reference_batch/processed"))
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
            records.append(record)

    manifest = {
        "schema": "bad-gym.owner-reference-assets.v1",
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
