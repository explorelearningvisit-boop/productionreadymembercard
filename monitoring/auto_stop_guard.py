#!/usr/bin/env python3
"""
15-Minute Safe Idle Auto-Stop Guard for GitHub Codespaces.

Stops the Codespace ONLY when:
  1. User inactivity >= WORKSTATION_IDLE_SECONDS (default 900s = 15m)
  2. Zero QUEUED or RUNNING tasks in .workstation/workstation.db
  3. Zero active build/AI/test processes (gradle, flutter, codex, claude, opencode, agy, playwright)

Never drops uncommitted changes: checkpoints git status + WIP diff to .workstation/checkpoints/
before calling `gh codespace stop -c "$CODESPACE_NAME"`.
"""
from __future__ import annotations

import argparse
import json
import os
import re
import shutil
import sqlite3
import subprocess
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
STATE_DIR = ROOT / ".workstation"
DB_PATH = STATE_DIR / "workstation.db"
ACTIVITY_FILE = STATE_DIR / "last_activity.ts"
CHECKPOINTS_DIR = STATE_DIR / "checkpoints"

BUSY_PROC_RE = re.compile(
    r"\b(gradle|gradlew|GradleDaemon|flutter\s+(build|test|pub)|codex\s+exec|claude\s+-p|opencode\s+run|playwright|build-apk|build-aab|build-flutter|test-android)\b"
)
DAEMON_IGNORE_RE = re.compile(r"(--hub\b|app-server\b|--listen\s+stdio|auto_stop_guard\.py|workstation_server\.py)")


def last_user_activity_ts() -> float:
    ts = 0.0
    if ACTIVITY_FILE.exists():
        try:
            ts = max(ts, float(ACTIVITY_FILE.read_text().strip()))
        except Exception:
            pass
    pts_dir = Path("/dev/pts")
    if pts_dir.exists():
        try:
            for entry in pts_dir.iterdir():
                try:
                    ts = max(ts, entry.stat().st_mtime)
                except OSError:
                    pass
        except OSError:
            pass
    return ts if ts > 0 else time.time()


def active_queue_tasks() -> int:
    if not DB_PATH.exists():
        return 0
    conn = sqlite3.connect(str(DB_PATH))
    try:
        row = conn.execute("SELECT COUNT(*) FROM tasks WHERE status IN ('QUEUED', 'RUNNING')").fetchone()
        return int(row[0]) if row else 0
    finally:
        conn.close()


def active_busy_processes() -> list[str]:
    res = subprocess.run(["ps", "-eo", "pid,args"], text=True, capture_output=True)
    if res.returncode != 0:
        return []
    hits = []
    my_pid = str(os.getpid())
    for line in res.stdout.splitlines()[1:]:
        line = line.strip()
        if not line or line.startswith(my_pid + " ") or DAEMON_IGNORE_RE.search(line):
            continue
        if BUSY_PROC_RE.search(line):
            hits.append(line[:140])
    return hits


def checkpoint_work(reason: str) -> dict:
    CHECKPOINTS_DIR.mkdir(parents=True, exist_ok=True)
    stamp = time.strftime("%Y%m%d_%H%M%S")
    status = subprocess.run(["git", "status", "--porcelain"], cwd=ROOT, text=True, capture_output=True).stdout
    diff = subprocess.run(["git", "diff"], cwd=ROOT, text=True, capture_output=True).stdout
    patch_file = ""
    if diff.strip():
        pf = CHECKPOINTS_DIR / f"wip_{stamp}.patch"
        pf.write_text(diff)
        patch_file = str(pf.relative_to(ROOT))
    report = {
        "timestamp": stamp,
        "reason": reason,
        "dirty_files": [l for l in status.splitlines() if l.strip()],
        "wip_patch": patch_file,
    }
    (CHECKPOINTS_DIR / f"checkpoint_{stamp}.json").write_text(json.dumps(report, indent=2))
    (STATE_DIR / "last_shutdown.json").write_text(json.dumps(report, indent=2))
    return report


def evaluate_once(*, dry_run: bool = False, threshold_override: int | None = None) -> dict:
    threshold = threshold_override if threshold_override is not None else int(os.environ.get("WORKSTATION_IDLE_SECONDS", "900"))
    idle_s = max(0, int(time.time() - last_user_activity_ts()))
    queued = active_queue_tasks()
    procs = active_busy_processes()

    decision = {
        "idle_seconds": idle_s,
        "threshold_seconds": threshold,
        "queued_or_running_tasks": queued,
        "busy_processes": procs,
        "should_stop": idle_s >= threshold and queued == 0 and len(procs) == 0,
        "stopped": False,
    }
    if not decision["should_stop"]:
        return decision

    cp = checkpoint_work(f"Idle for {idle_s}s (>= {threshold}s) with 0 active jobs")
    decision["checkpoint"] = cp
    cs_name = os.environ.get("CODESPACE_NAME", "")
    if not dry_run and cs_name and shutil.which("gh"):
        subprocess.run(["gh", "codespace", "stop", "-c", cs_name], check=False)
        decision["stopped"] = True
    return decision


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--daemon", action="store_true")
    parser.add_argument("--check-once", action="store_true")
    parser.add_argument("--dry-run", action="store_true")
    parser.add_argument("--threshold-seconds", type=int, default=None)
    args = parser.parse_args()

    if args.check_once or not args.daemon:
        res = evaluate_once(dry_run=args.dry_run, threshold_override=args.threshold_seconds)
        print(json.dumps(res, indent=2))
        return 0

    while True:
        res = evaluate_once(dry_run=args.dry_run, threshold_override=args.threshold_seconds)
        if res.get("should_stop"):
            break
        time.sleep(60)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
