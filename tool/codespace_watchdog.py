#!/usr/bin/env python3
"""
Universal Phone/Termux Codespace Auto-Stop Watchdog & Strict Verifier (0 LLM Tokens).

Solves the exact problem where GitHub Codespaces stay running after Antigravity stops working:
  1. Watches BOTH local Antigravity (`~/.gemini/antigravity-cli/conversations/*.db*` & `.db-wal`)
     AND remote Codespace `/healthz` (`active_agents`, `idle_seconds`, running tasks).
  2. When Antigravity and all agents are idle for `--idle-seconds` (default 480s = 8m,
     strictly inside 5-10 min), stops the Codespace via multi-backend cascade (`gh api` + `gh codespace stop`).
  3. STRICT VERIFICATION: Polls `gh api /user/codespaces/<name>` until state is confirmed
     `ShuttingDown` or `Shutdown`. Retries automatically if still `Available`, and logs
     verifiable proof into `.antigem/codespace_watchdog_verify.json` + `.antigem/repo_knowledge.db`.
  4. `--verify-cloud-guard`: Checks on Codespace that `monitoring/auto_stop_guard.py --daemon`
     is alive, logging fresh heartbeats, and able to stop Codespace cleanly (auto-heals if dead).
"""
from __future__ import annotations

import argparse
import json
import os
import shutil
import sqlite3
import ssl
import subprocess
import sys
import time
import urllib.request
from pathlib import Path
from typing import Any

REPO_ROOT = Path(__file__).resolve().parents[1]
TOOL_DIR = Path(__file__).resolve().parent
if str(TOOL_DIR) not in sys.path:
    sys.path.insert(0, str(TOOL_DIR))

DEFAULT_CS_NAME = os.environ.get("BADGYM_CODESPACE_NAME", "glowing-funicular-6v4j7vvwgxq6fx54p")
DEFAULT_MONITOR_URL = os.environ.get("BADGYM_MONITOR_URL", "https://codespaces-6760ae.tail91cd24.ts.net:8443")
VERIFY_FILE = REPO_ROOT / ".antigem" / "codespace_watchdog_verify.json"
REPO_DB = REPO_ROOT / ".antigem" / "repo_knowledge.db"


def _notify(title: str, content: str) -> None:
    notif = shutil.which("termux-notification")
    if not notif:
        return
    try:
        subprocess.run(
            [notif, "--id", "badgym_codespace_watchdog", "--title", title, "--content", content],
            stdin=subprocess.DEVNULL,
            capture_output=True,
            timeout=5,
        )
    except Exception:
        pass


def _record_db_audit(command: str, ok: bool, detail: str) -> None:
    if not REPO_DB.is_file():
        return
    try:
        with sqlite3.connect(str(REPO_DB), timeout=5) as conn:
            conn.execute(
                """
                CREATE TABLE IF NOT EXISTS tool_execution_history (
                    id INTEGER PRIMARY KEY AUTOINCREMENT,
                    ts_utc TEXT NOT NULL,
                    command TEXT NOT NULL,
                    cwd TEXT NOT NULL,
                    exit_code INTEGER NOT NULL,
                    diagnosis TEXT,
                    recovery_action TEXT,
                    attempts INTEGER NOT NULL,
                    output_tail TEXT
                )
                """
            )
            conn.execute(
                """
                INSERT INTO tool_execution_history
                (ts_utc, command, cwd, exit_code, diagnosis, recovery_action, attempts, output_tail)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?)
                """,
                (
                    time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()),
                    command[:240],
                    str(REPO_ROOT),
                    0 if ok else 1,
                    "verified_ok" if ok else "verification_failed",
                    "codespace_watchdog",
                    1,
                    detail[:500],
                ),
            )
            conn.commit()
    except Exception:
        pass


def _save_verify(data: dict[str, Any]) -> None:
    VERIFY_FILE.parent.mkdir(parents=True, exist_ok=True)
    tmp = VERIFY_FILE.with_suffix(".tmp")
    tmp.write_text(json.dumps(data, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    tmp.replace(VERIFY_FILE)


def get_codespace_info(cs_name: str = DEFAULT_CS_NAME) -> dict[str, Any]:
    if not shutil.which("gh"):
        return {"ok": False, "state": "GH_MISSING"}
    try:
        res = subprocess.run(
            ["gh", "api", f"/user/codespaces/{cs_name}"],
            text=True,
            capture_output=True,
            timeout=20,
        )
        if res.returncode != 0 or not res.stdout.strip():
            return {"ok": False, "state": f"API_ERR_{res.returncode}", "error": (res.stderr or "").strip()[:200]}
        obj = json.loads(res.stdout)
        return {
            "ok": True,
            "name": obj.get("name", cs_name),
            "state": obj.get("state", "UNKNOWN"),
            "last_used_at": obj.get("last_used_at", ""),
            "updated_at": obj.get("updated_at", ""),
            "pending_operation": bool(obj.get("pending_operation", False)),
            "idle_timeout_minutes": obj.get("idle_timeout_minutes", 30),
        }
    except Exception as exc:
        return {"ok": False, "state": "EXCEPTION", "error": str(exc)[:200]}


def fetch_remote_healthz(base_url: str = DEFAULT_MONITOR_URL) -> dict[str, Any]:
    ctx = ssl._create_unverified_context()
    try:
        req = urllib.request.Request(f"{base_url.rstrip('/')}/healthz")
        with urllib.request.urlopen(req, timeout=6, context=ctx) as resp:
            if resp.status == 200:
                return json.loads(resp.read().decode("utf-8"))
    except Exception:
        pass
    return {}


def local_antigravity_last_activity_ts() -> float:
    ts = 0.0
    home = Path.home()
    for folder in (
        home / ".gemini" / "antigravity-cli" / "conversations",
        home / ".gemini" / "antigravity-ide" / "conversations",
    ):
        if folder.is_dir():
            for pat in ("*.db", "*.db-wal"):
                for p in folder.glob(pat):
                    try:
                        ts = max(ts, p.stat().st_mtime)
                    except OSError:
                        pass
    for p in (
        home / ".codex" / "state_5.sqlite-wal",
        home / ".local" / "share" / "opencode" / "opencode.db-wal",
    ):
        if p.is_file():
            try:
                ts = max(ts, p.stat().st_mtime)
            except OSError:
                pass
    return ts


def stop_and_verify_codespace(
    cs_name: str = DEFAULT_CS_NAME,
    *,
    max_verify_wait_s: int = 90,
    poll_interval_s: float = 5.0,
) -> dict[str, Any]:
    """Strictly stop Codespace and poll GitHub API until ShuttingDown/Shutdown is verified."""
    if not shutil.which("gh"):
        res = {"ok": False, "codespace": cs_name, "verified_state": "GH_MISSING", "attempts": []}
        _save_verify(res)
        return res

    info = get_codespace_info(cs_name)
    if info.get("ok") and info.get("state") in ("Shutdown", "ShuttingDown"):
        res = {
            "ok": True,
            "codespace": cs_name,
            "verified_state": info["state"],
            "already_stopped": True,
            "checked_at_utc": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()),
        }
        _save_verify(res)
        _record_db_audit(f"codespace_watchdog --stop-and-verify {cs_name}", True, f"already={info['state']}")
        return res

    attempts: list[dict[str, Any]] = []
    cmds = [
        ("gh_api_stop", ["gh", "api", "-X", "POST", f"/user/codespaces/{cs_name}/stop"]),
        ("gh_cli_stop", ["gh", "codespace", "stop", "-c", cs_name]),
    ]

    for label, cmd in cmds:
        try:
            proc = subprocess.run(cmd, text=True, capture_output=True, timeout=25)
            attempts.append({
                "strategy": label,
                "rc": proc.returncode,
                "detail": (proc.stderr or proc.stdout or "").strip()[:180],
            })
        except Exception as exc:
            attempts.append({"strategy": label, "rc": -1, "detail": str(exc)[:180]})

        deadline = time.time() + max(5, max_verify_wait_s // 2)
        last_state = "UNKNOWN"
        while time.time() <= deadline:
            cur = get_codespace_info(cs_name)
            last_state = str(cur.get("state") or "UNKNOWN")
            if last_state in ("ShuttingDown", "Shutdown"):
                out = {
                    "ok": True,
                    "codespace": cs_name,
                    "verified_state": last_state,
                    "strategy": label,
                    "attempts": attempts,
                    "verified_at_utc": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()),
                }
                _save_verify(out)
                _record_db_audit(f"codespace_watchdog --stop-and-verify {cs_name}", True, f"{label} -> {last_state}")
                _notify("BAD GYM Codespace Stopped", f"{cs_name}: verified {last_state}")
                return out
            time.sleep(max(1.0, poll_interval_s))

    final_info = get_codespace_info(cs_name)
    out = {
        "ok": False,
        "codespace": cs_name,
        "verified_state": final_info.get("state", "UNKNOWN"),
        "attempts": attempts,
        "verified_at_utc": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()),
    }
    _save_verify(out)
    _record_db_audit(f"codespace_watchdog --stop-and-verify {cs_name}", False, json.dumps(attempts)[:400])
    _notify("BAD GYM Codespace Stop FAILED", f"{cs_name} still {out['verified_state']}")
    return out


def verify_cloud_guard(cs_name: str = DEFAULT_CS_NAME, *, auto_heal: bool = True) -> dict[str, Any]:
    """Verify via SSH that auto_stop_guard.py --daemon is running and logging in Codespace."""
    info = get_codespace_info(cs_name)
    if not info.get("ok") or info.get("state") != "Available":
        return {"ok": False, "reason": f"Codespace not Available (state={info.get('state')})", "info": info}

    remote_py = (
        "cd /workspaces/productionreadymembercard && "
        "python3 - <<'PY'\n"
        "import json, pathlib, subprocess, time\n"
        "pg = subprocess.run(['pgrep', '-af', 'monitoring/auto_stop_guard.py'], text=True, capture_output=True)\n"
        "alive = pg.returncode == 0\n"
        "vf = pathlib.Path('.workstation/auto_stop_verify.json')\n"
        "vdata = json.loads(vf.read_text()) if vf.is_file() else {}\n"
        "age = round(time.time() - vf.stat().st_mtime, 1) if vf.is_file() else -1\n"
        "logf = pathlib.Path('.workstation/logs/auto_stop_guard.log')\n"
        "log_size = logf.stat().st_size if logf.is_file() else 0\n"
        "gh_ok = subprocess.run(['gh', 'api', '/user/codespaces/' + '${CS_NAME}', '--jq', '.state'], "
        "env={k:v for k,v in __import__('os').environ.items() if k not in ('GITHUB_TOKEN','GH_TOKEN')}, "
        "capture_output=True, text=True)\n"
        "print(json.dumps({'alive': alive, 'pids': pg.stdout.strip().splitlines(), "
        "'verify_age_s': age, 'log_bytes': log_size, 'gh_stop_auth_ok': gh_ok.returncode == 0, "
        "'gh_state': gh_ok.stdout.strip(), 'last_eval': vdata}))\n"
        "PY"
    ).replace("${CS_NAME}", cs_name)

    res = subprocess.run(
        ["gh", "codespace", "ssh", "-c", cs_name, "--", remote_py],
        text=True,
        capture_output=True,
        timeout=45,
    )
    if res.returncode != 0:
        return {"ok": False, "reason": "ssh_failed", "stderr": (res.stderr or "")[:300]}

    try:
        status = json.loads(res.stdout.strip().splitlines()[-1])
    except Exception:
        return {"ok": False, "reason": "parse_failed", "raw": res.stdout[:400]}

    healed = False
    if auto_heal and (not status.get("alive") or status.get("verify_age_s", -1) > 60 or status.get("verify_age_s", -1) < 0):
        heal_cmd = (
            "cd /workspaces/productionreadymembercard && "
            "pkill -f 'monitoring/auto_stop_guard.py' >/dev/null 2>&1 || true && "
            "nohup /opt/workstation-venv/bin/python3 monitoring/auto_stop_guard.py --daemon "
            ">>.workstation/logs/auto_stop_guard.log 2>&1 < /dev/null &"
        )
        subprocess.run(["gh", "codespace", "ssh", "-c", cs_name, "--", heal_cmd], capture_output=True, timeout=30)
        time.sleep(3)
        healed = True
        res2 = subprocess.run(["gh", "codespace", "ssh", "-c", cs_name, "--", remote_py], text=True, capture_output=True, timeout=45)
        if res2.returncode == 0 and res2.stdout.strip():
            try:
                status = json.loads(res2.stdout.strip().splitlines()[-1])
            except Exception:
                pass

    ok = bool(status.get("alive")) and bool(status.get("gh_stop_auth_ok"))
    out = {"ok": ok, "healed": healed, "codespace": cs_name, "guard_status": status}
    _save_verify(out)
    _record_db_audit(f"codespace_watchdog --verify-cloud-guard {cs_name}", ok, json.dumps(status)[:400])
    return out


def watch_loop(
    *,
    cs_name: str = DEFAULT_CS_NAME,
    idle_seconds: int = 480,
    interval_seconds: int = 30,
    max_cycles: int = 0,
) -> int:
    """0-token daemon: waits 5-10 min after Antigravity stops working, stops Codespace & strictly verifies."""
    cycles = 0
    while max_cycles == 0 or cycles < max_cycles:
        cycles += 1
        info = get_codespace_info(cs_name)
        state = str(info.get("state") or "UNKNOWN")

        if state in ("Shutdown", "ShuttingDown"):
            time.sleep(max(30, interval_seconds * 3))
            continue

        if state == "Available":
            hz = fetch_remote_healthz()
            remote_agents = hz.get("active_agents") or []
            remote_idle = int(hz.get("idle_seconds") or 0) if hz else -1
            local_ts = local_antigravity_last_activity_ts()
            local_idle = int(time.time() - local_ts) if local_ts > 0 else idle_seconds

            # Only stop when BOTH local Antigravity and remote Codespace agents have stopped working
            effective_idle = min(local_idle, remote_idle) if remote_idle >= 0 else local_idle
            no_active_work = (not remote_agents) or (remote_idle >= idle_seconds)
            if no_active_work and effective_idle >= idle_seconds:
                stop_res = stop_and_verify_codespace(cs_name)
                _save_verify({
                    "trigger": "phone_watchdog_idle",
                    "local_idle_s": local_idle,
                    "remote_idle_s": remote_idle,
                    "threshold_s": idle_seconds,
                    "result": stop_res,
                })
        time.sleep(max(10, interval_seconds))
    return 0


def main() -> int:
    ap = argparse.ArgumentParser(description="Fail-Proof GitHub Codespace Auto-Stop & Strict Verifier")
    ap.add_argument("--codespace", default=DEFAULT_CS_NAME)
    ap.add_argument("--status", action="store_true")
    ap.add_argument("--stop-and-verify", action="store_true")
    ap.add_argument("--verify-cloud-guard", action="store_true")
    ap.add_argument("--watch", action="store_true")
    ap.add_argument("--idle-seconds", type=int, default=480, help="Seconds idle after Antigravity stops (default 480 = 8m)")
    ap.add_argument("--interval", type=int, default=30)
    ap.add_argument("--max-cycles", type=int, default=0)
    args = ap.parse_args()

    if args.stop_and_verify:
        res = stop_and_verify_codespace(args.codespace)
        print(json.dumps(res, indent=2, ensure_ascii=False))
        return 0 if res.get("ok") else 1

    if args.verify_cloud_guard:
        res = verify_cloud_guard(args.codespace)
        print(json.dumps(res, indent=2, ensure_ascii=False))
        return 0 if res.get("ok") else 1

    if args.watch:
        return watch_loop(
            cs_name=args.codespace,
            idle_seconds=max(300, args.idle_seconds),
            interval_seconds=args.interval,
            max_cycles=args.max_cycles,
        )

    info = get_codespace_info(args.codespace)
    hz = fetch_remote_healthz()
    local_ts = local_antigravity_last_activity_ts()
    out = {
        "codespace": info,
        "remote_healthz": hz,
        "local_antigravity_idle_seconds": int(time.time() - local_ts) if local_ts > 0 else None,
        "last_verify": json.loads(VERIFY_FILE.read_text(encoding="utf-8")) if VERIFY_FILE.is_file() else None,
    }
    print(json.dumps(out, indent=2, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
