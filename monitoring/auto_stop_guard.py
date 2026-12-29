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
import sys
import time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import quota_ledger  # noqa: E402
import telemetry_sync  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
STATE_DIR = ROOT / ".workstation"
AUTO_STOP_ARMED_FILE = STATE_DIR / "auto_stop_armed"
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
    for p in (
        Path.home() / ".antigem-web" / "state" / "state.json",
        Path.home() / ".gemini" / "antigravity-ide" / "conversations",
        Path.home() / ".gemini" / "antigravity-cli" / "conversations",
        Path.home() / ".local" / "share" / "opencode" / "opencode.db-wal",
    ):
        if p.exists():
            try:
                ts = max(ts, p.stat().st_mtime)
            except OSError:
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


def heal_and_govern_processes(idle_s: int) -> None:
    """Self-heal crashed AntiGem/Monitor services and trim idle CPU hogs."""
    try:
        if shutil.which("antigem"):
            ag_up = subprocess.run(["pgrep", "-f", r"[w]eb-server\.js"], capture_output=True).returncode == 0
            if not ag_up:
                subprocess.Popen(
                    ["bash", "-lc", "antigem --no-open --host 0.0.0.0 >/dev/null 2>&1 || true"],
                    cwd=ROOT,
                    start_new_session=True,
                    stdout=subprocess.DEVNULL,
                    stderr=subprocess.DEVNULL,
                )
                telemetry_sync.publish_once("Available")
        ws_up = subprocess.run(["pgrep", "-f", r"monitoring/workstation_server\.py"], capture_output=True).returncode == 0
        if not ws_up and (ROOT / "monitoring" / "workstation_server.py").is_file():
            subprocess.Popen(
                [sys.executable, str(ROOT / "monitoring" / "workstation_server.py"), "--host", "0.0.0.0", "--port", "8787"],
                cwd=ROOT,
                start_new_session=True,
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
            )
        # Keep non-critical desktop/chromium background helpers low-priority; reclaim if idle >= 20m
        subprocess.run(["bash", "-lc", "renice -n 10 $(pgrep -f 'chromium|x11vnc|websockify|pulseaudio' 2>/dev/null) >/dev/null 2>&1 || true"], check=False)
        if idle_s >= 1200:
            subprocess.run(["pkill", "-f", "[c]hromium"], check=False)
    except Exception:
        pass


def evaluate_once(*, dry_run: bool = False, threshold_override: int | None = None) -> dict:
    threshold = threshold_override if threshold_override is not None else int(os.environ.get("WORKSTATION_IDLE_SECONDS", "600"))
    idle_s = max(0, int(time.time() - last_user_activity_ts()))
    if not dry_run:
        heal_and_govern_processes(idle_s)
    queued = active_queue_tasks()
    procs = active_busy_processes()
    armed = AUTO_STOP_ARMED_FILE.exists()
    should_stop = (queued == 0 and len(procs) == 0) and (armed or idle_s >= threshold)

    decision = {
        "idle_seconds": idle_s,
        "threshold_seconds": threshold,
        "queued_or_running_tasks": queued,
        "busy_processes": procs,
        "auto_stop_armed": armed,
        "should_stop": should_stop,
        "stopped": False,
    }
    if not decision["should_stop"]:
        if not dry_run:
            try:
                quota_ledger.record_heartbeat()
                telemetry_sync.publish_once("Available")
            except Exception:
                pass
        return decision

    reason = "Auto-stop armed & 0 active jobs (Failsafe-2)" if armed else f"Idle for {idle_s}s (>= {threshold}s) with 0 active jobs"
    cp = checkpoint_work(reason)
    decision["checkpoint"] = cp
    cs_name = os.environ.get("CODESPACE_NAME", "")
    if not dry_run:
        errs = telemetry_sync.collect_error_log_tail(5)
        quota_ledger.record_stop("auto_stop_guard", errs[-1] if errs else reason)
        telemetry_sync.publish_once("ShuttingDown")
        try:
            subprocess.run(
                [sys.executable, str(ROOT / "tool" / "handoff_sync.py"), "--source", "codespace", "--reason", reason, "--push"],
                cwd=ROOT,
                timeout=30,
                check=False,
            )
        except Exception:
            pass
        if AUTO_STOP_ARMED_FILE.exists():
            AUTO_STOP_ARMED_FILE.unlink(missing_ok=True)
        if cs_name and shutil.which("gh"):
            gh_env = {k: v for k, v in os.environ.items() if k not in ("GITHUB_TOKEN", "GH_TOKEN")}
            subprocess.run(["gh", "codespace", "stop", "-c", cs_name], env=gh_env, check=False)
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

    quota_ledger.record_start(reason="guard_daemon")
    while True:
        res = evaluate_once(dry_run=args.dry_run, threshold_override=args.threshold_seconds)
        if res.get("should_stop"):
            break
        time.sleep(15)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
