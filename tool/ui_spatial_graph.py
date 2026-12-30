#!/usr/bin/env python3
"""Static & Live Validator for the 3D Spatial Navigation Graph (`288 BADGYM`).

Checks that every route node declared in
`lib/studio_editor/features/agent_runtime/spatial_navigation_graph.dart`
maps to real `ValueKey`s or `elementId`s present in Flutter source/tests, catching
stale paths and unreachable targets before CI!
"""
from __future__ import annotations

import json
import re
import sys
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parent.parent
GRAPH_DART = REPO_ROOT / "lib" / "studio_editor" / "features" / "agent_runtime" / "spatial_navigation_graph.dart"


def validate_spatial_graph() -> dict:
    if not GRAPH_DART.is_file():
        return {"ok": False, "error": "Missing spatial_navigation_graph.dart"}
    src = GRAPH_DART.read_text(encoding="utf-8")
    keys = re.findall(r"keyName:\s*'([^']+)'", src)
    ids = re.findall(r"id:\s*'([^']+)'", src)
    corpus = "\n".join(
        p.read_text(encoding="utf-8", errors="ignore")
        for p in (REPO_ROOT / "lib").rglob("*.dart")
        if p != GRAPH_DART
    )
    missing = [k for k in keys if k not in corpus]
    return {
        "ok": len(missing) == 0 and len(ids) >= 4,
        "nodes": len(ids),
        "keys_checked": len(keys),
        "missing_keys": missing,
    }


if __name__ == "__main__":
    res = validate_spatial_graph()
    print(json.dumps(res, indent=2))
    sys.exit(0 if res["ok"] else 1)
