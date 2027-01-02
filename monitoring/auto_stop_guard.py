#!/usr/bin/env python3
"""
Fail-Proof 5-10 Minute Safe Idle Auto-Stop Guard for GitHub Codespaces.

Stops the Codespace ONLY when:
  1. True AI/user inactivity >= WORKSTATION_IDLE_SECONDS (default 480s = 8m, within 5-10m)
  2. Zero QUEUED or RUNNING tasks in .workstation/workstation.db
  3. Zero active build/AI/test processes (gradle, flutter, codex, claude, opencode, busy agy, playwright)

Never drops uncommitted changes: checkpoints git status + WIP diff to .workstation/checkpoints/
and runs multi-backend stop (`gh api` + `gh codespace stop`) with strict GitHub API state verification.
Never exits the daemon loop if stop fails — logs, alerts, and retries automatically.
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
LOGS_DIR = STATE_DIR / "logs"
GUARD_LOG = LOGS_DIR / "auto_stop_guard.log"
VERIFY_PATH = STATE_DIR / "auto_stop_verify.json"
CS_NAME_FILE = STATE_DIR / "codespace_name"
AUTO_STOP_ARMED_FILE = STATE_DIR / "auto_stop_armed"
DB_PATH = STATE_DIR / "workstation.db"
ACTIVITY_FILE = STATE_DIR / "last_activity.ts"
LAST_BUSY_FILE = STATE_DIR / "last_busy.ts"
CHECKPOINTS_DIR = STATE_DIR / "checkpoints"

DEFAULT_CODESPACE_NAME = "glowing-funicular-6v4j7vvwgxq6fx54p"
DEFAULT_IDLE_SECONDS = 480  # 8 minutes (strictly inside 5-10 min window after Antigravity stops)

BUSY_PROC_RE = re.compile(
    r"\b(gradle|gradlew|GradleDaemon|flutter\s+(build|test|pub|analyze)|dart\s+(test|compile)|"
    r"codex\s+exec|claude\s+-p|opencode\s+run|playwright|build-apk|build-aab|build-flutter|test-android)\b"
)
DAEMON_IGNORE_RE = re.compile(
    r"(--hub\b|app-server\b|--listen\s+stdio|auto_stop_guard\.py|workstation_server\.py|"
    r"resilient_tool_runner\.py|studio_bridge_server\.py|web-server\.js|antigem-bridge)"
)


def _log(msg: str) -> None:
    line = f"[{time.strftime('%Y-%m-%d %H:%M:%S UTC', time.gmtime())}] {msg}\n"
    try:
        LOGS_DIR.mkdir(parents=True, exist_ok=True)
        with GUARD_LOG.open("a", encoding="utf-8") as fh:
            fh.write(line)
            fh.flush()
    except OSError:
        pass


def resolve_codespace_name() -> str:
    for key in ("CODESPACE_NAME", "BADGYM_CODESPACE_NAME"):
        val = os.environ.get(key, "").strip()
        if val:
            try:
                STATE_DIR.mkdir(parents=True, exist_ok=True)
                CS_NAME_FILE.write_text(val + "\n", encoding="utf-8")
            except OSError:
                pass
            return val
    if CS_NAME_FILE.is_file():
        val = CS_NAME_FILE.read_text(encoding="utf-8", errors="ignore").strip()
        if val:
            return val
    return DEFAULT_CODESPACE_NAME


def _touch_file(path: Path, ts: float | None = None) -> float:
    val = ts if ts is not None else time.time()
    try:
        STATE_DIR.mkdir(parents=True, exist_ok=True)
        path.write_text(f"{val}\n", encoding="utf-8")
    except OSError:
        pass
    return val


def _latest_db_mtime(directory: Path, patterns: tuple[str, ...]) -> float:
    if not directory.is_dir():
        return 0.0
    newest = 0.0
    for pat in patterns:
        try:
            for p in directory.glob(pat):
                if p.is_file():
                    newest = max(newest, p.stat().st_mtime)
        except OSError:
            pass
    return newest


def last_user_activity_ts() -> float:
    """Return latest timestamp of genuine AI/user work (ignoring passive polling & PTY noise)."""
    ts = 0.0
    for f in (ACTIVITY_FILE, LAST_BUSY_FILE):
        if f.is_file():
            try:
                ts = max(ts, float(f.read_text(encoding="utf-8").strip()))
            except Exception:
                pass

    # Genuine conversation DB writes (excluding directory mtime & background state.json)
    home = Path.home()
    ts = max(ts, _latest_db_mtime(home / ".gemini" / "antigravity-ide" / "conversations", ("*.db", "*.db-wal")))
    ts = max(ts, _latest_db_mtime(home / ".gemini" / "antigravity-cli" / "conversations", ("*.db", "*.db-wal")))
    for db_file in (
        home / ".codex" / "state_5.sqlite-wal",
        home / ".local" / "share" / "opencode" / "opencode.db-wal",
    ):
        if db_file.is_file():
            try:
                ts = max(ts, db_file.stat().st_mtime)
            except OSError:
                pass

    return ts if ts > 0 else time.time()


def active_queue_tasks() -> int:
    if not DB_PATH.exists():
        return 0
    conn = sqlite3.connect(str(DB_PATH), timeout=5)
    try:
        row = conn.execute("SELECT COUNT(*) FROM tasks WHERE status IN ('QUEUED', 'RUNNING')").fetchone()
        return int(row[0]) if row else 0
    finally:
        conn.close()


def active_busy_processes() -> list[str]:
    res = subprocess.run(["ps", "-eo", "pid,%cpu,args"], text=True, capture_output=True)
    if res.returncode != 0:
        return []
    hits: list[str] = []
    my_pid = str(os.getpid())
    for line in res.stdout.splitlines()[1:]:
        line = line.strip()
        if not line or line.startswith(my_pid + " "):
            continue
        parts = line.split(None, 2)
        if len(parts) < 3:
            continue
        _, cpu_s, args = parts
        try:
            cpu_f = float(cpu_s)
        except ValueError:
            cpu_f = 0.0

        # Active Antigravity CLI/Hub burst (idle hub sits near 0-1% CPU; active streaming uses >5%)
        if "/agy " in args and "--version" not in args:
            if cpu_f >= 5.0:
                hits.append(f"agy({cpu_f:.1f}%): {args[:110]}")
            continue

        if DAEMON_IGNORE_RE.search(args):
            continue
        if BUSY_PROC_RE.search(args):
            hits.append(args[:140])
    return hits


def checkpoint_work(reason: str) -> dict:
    CHECKPOINTS_DIR.mkdir(parents=True, exist_ok=True)
    stamp = time.strftime("%Y%m%d_%H%M%S")
    status = subprocess.run(["git", "status", "--porcelain"], cwd=ROOT, text=True, capture_output=True).stdout
    diff = subprocess.run(["git", "diff"], cwd=ROOT, text=True, capture_output=True).stdout
    patch_file = ""
    if diff.strip():
        pf = CHECKPOINTS_DIR / f"wip_{stamp}.patch"
        pf.write_text(diff, encoding="utf-8")
        patch_file = str(pf.relative_to(ROOT))
    report = {
        "timestamp": stamp,
        "reason": reason,
        "dirty_files": [l for l in status.splitlines() if l.strip()],
        "wip_patch": patch_file,
    }
    (CHECKPOINTS_DIR / f"checkpoint_{stamp}.json").write_text(json.dumps(report, indent=2), encoding="utf-8")
    (STATE_DIR / "last_shutdown.json").write_text(json.dumps(report, indent=2), encoding="utf-8")
    return report


def heal_and_govern_processes(idle_s: int, threshold: int) -> None:
    """Self-heal Workstation server & trim idle CPU hogs without fighting shutdown."""
    try:
        if idle_s < threshold:
            want_antigem = os.environ.get("BADGYM_START_ANTIGEM", "0") == "1" or (STATE_DIR / "antigem_wanted").is_file()
            if want_antigem and shutil.which("antigem"):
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
        subprocess.run(
            ["bash", "-lc", "renice -n 10 $(pgrep -f 'chromium|x11vnc|websockify|pulseaudio' 2>/dev/null) >/dev/null 2>&1 || true"],
            check=False,
        )
        if idle_s >= max(600, threshold):
            subprocess.run(["pkill", "-f", "[c]hromium"], check=False)
    except Exception:
        pass


def _query_codespace_state(cs_name: str, env: dict[str, str]) -> str:
    if not shutil.which("gh"):
        return "GH_MISSING"
    res = subprocess.run(
        ["gh", "api", f"/user/codespaces/{cs_name}"],
        env=env,
        text=True,
        capture_output=True,
        timeout=15,
    )
    if res.returncode != 0 or not res.stdout.strip():
        return f"API_ERR({res.returncode})"
    try:
        return str(json.loads(res.stdout).get("state") or "UNKNOWN")
    except Exception:
        return "PARSE_ERR"


def stop_and_verify_codespace(cs_name: str, *, poll_attempts: int = 4, poll_interval_s: float = 3.0) -> dict:
    """Stop Codespace via multi-backend cascade and strictly verify state becomes ShuttingDown/Shutdown."""
    attempts: list[dict] = []
    if not cs_name:
        return {"ok": False, "verified_state": "NO_CS_NAME", "attempts": attempts}
    if not shutil.which("gh"):
        return {"ok": False, "verified_state": "GH_MISSING", "attempts": attempts}

    clean_env = {k: v for k, v in os.environ.items() if k not in ("GITHUB_TOKEN", "GH_TOKEN")}
    full_env = dict(os.environ)

    strategies = [
        ("gh_api_stop_user_auth", ["gh", "api", "-X", "POST", f"/user/codespaces/{cs_name}/stop"], clean_env),
        ("gh_cli_stop_user_auth", ["gh", "codespace", "stop", "-c", cs_name], clean_env),
        ("gh_api_stop_env_token", ["gh", "api", "-X", "POST", f"/user/codespaces/{cs_name}/stop"], full_env),
    ]

    for label, cmd, env in strategies:
        try:
            res = subprocess.run(cmd, env=env, text=True, capture_output=True, timeout=25)
            err_tail = (res.stderr or res.stdout or "").strip()[:180]
        except Exception as exc:
            res = None
            err_tail = str(exc)[:180]

        verified_state = "UNKNOWN"
        for p_idx in range(max(1, poll_attempts)):
            try:
                verified_state = _query_codespace_state(cs_name, env)
            except Exception as exc:
                verified_state = f"ERR:{exc}"
            if verified_state in ("ShuttingDown", "Shutdown"):
                break
            if p_idx < poll_attempts - 1:
                time.sleep(poll_interval_s)

        attempts.append({
            "strategy": label,
            "rc": res.returncode if res is not None else -1,
            "detail": err_tail,
            "verified_state": verified_state,
        })
        if verified_state in ("ShuttingDown", "Shutdown"):
            return {"ok": True, "verified_state": verified_state, "strategy": label, "attempts": attempts}

    final_state = attempts[-1]["verified_state"] if attempts else "UNKNOWN"
    return {"ok": False, "verified_state": final_state, "attempts": attempts}


def _write_verify_state(payload: dict) -> None:
    try:
        STATE_DIR.mkdir(parents=True, exist_ok=True)
        tmp = VERIFY_PATH.with_suffix(".tmp")
        tmp.write_text(json.dumps(payload, indent=2), encoding="utf-8")
        tmp.replace(VERIFY_PATH)
    except OSError:
        pass


def evaluate_once(*, dry_run: bool = False, threshold_override: int | None = None) -> dict:
    raw_thr = os.environ.get("WORKSTATION_IDLE_SECONDS", str(DEFAULT_IDLE_SECONDS))
    try:
        env_thr = max(300, int(raw_thr))
    except ValueError:
        env_thr = DEFAULT_IDLE_SECONDS
    threshold = threshold_override if threshold_override is not None else env_thr

    queued = active_queue_tasks()
    procs = active_busy_processes()
    if (queued > 0 or len(procs) > 0) and not dry_run:
        _touch_file(LAST_BUSY_FILE)

    idle_s = max(0, int(time.time() - last_user_activity_ts()))
    if not dry_run:
        heal_and_govern_processes(idle_s, threshold)

    armed = AUTO_STOP_ARMED_FILE.exists()
    should_stop = (queued == 0 and len(procs) == 0) and (armed or idle_s >= threshold)
    cs_name = resolve_codespace_name()

    decision: dict = {
        "ts_utc": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()),
        "codespace_name": cs_name,
        "idle_seconds": idle_s,
        "threshold_seconds": threshold,
        "queued_or_running_tasks": queued,
        "busy_processes": procs,
        "auto_stop_armed": armed,
        "should_stop": should_stop,
        "stopped": False,
        "verified_state": "Available",
    }

    if not decision["should_stop"]:
        if not dry_run:
            try:
                quota_ledger.record_heartbeat()
                telemetry_sync.publish_once("Available")
            except Exception:
                pass
            _write_verify_state(decision)
        return decision

    reason = "Auto-stop armed & 0 active jobs (Failsafe-2)" if armed else f"Idle for {idle_s}s (>= {threshold}s) with 0 active jobs"
    cp = checkpoint_work(reason)
    decision["checkpoint"] = cp
    _log(f"TRIGGERING STOP for {cs_name}: {reason}")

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

        stop_res = stop_and_verify_codespace(cs_name)
        decision["stopped"] = bool(stop_res.get("ok"))
        decision["verified_state"] = stop_res.get("verified_state", "UNKNOWN")
        decision["stop_attempts"] = stop_res.get("attempts", [])
        _log(f"STOP VERIFY RESULT for {cs_name}: ok={decision['stopped']} state={decision['verified_state']}")

        if decision["stopped"]:
            if AUTO_STOP_ARMED_FILE.exists():
                AUTO_STOP_ARMED_FILE.unlink(missing_ok=True)
        else:
            # Re-open ledger heartbeat so next cycle retries stop reliably instead of giving up
            quota_ledger.record_heartbeat()
        _write_verify_state(decision)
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

    cs_name = resolve_codespace_name()
    _log(f"auto_stop_guard daemon started (cs={cs_name}, default_idle={DEFAULT_IDLE_SECONDS}s)")
    quota_ledger.record_start(reason="guard_daemon")
    while True:
        try:
            res = evaluate_once(dry_run=args.dry_run, threshold_override=args.threshold_seconds)
            if res.get("stopped"):
                _log(f"Daemon exiting cleanly after verified stop: {res.get('verified_state')}")
                break
            if res.get("should_stop") and not res.get("stopped"):
                _log(f"Stop verification failed ({res.get('verified_state')}); will retry in 15s.")
        except Exception as exc:
            _log(f"Guard loop error (continuing): {exc}")
        time.sleep(15)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
