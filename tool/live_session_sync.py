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
MAX_BYTES = 512 * 1024 * 1024 if os.environ.get("BADGYM_SYNC_LARGE_DBS") == "1" else 48 * 1024 * 1024
SINGLE_PUSH_BYTES = 8 * 1024 * 1024
CHUNK_RAW_BYTES = 4 * 1024 * 1024
MAX_RECENT_CONVS = 0 if os.environ.get("BADGYM_SYNC_ALL_CONVS") == "1" else 3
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


def local_files(ag_dir: Path | None = None, *, limit_convs: int | None = None, max_bytes: int | None = None) -> dict[str, Path]:
    base = ag_dir or AG_CLI
    lim = MAX_RECENT_CONVS if limit_convs is None else limit_convs
    cap = MAX_BYTES if max_bytes is None else max_bytes
    out: dict[str, Path] = {}
    csum = base / "conversation_summaries.db"
    if csum.is_file() and csum.stat().st_size <= cap:
        out["conversation_summaries.db"] = csum
    conv_dir = base / "conversations"
    if conv_dir.is_dir():
        convs = [p for p in conv_dir.glob("*.db") if p.is_file() and p.stat().st_size <= cap]
        convs.sort(key=lambda p: p.stat().st_mtime, reverse=True)
        if lim > 0:
            convs = convs[:lim]
        for p in convs:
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


def _collect_phone_history_snapshot(limit: int = 20) -> dict:
    """Build lightweight snapshot of phone Codex, OpenCode, and AntiGem sessions for :8787."""
    import datetime as _dt
    out: dict[str, list[dict]] = {"codex": [], "opencode": [], "antigem": []}

    def _ro_copy_query(src: Path, sql: str, params: tuple) -> list[tuple]:
        if not src.is_file():
            return []
        with tempfile.NamedTemporaryFile(suffix=".db", delete=False) as tf:
            tmp = tf.name
        try:
            c1 = sqlite3.connect(f"file:{src}?mode=ro", uri=True)
            c2 = sqlite3.connect(tmp)
            c1.backup(c2)
            c1.close()
            rows = c2.execute(sql, params).fetchall()
            c2.close()
            return rows
        except Exception:
            return []
        finally:
            try:
                os.unlink(tmp)
            except OSError:
                pass

    # Codex phone sessions
    for sid, title, first_msg, cwd, model, upd in _ro_copy_query(
        Path.home() / ".codex" / "state_5.sqlite",
        "SELECT id, title, first_user_message, cwd, model, updated_at FROM threads ORDER BY updated_at DESC LIMIT ?",
        (limit,),
    ):
        ts = float(upd or 0)
        if ts > 1e12:
            ts /= 1000.0
        out["codex"].append({
            "provider": "codex",
            "id": str(sid),
            "title": str(title or first_msg or sid).strip().replace("\n", " ")[:120],
            "subtitle": f"{model or 'codex'} · {cwd or ''}",
            "updated_ts": ts,
            "origin": "phone",
            "detail": f"Codex (Phone): {title or sid}\nCWD: {cwd or ''}\n\n[Prompt]\n{str(first_msg or '')[:1500]}",
        })

    # OpenCode phone sessions
    for sid, title, directory, model, upd in _ro_copy_query(
        Path.home() / ".local" / "share" / "opencode" / "opencode.db",
        "SELECT id, title, directory, model, time_updated FROM session_v2 ORDER BY time_updated DESC LIMIT ?",
        (limit,),
    ):
        ts = float(upd or 0)
        if ts > 1e12:
            ts /= 1000.0
        out["opencode"].append({
            "provider": "opencode",
            "id": str(sid),
            "title": str(title or sid).strip().replace("\n", " ")[:120],
            "subtitle": f"{model or 'opencode'} · {directory or ''}",
            "updated_ts": ts,
            "origin": "phone",
        })

    # AntiGem phone chat summaries
    for sid, title, preview, steps, lmt, w_uris in _ro_copy_query(
        AG_CLI / "conversation_summaries.db",
        "SELECT conversation_id, title, preview, step_count, last_modified_time, workspace_uris "
        "FROM conversation_summaries ORDER BY last_modified_time DESC LIMIT ?",
        (limit,),
    ):
        ts = 0.0
        if isinstance(lmt, str) and lmt:
            try:
                iso = lmt.split(".")[0].replace("Z", "+00:00").replace(" ", "T")
                ts = _dt.datetime.fromisoformat(iso).timestamp()
            except Exception:
                ts = 0.0
        out["antigem"].append({
            "provider": "antigem",
            "id": str(sid),
            "title": str(title or preview or sid).strip().replace("\n", " ")[:120],
            "subtitle": f"{steps or 0} steps · {str(lmt or '')[:19]}",
            "updated_ts": ts,
            "origin": "phone",
            "detail": f"Chat (Phone): {title or sid} ({steps or 0} steps)\nWorkspace: {w_uris or ''}\nUpdated: {lmt or ''}\n\n{preview or ''}",
        })
    return out


_LAST_HIST_PUSH = 0.0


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

    global _LAST_HIST_PUSH
    if (now - _LAST_HIST_PUSH) >= 20.0 or pushed or pulled:
        try:
            snap = _collect_phone_history_snapshot(20)
            hst, _ = http_req(
                f"{base_url.rstrip('/')}/api/sync/push-history",
                token,
                method="POST",
                json_body=snap,
                timeout=15,
            )
            if hst == 200:
                _LAST_HIST_PUSH = now
                pushed.append("history_snapshot")
        except Exception:
            pass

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
