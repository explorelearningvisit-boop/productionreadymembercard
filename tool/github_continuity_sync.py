#!/usr/bin/env python3
"""
Continuous Phone <-> GitHub <-> Codespace Continuity Engine (Secret-Safe).

1. Phone -> GitHub (`--sync-github` / `--daemon`):
   - Runs `tool/sync_shared_vault.sh` to archive newly uploaded images & Studio specs
     into `assets/material_pack/inbox/PulseVault/shared_vault/` & `assets/owner_snapshot_spec.json`.
   - Builds a strictly scrubbed, secret-free `docs/MOBILE_SESSION_SNAPSHOT.json` summary
     (recent conversation titles, step counts & timestamps only — never raw private DBs
     or credentials, safe for public GitHub repos).
   - Updates `docs/CLOUD_MOBILE_HANDOFF.json` via `tool/handoff_sync.py`.
   - Commits ONLY safe vault/docs paths with `[skip ci]` and pushes cleanly when changed.

2. Codespace Boot-First Fetch (`--cloud-boot-pull`):
   - Reads `~/.config/badgym-workstation/phone_remote.json` (if saved on Codespace).
   - Pulls newer `conversation_summaries.db` & missing/updated conversation DBs from the
     phone's Tailscale daemon before Cloud AntiGem Web (:1270) launches.
"""
from __future__ import annotations

import argparse
import gzip
import json
import os
import re
import sqlite3
import subprocess
import tempfile
import time
import urllib.parse
import urllib.request
from datetime import datetime, timezone
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
AG_CLI = Path.home() / ".gemini" / "antigravity-cli"
AG_IDE = Path.home() / ".gemini" / "antigravity-ide"
SNAPSHOT_FILE = ROOT / "docs" / "MOBILE_SESSION_SNAPSHOT.json"
PHONE_REMOTE_CFG = Path.home() / ".config" / "badgym-workstation" / "phone_remote.json"

SECRET_RE = re.compile(
    r"(gh[opusr]_[A-Za-z0-9_]{12,}|github_pat_[A-Za-z0-9_]{16,}|"
    r"(?<![A-Za-z0-9])sk-[A-Za-z0-9\-_]{16,}|tskey-[A-Za-z0-9\-_]{12,}|"
    r"(token|password|secret|authorization|api_key)\s*[:=]\s*[^\s&\"']+)",
    re.IGNORECASE,
)


def scrub(text: str) -> str:
    return SECRET_RE.sub("[REDACTED]", (text or "").strip())[:80]


def export_scrubbed_snapshot() -> dict:
    convs: list[dict] = []
    csum = AG_CLI / "conversation_summaries.db"
    if csum.is_file():
        con = sqlite3.connect(f"file:{csum}?mode=ro", uri=True)
        try:
            rows = con.execute(
                "SELECT conversation_id, coalesce(title,''), coalesce(step_count,0), "
                "coalesce(last_modified_time,''), coalesce(agent_name,'') "
                "FROM conversation_summaries ORDER BY last_modified_time DESC LIMIT 25"
            ).fetchall()
            for cid, title, steps, mtime, agent in rows:
                convs.append(
                    {
                        "id": str(cid)[:12],
                        "title": scrub(str(title)) or "Active Studio Session",
                        "steps": int(steps or 0),
                        "updated": str(mtime)[:19],
                        "agent": scrub(str(agent))[:24] or "AGY",
                    }
                )
        finally:
            con.close()

    vault_dir = ROOT / "assets" / "material_pack" / "inbox" / "PulseVault" / "shared_vault"
    vault_count = len(list(vault_dir.glob("*"))) if vault_dir.is_dir() else 0
    payload = {
        "schema": 1,
        "updated_at_utc": datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
        "shared_vault_files": vault_count,
        "recent_conversations": convs,
        "note": "Scrubbed metadata snapshot only; private SQLite DBs sync over encrypted Tailscale.",
    }
    SNAPSHOT_FILE.parent.mkdir(parents=True, exist_ok=True)
    SNAPSHOT_FILE.write_text(json.dumps(payload, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    return {"ok": True, "conversations": len(convs), "shared_vault_files": vault_count}


def sync_to_github(*, push: bool = True, conversation_id: str = "", include_vault: bool = False) -> dict:
    if include_vault:
        subprocess.run(["bash", str(ROOT / "tool" / "sync_shared_vault.sh")], cwd=ROOT, check=False)
    snap = export_scrubbed_snapshot()
    subprocess.run(
        [
            "python3",
            str(ROOT / "tool" / "handoff_sync.py"),
            "--source",
            "phone",
            "--conversation-id",
            conversation_id,
            "--reason",
            "auto_continuity",
        ],
        cwd=ROOT,
        check=False,
    )
    safe_paths = [
        "docs/AI_WORK_LOG.md",
        "docs/AI_LIVING_CONTEXT.md",
        "docs/AI_DISTILLED_KNOWLEDGE.md",
        "docs/CLOUD_MOBILE_HANDOFF.json",
        "docs/MOBILE_SESSION_SNAPSHOT.json",
    ]
    if include_vault:
        safe_paths = [
            "assets/material_pack/inbox/PulseVault/shared_vault",
            "assets/owner_snapshot_spec.json",
            *safe_paths,
        ]
    existing = [p for p in safe_paths if (ROOT / p).exists()]
    if existing:
        subprocess.run(["git", "add", "--", *existing], cwd=ROOT, check=False)
    st = subprocess.run(["git", "diff", "--cached", "--name-only"], cwd=ROOT, text=True, capture_output=True)
    changed = [line.strip() for line in st.stdout.splitlines() if line.strip()]
    pushed = False
    if changed:
        subprocess.run(
            ["git", "commit", "-m", "chore(continuity): sync vault assets & session snapshot [skip ci]"],
            cwd=ROOT,
            check=False,
        )
        if push:
            res = subprocess.run(["git", "push", "origin", "HEAD"], cwd=ROOT, text=True, capture_output=True)
            pushed = res.returncode == 0
    return {"ok": True, "changed": changed, "pushed": pushed, **snap}


def cloud_boot_pull() -> dict:
    if not PHONE_REMOTE_CFG.is_file():
        return {"ok": False, "reason": "phone_remote.json absent"}
    cfg = json.loads(PHONE_REMOTE_CFG.read_text(encoding="utf-8"))
    base = str(cfg.get("url") or "").rstrip("/")
    tok = str(cfg.get("token") or "").strip()
    if not base or not tok:
        return {"ok": False, "reason": "invalid phone_remote config"}

    req = urllib.request.Request(f"{base}/sync/manifest", headers={"Authorization": f"Bearer {tok}"})
    try:
        with urllib.request.urlopen(req, timeout=5) as resp:
            files = json.loads(resp.read().decode("utf-8")).get("files", {})
    except Exception as exc:
        return {"ok": False, "reason": f"phone unreachable: {exc}"}

    AG_IDE.mkdir(parents=True, exist_ok=True)
    (AG_IDE / "conversations").mkdir(parents=True, exist_ok=True)
    pulled = []
    # Pull only conversation_summaries.db + top 2 recent DBs (<=48MB) unless BADGYM_PULL_ALL_CONVS=1
    max_convs = 12 if os.environ.get("BADGYM_PULL_ALL_CONVS") == "1" else 3
    max_pull_bytes = 160 * 1024 * 1024 if os.environ.get("BADGYM_PULL_ALL_CONVS") == "1" else 48 * 1024 * 1024
    ordered = [
        kv for kv in sorted(
            files.items(),
            key=lambda kv: (0 if kv[0] == "conversation_summaries.db" else 1, -float(kv[1].get("mtime", 0))),
        )
        if int(kv[1].get("size", 0)) <= max_pull_bytes
    ][:max_convs]
    for rel, meta in ordered:
        dst = AG_IDE / rel
        local_mtime = dst.stat().st_mtime if dst.is_file() else 0.0
        remote_mtime = float(meta.get("mtime", 0))
        if dst.is_file() and remote_mtime <= local_mtime + 3.0 and int(meta.get("size", -1)) == dst.stat().st_size:
            continue
        q = urllib.parse.urlencode({"rel": rel})
        preq = urllib.request.Request(f"{base}/sync/pull-db?{q}", headers={"Authorization": f"Bearer {tok}"})
        try:
            with urllib.request.urlopen(preq, timeout=45) as resp:
                raw_db = gzip.decompress(resp.read())
            if not raw_db.startswith(b"SQLite format 3\x00"):
                continue
            with tempfile.NamedTemporaryFile(dir=str(dst.parent), prefix=".boot_", suffix=".db", delete=False) as tf:
                tf.write(raw_db)
                tmp = tf.name
            os.replace(tmp, dst)
            for suf in ("-wal", "-shm"):
                Path(str(dst) + suf).unlink(missing_ok=True)
            pulled.append(rel)
        except Exception:
            continue
    return {"ok": True, "pulled": pulled}


def main() -> int:
    p = argparse.ArgumentParser()
    p.add_argument("--sync-github", action="store_true")
    p.add_argument("--no-push", action="store_true")
    p.add_argument("--cloud-boot-pull", action="store_true")
    p.add_argument("--daemon", action="store_true")
    p.add_argument("--interval", type=int, default=120)
    p.add_argument("--conversation-id", default="")
    p.add_argument("--with-vault", action="store_true", help="Include shared_vault images in GitHub continuity sync")
    args = p.parse_args()

    if args.cloud_boot_pull:
        print(json.dumps(cloud_boot_pull(), ensure_ascii=False))
        return 0
    if args.daemon:
        while True:
            try:
                res = sync_to_github(push=not args.no_push, conversation_id=args.conversation_id, include_vault=args.with_vault)
                if res.get("changed"):
                    print(json.dumps(res, ensure_ascii=False), flush=True)
            except Exception:
                pass
            time.sleep(max(30, args.interval))
    if args.sync_github:
        print(json.dumps(sync_to_github(push=not args.no_push, conversation_id=args.conversation_id, include_vault=args.with_vault), ensure_ascii=False))
        return 0
    print(json.dumps(export_scrubbed_snapshot(), ensure_ascii=False))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
