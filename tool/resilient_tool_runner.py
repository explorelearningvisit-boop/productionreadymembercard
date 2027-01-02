#!/usr/bin/env python3
"""Self-Healing Resilient Tool Runner & Failure Knowledge Recorder.

Wraps CLI/tool commands (`flutter`, `python3`, `git`, `opencode`, `codex`,
`chromium-browser`) so transient or known environment failures never stall work:
  1. Diagnoses failure root cause from stdout/stderr (`cwd_mismatch`, `pub_missing`,
     `rate_limit_429`, `sandbox_chromium`, `stale_lock`, `timeout`).
  2. Applies the matching sanctioned auto-recovery once and re-executes.
  3. Persists every outcome & recovery recipe into `.antigem/repo_knowledge.db`
     (`tool_execution_history` table) for all future sessions across all AI agents.
"""
from __future__ import annotations

import argparse
import json
import re
import sqlite3
import subprocess
import sys
import time
from pathlib import Path
from typing import Any

REPO_ROOT = Path(__file__).resolve().parents[1]
DB_PATH = REPO_ROOT / ".antigem" / "repo_knowledge.db"
TOOL_DIR = Path(__file__).resolve().parent
if str(TOOL_DIR) not in sys.path:
    sys.path.insert(0, str(TOOL_DIR))

import provider_quota_guard as pqg  # noqa: E402

_FAILURE_RULES: list[tuple[str, re.Pattern[str], str]] = [
    ("pub_missing", re.compile(r"Waiting for another flutter command|Target of URI doesn't exist|package_config\.json", re.I), "Run flutter pub get --offline / clean pub lock"),
    ("rate_limit_429", re.compile(r"429|free-limit|usage\s+limit\s+reached|quota|resource_exhausted", re.I), "Record model cooldown & switch to next healthy fallback model"),
    ("chromium_sandbox", re.compile(r"Running as root without --no-sandbox|zygote|sandbox", re.I), "Inject --no-sandbox --headless --disable-gpu for Termux Chromium"),
    ("cwd_mismatch", re.compile(r"No pubspec\.yaml file found|not a git repository", re.I), "Force working directory to bad-gym REPO_ROOT"),
    ("git_lock", re.compile(r"index\.lock.*File exists|Unable to create.*\.lock", re.I), "Wait briefly and report stale git lock cleanly"),
]


def _ensure_history_table(conn: sqlite3.Connection) -> None:
    conn.execute(
        """
        CREATE TABLE IF NOT EXISTS tool_execution_history (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            ts_utc TEXT NOT NULL,
            tool_name TEXT NOT NULL,
            command TEXT NOT NULL,
            cwd TEXT NOT NULL,
            exit_code INTEGER NOT NULL,
            recovered INTEGER NOT NULL DEFAULT 0,
            diagnosis TEXT NOT NULL DEFAULT '',
            recovery_action TEXT NOT NULL DEFAULT '',
            duration_ms INTEGER NOT NULL DEFAULT 0,
            summary TEXT NOT NULL DEFAULT ''
        )
        """
    )


def record_outcome(
    *,
    tool_name: str,
    command: list[str],
    cwd: str,
    exit_code: int,
    recovered: bool,
    diagnosis: str,
    recovery_action: str,
    duration_ms: int,
    summary: str,
) -> None:
    DB_PATH.parent.mkdir(parents=True, exist_ok=True)
    with sqlite3.connect(DB_PATH) as conn:
        _ensure_history_table(conn)
        conn.execute(
            """
            INSERT INTO tool_execution_history
            (ts_utc, tool_name, command, cwd, exit_code, recovered, diagnosis, recovery_action, duration_ms, summary)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            """,
            (
                time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()),
                tool_name,
                " ".join(command)[:400],
                cwd,
                exit_code,
                int(recovered),
                diagnosis,
                recovery_action,
                duration_ms,
                summary[:400],
            ),
        )
        conn.commit()


def diagnose_failure(output: str) -> tuple[str, str]:
    for code, pat, hint in _FAILURE_RULES:
        if pat.search(output or ""):
            return code, hint
    return "unknown_failure", "Inspect stderr tail and fix root cause"


def _build_recovery_cmd(cmd: list[str], diagnosis: str) -> tuple[list[str] | None, str]:
    if not cmd:
        return None, ""
    if diagnosis == "rate_limit_429" and cmd[0].endswith("opencode"):
        # Swap `-m <model>` to next healthy fallback model
        next_route = pqg.select_best_provider("fast_free")
        fallback_model = str(next_route.get("selectedModel") or "openrouter/openrouter/free")
        new_cmd = list(cmd)
        if "-m" in new_cmd:
            idx = new_cmd.index("-m")
            if idx + 1 < len(new_cmd):
                old_model = new_cmd[idx + 1]
                if old_model != fallback_model:
                    pqg._sync_swarm_cooldown(f"opencode:{old_model}", time.time() + 6 * 3600, "rate_limit_429")
                    new_cmd[idx + 1] = fallback_model
                    return new_cmd, f"Switched model {old_model} -> {fallback_model}"
        return None, ""
    if diagnosis == "chromium_sandbox" and "chromium" in cmd[0]:
        extra = [f for f in ("--no-sandbox", "--headless", "--disable-gpu") if f not in cmd]
        if extra:
            return [cmd[0], *extra, *cmd[1:]], f"Added Termux Chromium flags: {' '.join(extra)}"
    if diagnosis == "pub_missing" and cmd[0] == "flutter":
        subprocess.run(
            ["flutter", "pub", "get", "--offline"],
            cwd=REPO_ROOT,
            stdin=subprocess.DEVNULL,
            capture_output=True,
            text=True,
            timeout=45,
        )
        return cmd, "Ran flutter pub get --offline before retry"
    if diagnosis == "cwd_mismatch":
        return cmd, f"Retried with cwd={REPO_ROOT}"
    return None, ""


def run_resilient(
    cmd: list[str],
    *,
    cwd: Path | None = None,
    timeout: int = 120,
    allow_recovery: bool = True,
) -> dict[str, Any]:
    work_dir = cwd if (cwd and cwd.exists()) else REPO_ROOT
    tool_name = Path(cmd[0]).name if cmd else "unknown"
    t0 = time.monotonic()

    try:
        proc = subprocess.run(
            cmd,
            cwd=work_dir,
            stdin=subprocess.DEVNULL,
            capture_output=True,
            text=True,
            timeout=timeout,
        )
        out = (proc.stdout or "") + ("\n" + proc.stderr if proc.stderr else "")
        code = proc.returncode
    except subprocess.TimeoutExpired:
        ms = int((time.monotonic() - t0) * 1000)
        record_outcome(
            tool_name=tool_name,
            command=cmd,
            cwd=str(work_dir),
            exit_code=124,
            recovered=False,
            diagnosis="timeout",
            recovery_action="increase_timeout_or_split",
            duration_ms=ms,
            summary=f"Timed out after {timeout}s",
        )
        return {"ok": False, "exitCode": 124, "diagnosis": "timeout", "output": f"Timed out after {timeout}s"}

    if code == 0:
        ms = int((time.monotonic() - t0) * 1000)
        record_outcome(
            tool_name=tool_name,
            command=cmd,
            cwd=str(work_dir),
            exit_code=0,
            recovered=False,
            diagnosis="",
            recovery_action="",
            duration_ms=ms,
            summary=out.strip()[-250:],
        )
        return {"ok": True, "exitCode": 0, "recovered": False, "durationMs": ms, "output": out}

    diag, hint = diagnose_failure(out)
    if allow_recovery:
        retry_cmd, action = _build_recovery_cmd(cmd, diag)
        if retry_cmd is not None:
            proc2 = subprocess.run(
                retry_cmd,
                cwd=REPO_ROOT,
                stdin=subprocess.DEVNULL,
                capture_output=True,
                text=True,
                timeout=timeout,
            )
            out2 = (proc2.stdout or "") + ("\n" + proc2.stderr if proc2.stderr else "")
            ms = int((time.monotonic() - t0) * 1000)
            ok2 = proc2.returncode == 0
            record_outcome(
                tool_name=tool_name,
                command=retry_cmd,
                cwd=str(REPO_ROOT),
                exit_code=proc2.returncode,
                recovered=ok2,
                diagnosis=diag,
                recovery_action=action,
                duration_ms=ms,
                summary=out2.strip()[-250:],
            )
            return {
                "ok": ok2,
                "exitCode": proc2.returncode,
                "recovered": ok2,
                "diagnosis": diag,
                "recoveryAction": action,
                "durationMs": ms,
                "output": out2,
            }

    ms = int((time.monotonic() - t0) * 1000)
    record_outcome(
        tool_name=tool_name,
        command=cmd,
        cwd=str(work_dir),
        exit_code=code,
        recovered=False,
        diagnosis=diag,
        recovery_action=hint,
        duration_ms=ms,
        summary=out.strip()[-250:],
    )
    return {
        "ok": False,
        "exitCode": code,
        "recovered": False,
        "diagnosis": diag,
        "hint": hint,
        "durationMs": ms,
        "output": out,
    }


def recent_history(limit: int = 12) -> list[dict[str, Any]]:
    if not DB_PATH.exists():
        return []
    with sqlite3.connect(DB_PATH) as conn:
        _ensure_history_table(conn)
        conn.row_factory = sqlite3.Row
        rows = conn.execute(
            "SELECT ts_utc, tool_name, exit_code, recovered, diagnosis, recovery_action, duration_ms FROM tool_execution_history ORDER BY id DESC LIMIT ?",
            (limit,),
        ).fetchall()
    return [dict(r) for r in rows]


def submit_detached_task(
    cmd: list[str],
    *,
    cwd: Path | None = None,
    endpoint: str = "http://127.0.0.1:8787/api/tasks",
    log_dir: Path | None = None,
) -> dict[str, Any]:
    """Run >8s commands in Cloud Workstation (:8787) or detached tmux so chat never cancels them."""
    import shlex
    import urllib.request

    work_dir = cwd or REPO_ROOT
    shell_cmd = f"cd {shlex.quote(str(work_dir))} && " + " ".join(shlex.quote(c) for c in cmd)
    token_file = Path.home() / ".config" / "badgym-workstation" / "token"
    token = token_file.read_text(encoding="utf-8").strip() if token_file.exists() else ""

    if token:
        try:
            body = json.dumps({"agent": "shell", "kind": "shell", "prompt": shell_cmd}).encode("utf-8")
            req = urllib.request.Request(
                endpoint,
                data=body,
                headers={"Content-Type": "application/json", "Authorization": f"Bearer {token}"},
                method="POST",
            )
            with urllib.request.urlopen(req, timeout=3) as resp:
                data = json.loads(resp.read().decode("utf-8"))
            task = data.get("task") or data
            tid = task.get("id", "")
            return {
                "ok": True,
                "mode": "workstation_8787",
                "taskId": tid,
                "logPath": str((log_dir or (REPO_ROOT / ".workstation" / "logs")) / f"{tid}.log") if tid else "",
                "status": task.get("status", "QUEUED"),
            }
        except Exception:
            pass

    import shutil
    stamp = int(time.time())
    target_log_dir = log_dir or (REPO_ROOT / ".workstation" / "logs")
    target_log_dir.mkdir(parents=True, exist_ok=True)
    log_path = target_log_dir / f"detached_{stamp}.log"
    if shutil.which("tmux"):
        sess = f"bg_{stamp}"
        subprocess.run(
            ["tmux", "new-session", "-d", "-s", sess, f"({shell_cmd}) > {shlex.quote(str(log_path))} 2>&1"],
            cwd=work_dir,
            stdin=subprocess.DEVNULL,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            timeout=5,
            check=False,
        )
        return {"ok": True, "mode": "tmux", "session": sess, "logPath": str(log_path)}

    with open(log_path, "ab") as lf:
        proc = subprocess.Popen(
            ["bash", "-lc", shell_cmd],
            cwd=work_dir,
            stdin=subprocess.DEVNULL,
            stdout=lf,
            stderr=subprocess.STDOUT,
            start_new_session=True,
        )
    return {"ok": True, "mode": "nohup", "pid": proc.pid, "logPath": str(log_path)}


def main() -> int:
    ap = argparse.ArgumentParser(description="Self-healing tool runner")
    ap.add_argument("--history", action="store_true", help="Show recent tool runs & recoveries from SQLite")
    ap.add_argument("--detach", action="store_true", help="Submit command to persistent :8787/tmux so chat never cancels it")
    ap.add_argument("--timeout", type=int, default=120)
    ap.add_argument("--cmd", nargs=argparse.REMAINDER, help="Command to run (after --cmd)")
    args = ap.parse_args()

    if args.history:
        print(json.dumps({"ok": True, "history": recent_history()}, indent=2))
        return 0
    if not args.cmd:
        ap.print_help()
        return 1
    if args.detach:
        print(json.dumps(submit_detached_task(args.cmd), indent=2))
        return 0
    res = run_resilient(args.cmd, timeout=args.timeout)
    print(json.dumps({k: v for k, v in res.items() if k != "output"}, indent=2))
    if res.get("output"):
        print(res["output"][-1800:])
    return 0 if res.get("ok") else int(res.get("exitCode") or 1)


if __name__ == "__main__":
    raise SystemExit(main())
