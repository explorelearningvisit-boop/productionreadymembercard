#!/usr/bin/env python3
"""Direct controller CLI for the live Embedded AI Agent & Crawler Swarm (`127.0.0.1:8766`)."""

from __future__ import annotations

import argparse
import json
import sys
import urllib.error
import urllib.request

DEFAULT_URL = "http://127.0.0.1:8766"


def _req(base: str, method: str, path: str, payload: dict | None = None) -> dict:
    url = base.rstrip("/") + path
    body = json.dumps(payload).encode("utf-8") if payload is not None else None
    headers = {"Content-Type": "application/json"} if body is not None else {}
    req = urllib.request.Request(url, data=body, method=method, headers=headers)
    try:
        with urllib.request.urlopen(req, timeout=20) as resp:
            return json.loads(resp.read().decode("utf-8"))
    except urllib.error.URLError as exc:
        return {"ok": False, "error": f"App agent unreachable at {url} ({exc})."}


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--url", default=DEFAULT_URL)
    ap.add_argument("--health", action="store_true")
    ap.add_argument("--inspect", action="store_true")
    ap.add_argument("--self-test", action="store_true")
    ap.add_argument("--crawlers", action="store_true", help="Deploy all 5 in-app crawler bots")
    ap.add_argument("--bots", help="Comma-separated bot ids: layout,asset,style,tools,subject")
    ap.add_argument("--cmd", help="Natural-language multi-tool command for in-app Orchestrator")
    ap.add_argument("--extract", help="Asset/file path for auto subject cutout & crop")
    ap.add_argument("--target", help="Optional target element id when extracting subject")
    ap.add_argument("--dp-edit", help="JSON string for /agent/dp-edit")
    ap.add_argument("--ui-action", help="JSON string for /agent/ui-action")
    args = ap.parse_args()

    if args.health:
        out = _req(args.url, "GET", "/agent/health")
    elif args.self_test:
        out = _req(args.url, "POST", "/agent/self-test-all", {})
    elif args.crawlers:
        payload = {"bots": [b.strip() for b in args.bots.split(",") if b.strip()]} if args.bots else {}
        out = _req(args.url, "POST", "/agent/crawlers/run", payload)
    elif args.cmd:
        out = _req(args.url, "POST", "/agent/command", {"command": args.cmd})
    elif args.extract:
        out = _req(args.url, "POST", "/agent/extract-subjects", {"source": args.extract, "target": args.target})
    elif args.dp_edit:
        out = _req(args.url, "POST", "/agent/dp-edit", json.loads(args.dp_edit))
    elif args.ui_action:
        out = _req(args.url, "POST", "/agent/ui-action", json.loads(args.ui_action))
    else:
        out = _req(args.url, "GET", "/agent/inspect")

    print(json.dumps(out, indent=2, ensure_ascii=False))
    return 0 if out.get("ok", True) else 1


if __name__ == "__main__":
    sys.exit(main())
