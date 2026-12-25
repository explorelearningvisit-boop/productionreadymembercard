#!/usr/bin/env python3
"""Audit uploaded image files against the canonical PulseVault asset folder.

This reports exact binary duplicates and basic alpha metadata. It deliberately
does not crop, resize, recolor, convert or write image files.
"""

from __future__ import annotations

import argparse
import hashlib
import json
from pathlib import Path

from PIL import Image


IMAGE_SUFFIXES = {".png", ".webp", ".jpg", ".jpeg"}


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as stream:
        for chunk in iter(lambda: stream.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def metadata(path: Path) -> dict[str, object]:
    with Image.open(path) as image:
        alpha_box = None
        if "A" in image.getbands():
            alpha_box = image.getchannel("A").getbbox()
        return {
            "dimensions": [image.width, image.height],
            "mode": image.mode,
            "alpha_bbox": list(alpha_box) if alpha_box else None,
        }


def image_files(directory: Path) -> list[Path]:
    return sorted(
        path
        for path in directory.rglob("*")
        if path.is_file() and path.suffix.lower() in IMAGE_SUFFIXES
    )


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--canonical", type=Path, required=True)
    parser.add_argument("--uploads", type=Path, nargs="+", required=True)
    args = parser.parse_args()

    canonical_by_hash: dict[str, list[str]] = {}
    canonical_meta: dict[str, dict[str, object]] = {}
    for path in image_files(args.canonical):
        digest = sha256(path)
        canonical_by_hash.setdefault(digest, []).append(str(path))
        canonical_meta[str(path)] = metadata(path)

    results = []
    for upload_root in args.uploads:
        paths = [upload_root] if upload_root.is_file() else image_files(upload_root)
        for path in paths:
            digest = sha256(path)
            results.append(
                {
                    "upload": str(path),
                    "sha256": digest,
                    **metadata(path),
                    "exact_matches": canonical_by_hash.get(digest, []),
                }
            )

    print(json.dumps({"uploads": results}, indent=2, sort_keys=True))


if __name__ == "__main__":
    main()
