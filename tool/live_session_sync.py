#!/usr/bin/env python3
"""
Real-Time Bi-Directional Session Sync (Phone <-> Codespace over Tailscale :8443 / :8787).
Keeps active Antigravity chats & summaries synced live in both directions whenever Codespace is online,
using gzipped SQLite backups over HTTP (0 SSH overhead, sleeps silently when Codespace is offline).
"""
from __future__ import annotations

import argparse
import base64
import gzip
import json
import os
import sqlite3
import ssl
import tempfile
import time
import urllib.parse
import urllib.request
from pathlib import Path

AG_CLI = Path.home() / ".gemini" / "antigravity-cli"
TOKEN_FILE = Path.home() / ".config" / "badgym-workstation" / "token"
DEFAULT_BASE = os.environ.get("BADGYM_MONITOR_URL", "https://codespaces-6760ae.tail91cd24.ts.net:8443")
MAX_BYTES = 512 * 1024 * 1024
SINGLE_PUSH_BYTES = 8 * 1024 * 1024
CHUNK_RAW_BYTES = 4 * 1024 * 1024
_LAST_LARGE_SYNC: dict[str, float] = {}


def load_token() -> str:
    env_tok = os.environ.get("WORKSTATION_TOKEN", "").strip()
    if env_tok:
        return env_tok
    if TOKEN_FILE.exists():
        return TOKEN_FILE.read_text(encoding="utf-8").strip()
    return ""


def http_req(url: str, token: str, *, method: str = "GET", json_body: dict | None = None, timeout: int = 20) -> tuple[int, bytes]:
    headers = {"Authorization": f"Bearer {token}"}
    data = None
    if json_body is not None:
        headers["Content-Type"] = "application/json"
        data = json.dumps(json_body).encode("utf-8")
    req = urllib.request.Request(url, data=data, headers=headers, method=method)
    ctx = ssl._create_unverified_context()
    try:
        with urllib.request.urlopen(req, timeout=timeout, context=ctx) as resp:
            return resp.status, resp.read()
    except Exception:
        return 0, b""


def local_files() -> dict[str, Path]:
    out: dict[str, Path] = {}
    csum = AG_CLI / "conversation_summaries.db"
    if csum.is_file():
        out["conversation_summaries.db"] = csum
    conv_dir = AG_CLI / "conversations"
    if conv_dir.is_dir():
        for p in conv_dir.glob("*.db"):
            if p.is_file():
                out[f"conversations/{p.name}"] = p
    return out


def backup_and_gzip(src: Path) -> bytes:
    with tempfile.NamedTemporaryFile(suffix=".db", delete=False) as tf:
        tmp = tf.name
    try:
        c1 = sqlite3.connect(f"file:{src}?mode=ro", uri=True)
        c2 = sqlite3.connect(tmp)
        c1.backup(c2)
        c1.close()
        c2.close()
        return gzip.compress(Path(tmp).read_bytes(), compresslevel=1)
    finally:
        try:
            os.unlink(tmp)
        except OSError:
            pass


def sync_once(base_url: str, token: str) -> dict:
    st, raw = http_req(f"{base_url.rstrip('/')}/api/sync/manifest", token, timeout=6)
    if st != 200 or not raw:
        return {"online": False}
    remote_files = json.loads(raw.decode("utf-8")).get("files", {})
    locals_map = local_files()
    pushed = []
    pulled = []

    now = time.time()
    # 1. Push newer local DBs to Codespace (chunks >8MB DBs automatically so 396MB active chats never skip!)
    for rel, path in locals_map.items():
        lst = path.stat()
        if lst.st_size > MAX_BYTES:
            continue
        rm = remote_files.get(rel)
        is_recent = (now - lst.st_mtime) < 3600
        if lst.st_size >= 48 * 1024 * 1024 and (now - _LAST_LARGE_SYNC.get(rel, 0.0)) < 45.0:
            continue
        if rm is None or (is_recent and lst.st_mtime > float(rm.get("mtime", 0)) + 3.0 and lst.st_size != int(rm.get("size", -1))):
            gz = backup_and_gzip(path)
            if len(gz) <= SINGLE_PUSH_BYTES:
                b64 = base64.b64encode(gz).decode("ascii")
                pst, _ = http_req(
                    f"{base_url.rstrip('/')}/api/sync/push-db",
                    token,
                    method="POST",
                    json_body={"rel": rel, "data_gzip_b64": b64},
                    timeout=35,
                )
                if pst == 200:
                    pushed.append(rel)
                    _LAST_LARGE_SYNC[rel] = now
            else:
                import uuid
                upload_id = f"u_{uuid.uuid4().hex[:16]}"
                parts = [gz[i : i + CHUNK_RAW_BYTES] for i in range(0, len(gz), CHUNK_RAW_BYTES)]
                ok_all = True
                for idx, chunk in enumerate(parts):
                    st_c, _ = http_req(
                        f"{base_url.rstrip('/')}/api/sync/push-chunk",
                        token,
                        method="POST",
                        json_body={
                            "rel": rel,
                            "uploadId": upload_id,
                            "index": idx,
                            "chunkB64": base64.b64encode(chunk).decode("ascii"),
                        },
                        timeout=45,
                    )
                    if st_c != 200:
                        ok_all = False
                        break
                if ok_all:
                    st_fin, _ = http_req(
                        f"{base_url.rstrip('/')}/api/sync/commit-chunks",
                        token,
                        method="POST",
                        json_body={"rel": rel, "uploadId": upload_id, "total": len(parts)},
                        timeout=60,
                    )
                    if st_fin == 200:
                        pushed.append(f"{rel} ({len(parts)} chunks)")
                        _LAST_LARGE_SYNC[rel] = now

    # 2. Pull newer remote DBs (<48MB) from Codespace to Phone (missing locally, or active in last 30m & newer)
    for rel, rm in remote_files.items():
        if int(rm.get("size", 0)) > MAX_BYTES:
            continue
        lpath = AG_CLI / rel
        lmtime = lpath.stat().st_mtime if lpath.is_file() else 0.0
        lsize = lpath.stat().st_size if lpath.is_file() else -1
        rm_mtime = float(rm.get("mtime", 0))
        is_recent = (now - rm_mtime) < 1800
        if (not lpath.is_file()) or (is_recent and rm_mtime > lmtime + 3.0 and int(rm.get("size", -1)) != lsize):
            q = urllib.parse.urlencode({"rel": rel})
            gst, gz = http_req(f"{base_url.rstrip('/')}/api/sync/pull-db?{q}", token, timeout=30)
            if gst == 200 and gz:
                db_bytes = gzip.decompress(gz)
                if db_bytes.startswith(b"SQLite format 3\x00"):
                    lpath.parent.mkdir(parents=True, exist_ok=True)
                    with tempfile.NamedTemporaryFile(dir=str(lpath.parent), prefix=".pull_", suffix=".db", delete=False) as tf:
                        tf.write(db_bytes)
                        tmp = tf.name
                    os.replace(tmp, lpath)
                    pulled.append(rel)

    return {"online": True, "pushed": pushed, "pulled": pulled}


def main() -> int:
    p = argparse.ArgumentParser()
    p.add_argument("--base-url", default=DEFAULT_BASE)
    p.add_argument("--daemon", action="store_true")
    p.add_argument("--interval", type=int, default=6)
    args = p.parse_args()
    token = load_token()
    if not token:
        print(json.dumps({"error": "Missing workstation token"}))
        return 1
    if not args.daemon:
        print(json.dumps(sync_once(args.base_url, token)))
        return 0
    while True:
        try:
            res = sync_once(args.base_url, token)
            if res.get("pushed") or res.get("pulled"):
                print(json.dumps(res), flush=True)
        except Exception:
            pass
        time.sleep(max(3, args.interval))


if __name__ == "__main__":
    raise SystemExit(main())
