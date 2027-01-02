#!/usr/bin/env python3
"""
Universal Cloud AI Workstation Server (Port 8787)
Provides:
  - Token-authenticated Live Monitoring Dashboard UI + REST/SSE API
  - Persistent SQLite Task Queue with detached worker execution (survives phone offline)
  - Sanitized CPU/RAM/Disk, Git, MCP, CI, Provider, and APK build telemetry
  - Manual controls with confirmation guards
"""
from __future__ import annotations

import argparse
import hashlib
import json
import mimetypes
import os
import re
import secrets
import shutil
import signal
import sqlite3
import subprocess
import sys
import threading
import time
import urllib.parse
from http import cookies
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import quota_ledger  # noqa: E402
import telemetry_sync  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
STATE_DIR = ROOT / ".workstation"
LOGS_DIR = STATE_DIR / "logs"
BUILDS_DIR = STATE_DIR / "builds"
CHECKPOINTS_DIR = STATE_DIR / "checkpoints"
UPLOADS_DIR = STATE_DIR / "uploads"
DB_PATH = STATE_DIR / "workstation.db"
ACTIVITY_FILE = STATE_DIR / "last_activity.ts"
TOKEN_FILE = Path.home() / ".config" / "badgym-workstation" / "token"
HTML_PATH = Path(__file__).resolve().parent / "index.html"

SECRET_PATTERNS = [
    re.compile(r"gh[opusr]_[A-Za-z0-9_]{12,}"),
    re.compile(r"github_pat_[A-Za-z0-9_]{16,}"),
    re.compile(r"(?<![A-Za-z0-9])sk-[A-Za-z0-9\-_]{16,}"),
    re.compile(r"tskey-[A-Za-z0-9\-_]{12,}"),
    re.compile(r"(?i)(authorization:\s*bearer\s+|token=)[^\s&\"']+"),
]

_DB_LOCK = threading.Lock()
_CI_CACHE: dict[str, object] = {"ts": 0.0, "runs": []}
_AUTO_STOP_TASKS: set[str] = set()
AUTO_STOP_ARMED_FILE = STATE_DIR / "auto_stop_armed"
_WV_LOCK = threading.Lock()
_WV_QUEUE: list[dict] = []
_WV_RESULTS: dict[str, dict] = {}
_WV_EVENTS: dict[str, threading.Event] = {}


def scrub_secrets(text: str) -> str:
    out = text
    for pat in SECRET_PATTERNS:
        out = pat.sub("[REDACTED]", out)
    return out


def ensure_token() -> str:
    env_tok = os.environ.get("WORKSTATION_TOKEN", "").strip()
    if env_tok:
        return env_tok
    TOKEN_FILE.parent.mkdir(parents=True, exist_ok=True)
    if TOKEN_FILE.exists():
        tok = TOKEN_FILE.read_text().strip()
        if tok:
            return tok
    tok = secrets.token_urlsafe(24)
    TOKEN_FILE.write_text(tok + "\n")
    os.chmod(TOKEN_FILE, 0o600)
    return tok


def touch_activity() -> None:
    STATE_DIR.mkdir(parents=True, exist_ok=True)
    ACTIVITY_FILE.write_text(str(time.time()))


def init_db() -> None:
    STATE_DIR.mkdir(parents=True, exist_ok=True)
    LOGS_DIR.mkdir(parents=True, exist_ok=True)
    BUILDS_DIR.mkdir(parents=True, exist_ok=True)
    CHECKPOINTS_DIR.mkdir(parents=True, exist_ok=True)
    with _DB_LOCK:
        conn = sqlite3.connect(str(DB_PATH))
        try:
            conn.executescript(
                """
                PRAGMA journal_mode=WAL;
                CREATE TABLE IF NOT EXISTS tasks (
                    id TEXT PRIMARY KEY,
                    agent TEXT NOT NULL,
                    kind TEXT NOT NULL,
                    prompt TEXT NOT NULL,
                    cmd TEXT NOT NULL,
                    status TEXT NOT NULL,
                    pid INTEGER,
                    pgid INTEGER,
                    created_at REAL NOT NULL,
                    started_at REAL,
                    finished_at REAL,
                    exit_code INTEGER,
                    log_path TEXT NOT NULL,
                    output_artifact TEXT
                );
                CREATE TABLE IF NOT EXISTS events (
                    id INTEGER PRIMARY KEY AUTOINCREMENT,
                    ts REAL NOT NULL,
                    category TEXT NOT NULL,
                    level TEXT NOT NULL,
                    message TEXT NOT NULL
                );
                """
            )
            conn.execute(
                "UPDATE tasks SET status='QUEUED', pid=NULL, pgid=NULL WHERE status='RUNNING'"
            )
            conn.commit()
        finally:
            conn.close()


def _detect_antigem_and_agents() -> dict[str, object]:
    """Return AntiGem web-server uptime (ms) + active agent names + top CPU process."""
    ag_started_ms = 0
    active_agents: list[str] = []
    cpu_top = ""
    try:
        res = subprocess.run(
            ["ps", "-eo", "etimes,%cpu,comm,args", "--sort=-%cpu"],
            text=True,
            capture_output=True,
            timeout=3,
        )
        if res.returncode == 0:
            now = time.time()
            seen: set[str] = set()
            for idx, line in enumerate(res.stdout.splitlines()[1:]):
                parts = line.strip().split(None, 3)
                if len(parts) < 4:
                    continue
                etimes_s, cpu_s, comm, args = parts
                if idx == 0 and float(cpu_s) >= 2.0:
                    cpu_top = f"{comm} {cpu_s}%"
                if "web-server.js" in args and ag_started_ms == 0:
                    ag_started_ms = int((now - float(etimes_s)) * 1000)
                if (
                    "--version" in args
                    or "auto_stop_guard" in args
                    or "workstation_server" in args
                    or "antigem-bridge" in args
                    or "web-server.js" in args
                ):
                    continue
                for label, pat in (
                    ("Gemini/AGY", "/agy "),
                    ("OpenCode", "opencode run"),
                    ("Codex", "codex exec"),
                    ("Claude", "claude -p"),
                ):
                    if pat in args and label not in seen:
                        if label == "Gemini/AGY" and "--hub" in args and cpu_f < 5.0:
                            continue
                        seen.add(label)
                        active_agents.append(label)
    except Exception:
        pass
    return {
        "antigem_started_epoch_ms": ag_started_ms,
        "active_agents": active_agents,
        "cpu_top": cpu_top,
    }


def log_event(category: str, message: str, level: str = "info") -> None:
    safe_msg = scrub_secrets(message)[:800]
    with _DB_LOCK:
        conn = sqlite3.connect(str(DB_PATH))
        try:
            conn.execute(
                "INSERT INTO events (ts, category, level, message) VALUES (?, ?, ?, ?)",
                (time.time(), category, level, safe_msg),
            )
            conn.commit()
        finally:
            conn.close()


def _resolve_command(agent: str, kind: str, prompt: str) -> list[str]:
    if kind == "shell":
        return ["bash", "-lc", prompt]
    if kind == "build":
        mapping = {
            "apk-debug": "bash scripts/build-apk.sh --mode debug",
            "apk-release": "bash scripts/build-apk.sh --mode release",
            "flutter-apk": "bash scripts/build-flutter.sh",
            "aab": "bash scripts/build-aab.sh",
            "test-android": "bash scripts/test-android.sh",
        }
        script_cmd = mapping.get(prompt.strip(), "bash scripts/build-apk.sh --mode debug")
        return ["bash", "-lc", script_cmd]

    # AI agent execution routed to installed Cloud CLI
    q_prompt = prompt.replace("'", "'\"'\"'")
    if agent == "codex":
        return ["bash", "-lc", f"codex exec '{q_prompt}'"]
    if agent == "claude":
        return ["bash", "-lc", f"claude -p '{q_prompt}'"]
    if agent == "opencode":
        return [
            "bash",
            "-lc",
            f"python3 tool/resilient_tool_runner.py --cmd opencode run -m opencode/hy4-flash-free '{q_prompt}'",
        ]
    if agent in ("agy", "antigravity"):
        return ["bash", "-lc", f"agy '{q_prompt}'"]
    return ["bash", "-lc", prompt]


def _task_supervisor(task_id: str, cmd_args: list[str], log_path: Path) -> None:
    started = time.time()
    env = os.environ.copy()
    env["PYTHONUNBUFFERED"] = "1"
    extra_paths = [
        "/opt/workstation-venv/bin",
        "/opt/flutter/bin",
        "/opt/android-sdk/cmdline-tools/latest/bin",
        "/opt/android-sdk/platform-tools",
        "/opt/gradle/bin",
        "/opt/kotlin/bin",
        str(Path.home() / ".npm-global" / "bin"),
        str(Path.home() / ".opencode" / "bin"),
        str(Path.home() / ".local" / "bin"),
    ]
    env["PATH"] = ":".join(extra_paths) + ":" + env.get("PATH", "")

    with open(log_path, "ab", buffering=0) as log_fh:
        header = f"[{time.strftime('%Y-%m-%d %H:%M:%S %Z')}] Starting task {task_id}\n".encode()
        log_fh.write(header)
        proc = subprocess.Popen(
            cmd_args,
            cwd=str(ROOT),
            env=env,
            stdout=log_fh,
            stderr=subprocess.STDOUT,
            start_new_session=True,
        )
        pgid = proc.pid
        with _DB_LOCK:
            conn = sqlite3.connect(str(DB_PATH))
            try:
                conn.execute(
                    "UPDATE tasks SET status=?, started_at=?, pid=?, pgid=? WHERE id=?",
                    ("RUNNING", started, proc.pid, pgid, task_id),
                )
                conn.commit()
            finally:
                conn.close()

        rc = proc.wait()
        finished = time.time()
        with _DB_LOCK:
            conn = sqlite3.connect(str(DB_PATH))
            try:
                cur_row = conn.execute("SELECT status FROM tasks WHERE id=?", (task_id,)).fetchone()
                final_status = "CANCELLED" if (cur_row and cur_row[0] == "CANCELLED") else ("COMPLETED" if rc == 0 else "FAILED")
                conn.execute(
                    "UPDATE tasks SET status=?, finished_at=?, exit_code=? WHERE id=?",
                    (final_status, finished, rc, task_id),
                )
                conn.commit()
            finally:
                conn.close()
        footer = f"\n[{time.strftime('%Y-%m-%d %H:%M:%S %Z')}] Finished task {task_id} exit={rc}\n".encode()
        log_fh.write(footer)
    log_event("task", f"Task {task_id} finished (exit={rc})", "info" if rc == 0 else "error")

    # Sync telemetry + Failsafe #1 immediate auto-stop on task completion
    want_stop = False
    if task_id in _AUTO_STOP_TASKS:
        _AUTO_STOP_TASKS.discard(task_id)
        with _DB_LOCK:
            conn = sqlite3.connect(str(DB_PATH))
            try:
                rem = conn.execute("SELECT COUNT(*) FROM tasks WHERE status IN ('QUEUED', 'RUNNING')").fetchone()
                want_stop = (int(rem[0]) if rem else 0) == 0
            finally:
                conn.close()
    if want_stop:
        AUTO_STOP_ARMED_FILE.write_text(f"{time.time()}\n", encoding="utf-8")
        try:
            import auto_stop_guard  # noqa: E402
            auto_stop_guard.checkpoint_work(f"Task {task_id} finished (exit={rc}, auto_stop)")
            quota_ledger.record_stop("task_complete_autostop", "" if rc == 0 else f"{task_id} exit={rc}")
            telemetry_sync.publish_once("ShuttingDown")
            cs_name = auto_stop_guard.resolve_codespace_name()
            if cs_name and shutil.which("gh"):
                log_event("codespace", f"Failsafe-1 stopping & verifying {cs_name} after {task_id}", "warn")
                stop_res = auto_stop_guard.stop_and_verify_codespace(cs_name, poll_attempts=3, poll_interval_s=2.0)
                if not stop_res.get("ok"):
                    log_event("codespace", f"Failsafe-1 stop not yet confirmed ({stop_res.get('verified_state')}); Guard-2 armed", "error")
        except Exception as exc:
            log_event("codespace", f"Failsafe-1 error (Guard-2 armed): {exc}", "error")
    else:
        try:
            telemetry_sync.publish_once("Available")
        except Exception:
            pass


def submit_task(agent: str, kind: str, prompt: str, auto_stop: bool = False) -> dict:
    task_id = f"tsk-{int(time.time())}-{secrets.token_hex(3)}"
    cmd_args = _resolve_command(agent, kind, prompt)
    cmd_display = scrub_secrets(" ".join(cmd_args))
    log_path = LOGS_DIR / f"{task_id}.log"
    now = time.time()
    if auto_stop:
        _AUTO_STOP_TASKS.add(task_id)
        AUTO_STOP_ARMED_FILE.write_text(f"{now}\n", encoding="utf-8")
    with _DB_LOCK:
        conn = sqlite3.connect(str(DB_PATH))
        try:
            conn.execute(
                """INSERT INTO tasks
                   (id, agent, kind, prompt, cmd, status, created_at, log_path)
                   VALUES (?, ?, ?, ?, ?, ?, ?, ?)""",
                (task_id, agent, kind, scrub_secrets(prompt), cmd_display, "QUEUED", now, str(log_path)),
            )
            conn.commit()
        finally:
            conn.close()
    log_event("task", f"Submitted {task_id} ({agent}/{kind}, auto_stop={auto_stop})")
    t = threading.Thread(target=_task_supervisor, args=(task_id, cmd_args, log_path), daemon=False)
    t.start()
    return {"id": task_id, "agent": agent, "kind": kind, "status": "QUEUED", "auto_stop": auto_stop, "created_at": now}


def _detect_antigem_and_agents() -> dict[str, object]:
    """Return AntiGem uptime, active agents, top CPU process, per-process bars, & service logs."""
    ag_started_ms = 0
    active_agents: list[str] = []
    cpu_top = ""
    process_bars: list[dict[str, object]] = []
    try:
        res = subprocess.run(
            ["ps", "-eo", "pid,etimes,%cpu,rss,comm,args", "--sort=-%cpu"],
            text=True,
            capture_output=True,
            timeout=3,
        )
        if res.returncode == 0:
            now = time.time()
            seen: set[str] = set()
            for line in res.stdout.splitlines()[1:]:
                parts = line.strip().split(None, 5)
                if len(parts) < 6:
                    continue
                pid_s, etimes_s, cpu_s, rss_kb, comm, args = parts
                cpu_f = float(cpu_s)
                mem_mb = round(int(rss_kb) / 1024.0, 1)
                if comm != "ps" and len(process_bars) < 5 and (cpu_f >= 0.3 or mem_mb >= 40.0):
                    process_bars.append({
                        "pid": int(pid_s),
                        "name": comm,
                        "cpu_pct": round(cpu_f, 1),
                        "mem_mb": mem_mb,
                    })
                if not cpu_top and comm != "ps" and cpu_f >= 1.0:
                    cpu_top = f"{comm} {cpu_f:.1f}%"
                if "web-server.js" in args and ag_started_ms == 0:
                    ag_started_ms = int((now - float(etimes_s)) * 1000)
                if (
                    "--version" in args
                    or "auto_stop_guard" in args
                    or "workstation_server" in args
                    or "antigem-bridge" in args
                    or "web-server.js" in args
                ):
                    continue
                for label, pat in (
                    ("Gemini/AGY", "/agy "),
                    ("OpenCode", "opencode run"),
                    ("Codex", "codex exec"),
                    ("Claude", "claude -p"),
                ):
                    if pat in args and label not in seen:
                        if label == "Gemini/AGY" and "--hub" in args and cpu_f < 5.0:
                            continue
                        seen.add(label)
                        active_agents.append(label)
    except Exception:
        pass
    return {
        "antigem_started_epoch_ms": ag_started_ms,
        "active_agents": active_agents,
        "cpu_top": cpu_top,
        "process_bars": process_bars,
    }


PHONE_HISTORY_SNAPSHOT = STATE_DIR / "phone_history_snapshot.json"


def _fmt_epoch_sec(val: object) -> float:
    try:
        v = float(val or 0)
        return v / 1000.0 if v > 1e12 else v
    except Exception:
        return 0.0


def _collect_ai_history(limit_per_source: int = 20) -> dict[str, list[dict]]:
    """Read unified work history from Codex, OpenCode, AntiGem DBs + phone live snapshot."""
    items: dict[str, dict[tuple[str, str], dict]] = {"codex": {}, "opencode": {}, "antigem": {}}

    # 0. Load pushed phone live snapshot first so Cloud entries override or merge cleanly
    if PHONE_HISTORY_SNAPSHOT.is_file():
        try:
            snap = json.loads(PHONE_HISTORY_SNAPSHOT.read_text(encoding="utf-8", errors="ignore"))
            for src in ("codex", "opencode", "antigem"):
                for row in snap.get(src, []) or []:
                    sid = str(row.get("id") or "")
                    if sid:
                        row = dict(row)
                        row.setdefault("origin", "phone")
                        items[src][(src, sid)] = row
        except Exception:
            pass

    # 1. Codex CLI state_5.sqlite
    codex_db = Path.home() / ".codex" / "state_5.sqlite"
    if codex_db.is_file():
        try:
            c = sqlite3.connect(f"file:{codex_db}?mode=ro", uri=True)
            rows = c.execute(
                "SELECT id, title, first_user_message, cwd, model, updated_at, rollout_path "
                "FROM threads ORDER BY updated_at DESC LIMIT ?",
                (limit_per_source,),
            ).fetchall()
            c.close()
            for sid, title, first_msg, cwd, model, upd, rpath in rows:
                label = str(title or first_msg or sid).strip().replace("\n", " ")[:120]
                key = ("codex", str(sid))
                prev = items["codex"].get(key)
                ts = _fmt_epoch_sec(upd)
                if prev is None or ts >= float(prev.get("updated_ts") or 0):
                    items["codex"][key] = {
                        "provider": "codex",
                        "id": str(sid),
                        "title": label,
                        "subtitle": f"{model or 'codex'} · {cwd or ''}",
                        "updated_ts": ts,
                        "rollout_path": str(rpath or ""),
                        "origin": prev.get("origin", "cloud") if prev else "cloud",
                    }
        except Exception:
            pass

    # 2. OpenCode opencode.db
    oc_db = Path.home() / ".local" / "share" / "opencode" / "opencode.db"
    if oc_db.is_file():
        try:
            c = sqlite3.connect(f"file:{oc_db}?mode=ro", uri=True)
            rows = c.execute(
                "SELECT id, title, directory, model, time_updated "
                "FROM session_v2 ORDER BY time_updated DESC LIMIT ?",
                (limit_per_source,),
            ).fetchall()
            c.close()
            for sid, title, directory, model, upd in rows:
                label = str(title or sid).strip().replace("\n", " ")[:120]
                key = ("opencode", str(sid))
                prev = items["opencode"].get(key)
                ts = _fmt_epoch_sec(upd)
                if prev is None or ts >= float(prev.get("updated_ts") or 0):
                    items["opencode"][key] = {
                        "provider": "opencode",
                        "id": str(sid),
                        "title": label,
                        "subtitle": f"{model or 'opencode'} · {directory or ''}",
                        "updated_ts": ts,
                        "origin": prev.get("origin", "cloud") if prev else "cloud",
                    }
        except Exception:
            pass

    # 3. AntiGem / Antigravity conversation_summaries.db
    for ag_dir in (
        Path.home() / ".gemini" / "antigravity-ide",
        Path.home() / ".gemini" / "antigravity-cli",
    ):
        ag_db = ag_dir / "conversation_summaries.db"
        if not ag_db.is_file():
            continue
        try:
            c = sqlite3.connect(f"file:{ag_db}?mode=ro", uri=True)
            rows = c.execute(
                "SELECT conversation_id, title, preview, step_count, last_modified_time "
                "FROM conversation_summaries ORDER BY last_modified_time DESC LIMIT ?",
                (limit_per_source,),
            ).fetchall()
            c.close()
            for sid, title, preview, steps, lmt in rows:
                label = str(title or preview or sid).strip().replace("\n", " ")[:120]
                key = ("antigem", str(sid))
                prev = items["antigem"].get(key)
                ts = 0.0
                if isinstance(lmt, str) and lmt:
                    try:
                        import datetime
                        iso = re.sub(r"\.\d+", "", lmt).replace("Z", "+00:00").replace(" ", "T")
                        ts = datetime.datetime.fromisoformat(iso).timestamp()
                    except Exception:
                        ts = 0.0
                if prev is None or ts >= float(prev.get("updated_ts") or 0):
                    items["antigem"][key] = {
                        "provider": "antigem",
                        "id": str(sid),
                        "title": label,
                        "subtitle": f"{steps or 0} steps · {str(lmt or '')[:19]}",
                        "updated_ts": ts,
                        "origin": prev.get("origin", ag_dir.name) if prev else ag_dir.name,
                    }
        except Exception:
            pass

    result: dict[str, list[dict]] = {}
    for src, bucket in items.items():
        lst = sorted(bucket.values(), key=lambda x: float(x.get("updated_ts") or 0), reverse=True)
        result[src] = lst[:limit_per_source]
    return result


def _get_history_detail(provider: str, sid: str) -> dict:
    """Return recent messages/turns for a clicked AntiGem/Codex/OpenCode session."""
    lines: list[str] = []
    if PHONE_HISTORY_SNAPSHOT.is_file():
        try:
            snap = json.loads(PHONE_HISTORY_SNAPSHOT.read_text(encoding="utf-8", errors="ignore"))
            for row in snap.get(provider, []) or []:
                if str(row.get("id")) == sid and row.get("detail"):
                    lines.extend(str(row["detail"]).splitlines())
                    break
        except Exception:
            pass

    if provider == "codex" and not lines:
        codex_db = Path.home() / ".codex" / "state_5.sqlite"
        if codex_db.is_file():
            try:
                c = sqlite3.connect(f"file:{codex_db}?mode=ro", uri=True)
                row = c.execute(
                    "SELECT title, first_user_message, rollout_path, cwd, model FROM threads WHERE id=?",
                    (sid,),
                ).fetchone()
                c.close()
                if row:
                    title, first_msg, rpath, cwd, model = row
                    lines.append(f"Codex Thread: {title or sid} ({model or 'codex'})")
                    lines.append(f"CWD: {cwd or ''}")
                    if first_msg:
                        lines.append(f"\n[First Prompt]\n{str(first_msg)[:1200]}")
                    rp = Path(str(rpath or ""))
                    if rp.is_file():
                        tail = rp.read_text(errors="ignore").splitlines()[-40:]
                        for ln in tail:
                            try:
                                ev = json.loads(ln)
                                payload = ev.get("payload") or {}
                                ptype = payload.get("type") or ev.get("type")
                                if ptype in ("message", "agent_message", "user_message"):
                                    txt = payload.get("message") or ""
                                    if isinstance(payload.get("content"), list):
                                        txt = " ".join(
                                            str(b.get("text") or "")
                                            for b in payload["content"]
                                            if isinstance(b, dict)
                                        )
                                    if txt:
                                        role = payload.get("role") or ptype
                                        lines.append(f"\n[{role}] {str(txt)[:800]}")
                            except Exception:
                                pass
            except Exception as exc:
                lines.append(f"Error reading codex detail: {exc}")

    elif provider == "opencode" and not lines:
        oc_db = Path.home() / ".local" / "share" / "opencode" / "opencode.db"
        if oc_db.is_file():
            try:
                c = sqlite3.connect(f"file:{oc_db}?mode=ro", uri=True)
                rows = c.execute(
                    "SELECT m.id, m.data FROM session_message m WHERE m.session_id=? ORDER BY m.rowid DESC LIMIT 12",
                    (sid,),
                ).fetchall()
                for mid, mdata in reversed(rows):
                    try:
                        obj = json.loads(mdata) if isinstance(mdata, (str, bytes)) else {}
                        role = obj.get("role", "msg")
                        txt = obj.get("text", "")
                        if not txt:
                            parts = c.execute(
                                "SELECT data FROM session_part WHERE message_id=? ORDER BY rowid ASC LIMIT 6",
                                (mid,),
                            ).fetchall()
                            chunks = []
                            for (pdata,) in parts:
                                try:
                                    po = json.loads(pdata) if isinstance(pdata, (str, bytes)) else {}
                                    if po.get("text"):
                                        chunks.append(str(po["text"]))
                                except Exception:
                                    pass
                            txt = "\n".join(chunks)
                        if txt:
                            lines.append(f"[{role}] {str(txt)[:900]}")
                    except Exception:
                        pass
                c.close()
            except Exception as exc:
                lines.append(f"Error reading opencode detail: {exc}")

    elif provider == "antigem" and not lines:
        for ag_dir in (
            Path.home() / ".gemini" / "antigravity-ide",
            Path.home() / ".gemini" / "antigravity-cli",
        ):
            ag_db = ag_dir / "conversation_summaries.db"
            if ag_db.is_file():
                try:
                    c = sqlite3.connect(f"file:{ag_db}?mode=ro", uri=True)
                    row = c.execute(
                        "SELECT title, preview, step_count, workspace_uris, last_modified_time "
                        "FROM conversation_summaries WHERE conversation_id=?",
                        (sid,),
                    ).fetchone()
                    c.close()
                    if row:
                        lines.append(f"Chat: {row[0] or sid} ({row[2]} steps)")
                        lines.append(f"Workspace: {row[3] or ''}")
                        lines.append(f"Updated: {row[4] or ''}")
                        if row[1]:
                            lines.append(f"\nPreview:\n{row[1]}")
                        break
                except Exception:
                    pass
        brain_task = Path.home() / ".gemini" / "antigravity-ide" / "brain" / sid / "task.md"
        if brain_task.is_file():
            lines.append("\n[Brain Task]\n" + brain_task.read_text(errors="ignore")[:2500])

    text = scrub_secrets("\n".join(lines).strip()) or "(No preview text found for this session yet)"
    return {"provider": provider, "id": sid, "detail": text[-24000:]}


def _collect_service_logs() -> list[str]:
    out: list[str] = []
    candidates = [
        ("antigem", Path.home() / ".antigem-web" / "state" / "server.log"),
        ("monitor", LOGS_DIR / "workstation_server.log"),
        ("guard", LOGS_DIR / "auto_stop_guard.log"),
    ]
    for tag, p in candidates:
        if p.is_file():
            try:
                lines = p.read_text(errors="ignore").splitlines()[-4:]
                for ln in lines:
                    s = scrub_secrets(ln.strip())
                    if s:
                        out.append(f"[{tag}] {s[:140]}")
            except Exception:
                pass
    return out[-12:]


_PREV_CPU_STAT: tuple[int, int] | None = None


def _sample_real_cpu_pct() -> int:
    """Measure true CPU utilization % from /proc/stat instead of inflated loadavg."""
    global _PREV_CPU_STAT
    try:
        parts = Path("/proc/stat").read_text().splitlines()[0].split()[1:9]
        vals = [int(x) for x in parts]
        idle = vals[3] + (vals[4] if len(vals) > 4 else 0)
        total = sum(vals)
        if _PREV_CPU_STAT is None:
            _PREV_CPU_STAT = (idle, total)
            time.sleep(0.12)
            parts2 = Path("/proc/stat").read_text().splitlines()[0].split()[1:9]
            vals2 = [int(x) for x in parts2]
            idle = vals2[3] + (vals2[4] if len(vals2) > 4 else 0)
            total = sum(vals2)
        prev_idle, prev_total = _PREV_CPU_STAT
        _PREV_CPU_STAT = (idle, total)
        dt = max(1, total - prev_total)
        di = max(0, idle - prev_idle)
        return max(0, min(100, round(100.0 * (dt - di) / dt)))
    except Exception:
        return 0


def _read_cpu_ram() -> dict:
    cores = os.cpu_count() or 1
    load1, load5, _ = (0.0, 0.0, 0.0)
    try:
        load1, load5, _ = os.getloadavg()
    except OSError:
        pass
    mem_total_kb = 0
    mem_avail_kb = 0
    meminfo = Path("/proc/meminfo")
    if meminfo.exists():
        for line in meminfo.read_text().splitlines():
            if line.startswith("MemTotal:"):
                mem_total_kb = int(line.split()[1])
            elif line.startswith("MemAvailable:"):
                mem_avail_kb = int(line.split()[1])
    mem_used_gb = round(max(0, mem_total_kb - mem_avail_kb) / (1024 * 1024), 2)
    mem_total_gb = round(mem_total_kb / (1024 * 1024), 2)
    du = shutil.disk_usage(str(ROOT))
    return {
        "codespace_name": os.environ.get("CODESPACE_NAME", os.uname().nodename),
        "cores": cores,
        "cpu_load_1m": round(load1, 2),
        "cpu_load_5m": round(load5, 2),
        "cpu_pct_est": _sample_real_cpu_pct(),
        "ram_used_gb": mem_used_gb,
        "ram_total_gb": mem_total_gb,
        "disk_free_gb": round(du.free / (1024**3), 2),
        "disk_used_gb": round(du.used / (1024**3), 2),
        "disk_total_gb": round(du.total / (1024**3), 2),
    }


def _git_info() -> dict:
    def _run(args: list[str]) -> str:
        res = subprocess.run(["git", *args], cwd=ROOT, text=True, capture_output=True)
        return res.stdout.strip() if res.returncode == 0 else ""

    branch = _run(["rev-parse", "--abbrev-ref", "HEAD"])
    head = _run(["rev-parse", "--short", "HEAD"])
    status_lines = [l for l in _run(["status", "--porcelain"]).splitlines() if l.strip()]
    recent = _run(["log", "-n", "5", "--oneline"]).splitlines()
    return {"branch": branch, "head": head, "dirty_count": len(status_lines), "dirty_files": status_lines[:15], "recent_commits": recent}


_TOOLS_CACHE: dict[str, object] = {"ts": 0.0, "data": {}}
TOOL_BINARIES = [
    "git", "gh", "docker", "sshd", "tailscale",
    "java", "kotlinc", "gradle", "flutter", "dart", "sdkmanager", "adb",
    "node", "npm", "pnpm", "eslint", "prettier", "vite", "playwright",
    "chromium", "firebase", "chrome-devtools-mcp", "Xvfb", "x11vnc",
    "python3", "sqlite3", "psql", "redis-cli",
    "ffmpeg", "convert", "gs", "rsvg-convert", "optipng", "pngquant", "cwebp", "fzf",
    "antigem", "agy", "codex", "opencode", "claude", "gemini", "rea", "apktool", "binwalk",
]


def _skills_inventory() -> dict:
    found: set[str] = set()
    scan_dirs = [
        ROOT / ".agents" / "skills",
        Path.home() / ".gemini" / "antigravity" / "skills",
        Path.home() / ".gemini" / "antigravity-cli" / "skills",
        Path.home() / ".codex" / "skills",
    ]
    plugins_dir = Path.home() / ".gemini" / "config" / "plugins"
    if plugins_dir.exists():
        for p in plugins_dir.glob("*/skills/*"):
            if p.is_dir():
                found.add(p.name)
        for p in plugins_dir.glob("*/skills/SKILL.md"):
            found.add(p.parent.parent.name)
    for d in scan_dirs:
        if d.exists():
            for p in d.iterdir():
                if p.is_dir():
                    found.add(p.name)
    names = sorted(found)
    return {"count": len(names), "skills": names[:60]}


def _tools_inventory() -> dict:
    now = time.time()
    cached = _TOOLS_CACHE.get("data")
    if now - float(_TOOLS_CACHE.get("ts", 0.0)) < 60 and isinstance(cached, dict) and cached:
        return cached
    extra_bins = [
        "/opt/workstation-venv/bin",
        "/opt/flutter/bin",
        "/opt/android-sdk/cmdline-tools/latest/bin",
        "/opt/android-sdk/platform-tools",
        "/opt/gradle/bin",
        "/opt/kotlin/bin",
        str(Path.home() / ".npm-global" / "bin"),
        str(Path.home() / ".opencode" / "bin"),
        str(Path.home() / ".local" / "bin"),
        "/usr/sbin",
    ]
    search_path = ":".join(extra_bins) + ":" + os.environ.get("PATH", "")
    ready: list[str] = []
    missing: list[str] = []
    for name in TOOL_BINARIES:
        if shutil.which(name, path=search_path):
            ready.append(name)
        else:
            missing.append(name)
    data = {
        "installed_count": len(ready),
        "total_count": len(TOOL_BINARIES),
        "ready": ready,
        "missing": missing,
    }
    _TOOLS_CACHE["ts"] = now
    _TOOLS_CACHE["data"] = data
    return data


def _is_tcp_port_open(port: int) -> bool:
    import socket
    try:
        with socket.create_connection(("127.0.0.1", port), timeout=0.3):
            return True
    except OSError:
        return False


def _provider_mcp_health() -> dict:
    providers = {
        "antigem_web": bool(shutil.which("antigem")),
        "antigravity_agy": bool(shutil.which("agy")),
        "codex_cli": bool(shutil.which("codex")),
        "opencode_cli": bool(shutil.which("opencode")),
        "claude_cli": bool(shutil.which("claude")),
        "gemini_cli": bool(shutil.which("gemini")),
        "openrouter_key_set": bool(os.environ.get("OPENROUTER_API_KEY")),
        "openai_key_set": bool(os.environ.get("OPENAI_API_KEY")),
        "anthropic_key_set": bool(os.environ.get("ANTHROPIC_API_KEY")),
        "tailscale_bin": bool(shutil.which("tailscale")),
    }
    ts_ip = ""
    if providers["tailscale_bin"]:
        res = subprocess.run(["tailscale", "ip", "-4"], text=True, capture_output=True)
        if res.returncode == 0:
            ts_ip = res.stdout.strip().splitlines()[0] if res.stdout.strip() else ""
    antigem_url = ""
    if providers["antigem_web"]:
        res = subprocess.run(["antigem", "--key"], text=True, capture_output=True)
        if res.returncode == 0 and "1270" in res.stdout:
            antigem_url = res.stdout.strip().splitlines()[-1]
    antigem_up = _is_tcp_port_open(1270)
    chromium_up = _is_tcp_port_open(9222)
    desktop_up = _is_tcp_port_open(6080)
    bridge_up = _is_tcp_port_open(1274)

    mcp_cfg_path = ROOT / "mcp" / "mcp-servers.json"
    mcp_servers: list[dict] = []
    if mcp_cfg_path.exists():
        cfg = json.loads(mcp_cfg_path.read_text()).get("mcpServers", {})
        for name, spec in cfg.items():
            cmd = spec.get("command", "")
            ok = bool(shutil.which(cmd))
            if name == "badgym-workstation":
                ok = (ROOT / "mcp" / "badgym_project_mcp.py").exists()
            mcp_servers.append({"name": name, "command": cmd, "ready": ok})

    return {
        "providers": providers,
        "tailscale_ip": ts_ip,
        "antigem_web_running": antigem_up,
        "antigem_web_port": 1270,
        "antigem_bridge_running": bridge_up,
        "chromium_cdp_running": chromium_up,
        "antigem_local_url_hint": bool(antigem_url),
        "antigem_launch_url": antigem_url,
        "desktop_running": desktop_up,
        "mcp_servers": mcp_servers,
        "tools_inventory": _tools_inventory(),
        "skills_inventory": _skills_inventory(),
    }


def _recent_ci_runs() -> list[dict]:
    now = time.time()
    if now - float(_CI_CACHE["ts"]) < 45 and _CI_CACHE["runs"]:
        return list(_CI_CACHE["runs"])  # type: ignore[arg-type]
    if not shutil.which("gh"):
        return []
    res = subprocess.run(
        ["gh", "run", "list", "--limit", "6", "--json", "databaseId,displayTitle,headBranch,status,conclusion,createdAt"],
        cwd=ROOT,
        text=True,
        capture_output=True,
    )
    if res.returncode == 0 and res.stdout.strip():
        try:
            runs = json.loads(res.stdout)
            _CI_CACHE["ts"] = now
            _CI_CACHE["runs"] = runs
            return runs
        except Exception:
            pass
    return []


def _list_tasks(limit: int = 30) -> list[dict]:
    with _DB_LOCK:
        conn = sqlite3.connect(str(DB_PATH))
        conn.row_factory = sqlite3.Row
        try:
            rows = conn.execute(
                "SELECT * FROM tasks ORDER BY created_at DESC LIMIT ?",
                (limit,),
            ).fetchall()
            return [dict(r) for r in rows]
        finally:
            conn.close()


def _list_events(limit: int = 40) -> list[dict]:
    with _DB_LOCK:
        conn = sqlite3.connect(str(DB_PATH))
        conn.row_factory = sqlite3.Row
        try:
            rows = conn.execute(
                "SELECT * FROM events ORDER BY id DESC LIMIT ?",
                (limit,),
            ).fetchall()
            return [dict(r) for r in rows]
        finally:
            conn.close()


def _list_builds(limit: int = 15) -> list[dict]:
    if not BUILDS_DIR.exists():
        return []
    items = []
    for p in sorted(BUILDS_DIR.glob("*.json"), key=lambda x: x.stat().st_mtime, reverse=True)[:limit]:
        try:
            items.append(json.loads(p.read_text()))
        except Exception:
            pass
    return items


class WorkstationHandler(BaseHTTPRequestHandler):
    server_version = "BadGymWorkstation/1.0"

    def log_message(self, fmt: str, *args) -> None:  # quiet stdout
        return

    def _send_json(self, code: int, payload: dict, extra_headers: dict[str, str] | None = None) -> None:
        raw = json.dumps(payload).encode("utf-8")
        self.send_response(code)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(raw)))
        self.send_header("Cache-Control", "no-store")
        if extra_headers:
            for k, v in extra_headers.items():
                self.send_header(k, v)
        self.end_headers()
        self.wfile.write(raw)

    def _check_auth(self) -> tuple[bool, str | None]:
        expected = self.server.auth_token  # type: ignore[attr-defined]
        auth = self.headers.get("Authorization", "")
        if auth.startswith("Bearer ") and secrets.compare_digest(auth[7:].strip(), expected):
            return True, None
        parsed = urllib.parse.urlparse(self.path)
        qs = urllib.parse.parse_qs(parsed.query)
        q_tok = (qs.get("token") or [""])[0].strip()
        if q_tok and secrets.compare_digest(q_tok, expected):
            return True, q_tok
        cookie_hdr = self.headers.get("Cookie", "")
        if cookie_hdr:
            c = cookies.SimpleCookie()
            c.load(cookie_hdr)
            if "workstation_token" in c and secrets.compare_digest(c["workstation_token"].value, expected):
                return True, None
        return False, None

    def _read_json_body(self) -> dict:
        length = int(self.headers.get("Content-Length", "0") or "0")
        if length <= 0 or length > 262144:
            return {}
        raw = self.rfile.read(length)
        try:
            return json.loads(raw.decode("utf-8"))
        except Exception:
            return {}

    def do_GET(self) -> None:
        parsed = urllib.parse.urlparse(self.path)
        path = parsed.path

        if path == "/healthz":
            sys_stats = _read_cpu_ram()
            ledger = quota_ledger.get_summary()
            cur_s = ledger.get("current_session") or {}
            rec_s = ledger.get("recent_sessions") or []
            ag_up = _is_tcp_port_open(1270)
            br_up = _is_tcp_port_open(1274)
            idle_age = 0
            if ACTIVITY_FILE.exists():
                try:
                    idle_age = max(0, int(time.time() - float(ACTIVITY_FILE.read_text().strip())))
                except Exception:
                    pass
            ag_info = _detect_antigem_and_agents()
            self._send_json(
                200,
                {
                    "ok": True,
                    "codespace_name": os.environ.get("CODESPACE_NAME", os.uname().nodename),
                    "antigem_web": ag_up,
                    "antigem_bridge": br_up,
                    "desktop": _is_tcp_port_open(6080),
                    "chromium": _is_tcp_port_open(9222),
                    "server_crash": not (ag_up and br_up),
                    "cs_started_epoch_ms": int(float(cur_s["started_at"]) * 1000) if cur_s.get("started_at") else 0,
                    "last_stopped_epoch_ms": int(float(rec_s[0]["ended_at"]) * 1000) if rec_s and rec_s[0].get("ended_at") else 0,
                    "antigem_started_epoch_ms": ag_info["antigem_started_epoch_ms"],
                    "active_agents": ag_info["active_agents"],
                    "cpu_top": ag_info["cpu_top"],
                    "process_bars": ag_info["process_bars"],
                    "service_logs": _collect_service_logs(),
                    "remaining_days_at_2h": ledger.get("remaining_days_at_2h", 30.0),
                    "today_minutes": ledger.get("today_minutes", 0.0),
                    "last_24h_minutes": ledger.get("last_24h_minutes", 0.0),
                    "last_48h_minutes": ledger.get("last_48h_minutes", 0.0),
                    "two_day_minutes": ledger.get("two_day_minutes", 0.0),
                    "month_core_hours_est": ledger.get("month_core_hours_est", 0.0),
                    "quota_limit_core_hours": ledger.get("free_quota_core_hours_limit", 120.0),
                    "cpu_pct_est": sys_stats.get("cpu_pct_est", 0),
                    "ram_used_gb": sys_stats.get("ram_used_gb", 0.0),
                    "ram_total_gb": sys_stats.get("ram_total_gb", 7.8),
                    "disk_free_gb": sys_stats.get("disk_free_gb", 0.0),
                    "disk_used_gb": sys_stats.get("disk_used_gb", 0.0),
                    "disk_total_gb": sys_stats.get("disk_total_gb", 32.0),
                    "idle_seconds": idle_age,
                    "ts": int(time.time()),
                },
            )
            return

        if path in ("/", "/dashboard"):
            ok, set_tok = self._check_auth()
            html = HTML_PATH.read_bytes() if HTML_PATH.exists() else b"<h1>Dashboard UI missing</h1>"
            self.send_response(200)
            self.send_header("Content-Type", "text/html; charset=utf-8")
            self.send_header("Content-Length", str(len(html)))
            if ok and set_tok:
                self.send_header(
                    "Set-Cookie",
                    f"workstation_token={set_tok}; HttpOnly; Path=/; SameSite=Lax",
                )
            self.end_headers()
            self.wfile.write(html)
            return

        ok, _ = self._check_auth()
        if not ok:
            self._send_json(401, {"error": "Unauthorized. Supply Bearer token or ?token=..."})
            return
        # Note: Passive GET polling (/api/live, /api/sync/manifest, /api/overview) must NOT
        # reset idle timer; only real user/agent POST actions update last_activity.ts.

        if path == "/api/live":
            idle_age = 0
            if ACTIVITY_FILE.exists():
                try:
                    idle_age = max(0, int(time.time() - float(ACTIVITY_FILE.read_text().strip())))
                except Exception:
                    pass
            ledger = quota_ledger.get_summary()
            cur_s = ledger.get("current_session") or {}
            rec_s = ledger.get("recent_sessions") or []
            ag_up = _is_tcp_port_open(1270)
            br_up = _is_tcp_port_open(1274)
            ag_info = _detect_antigem_and_agents()
            self._send_json(
                200,
                {
                    "ts": int(time.time()),
                    "cs_started_epoch_ms": int(float(cur_s["started_at"]) * 1000) if cur_s.get("started_at") else 0,
                    "last_stopped_epoch_ms": int(float(rec_s[0]["ended_at"]) * 1000) if rec_s and rec_s[0].get("ended_at") else 0,
                    "antigem_started_epoch_ms": ag_info["antigem_started_epoch_ms"],
                    "active_agents": ag_info["active_agents"],
                    "cpu_top": ag_info["cpu_top"],
                    "process_bars": ag_info["process_bars"],
                    "service_logs": _collect_service_logs(),
                    "system": _read_cpu_ram(),
                    "idle_seconds": idle_age,
                    "auto_stop_threshold_seconds": int(os.environ.get("WORKSTATION_IDLE_SECONDS", "480")),
                    "health": {
                        "antigem_web_running": ag_up,
                        "antigem_bridge_running": br_up,
                        "chromium_cdp_running": _is_tcp_port_open(9222),
                        "desktop_running": _is_tcp_port_open(6080),
                    },
                    "tasks": _list_tasks(8),
                    "quota_ledger": ledger,
                    "error_log_tail": telemetry_sync.collect_error_log_tail(15),
                    "live_output_tail": telemetry_sync.collect_live_output_tail(16),
                },
            )
            return

        if path == "/api/overview":
            qs = urllib.parse.parse_qs(parsed.query)
            fast_mode = qs.get("fast", [""])[0] == "1"
            idle_age = 0
            if ACTIVITY_FILE.exists():
                try:
                    idle_age = max(0, int(time.time() - float(ACTIVITY_FILE.read_text().strip())))
                except Exception:
                    pass
            ag_info = _detect_antigem_and_agents()
            self._send_json(
                200,
                {
                    "system": _read_cpu_ram(),
                    "antigem_started_epoch_ms": ag_info["antigem_started_epoch_ms"],
                    "active_agents": ag_info["active_agents"],
                    "cpu_top": ag_info["cpu_top"],
                    "process_bars": ag_info["process_bars"],
                    "service_logs": _collect_service_logs(),
                    "git": {} if fast_mode else _git_info(),
                    "health": _provider_mcp_health(),
                    "tasks": _list_tasks(25),
                    "ai_history": {} if fast_mode else _collect_ai_history(20),
                    "builds": [] if fast_mode else _list_builds(12),
                    "events": [] if fast_mode else _list_events(30),
                    "ci_runs": [] if fast_mode else _recent_ci_runs(),
                    "idle_seconds": idle_age,
                    "auto_stop_threshold_seconds": int(os.environ.get("WORKSTATION_IDLE_SECONDS", "480")),
                    "quota_ledger": quota_ledger.get_summary(),
                    "error_log_tail": telemetry_sync.collect_error_log_tail(15),
                    "live_output_tail": telemetry_sync.collect_live_output_tail(14),
                },
            )
            return

        if path == "/api/auto-stop/status":
            import auto_stop_guard  # noqa: E402
            verify_file = STATE_DIR / "auto_stop_verify.json"
            verify_data = {}
            if verify_file.is_file():
                try:
                    verify_data = json.loads(verify_file.read_text(encoding="utf-8"))
                except Exception:
                    verify_data = {}
            guard_alive = subprocess.run(["pgrep", "-f", r"monitoring/auto_stop_guard\.py"], capture_output=True).returncode == 0
            eval_snap = auto_stop_guard.evaluate_once(dry_run=True)
            self._send_json(200, {"guard_daemon_alive": guard_alive, "evaluation": eval_snap, "last_verify": verify_data})
            return

        if path == "/api/tasks":
            self._send_json(200, {"tasks": _list_tasks(50)})
            return

        if path.startswith("/api/tasks/") and path.endswith("/logs"):
            task_id = path.split("/")[3]
            if not re.fullmatch(r"tsk-[0-9]+-[a-f0-9]+", task_id):
                self._send_json(400, {"error": "Invalid task ID"})
                return
            log_file = LOGS_DIR / f"{task_id}.log"
            text = scrub_secrets(log_file.read_text(errors="replace")) if log_file.exists() else ""
            self._send_json(200, {"id": task_id, "log": text[-32000:]})
            return

        if path == "/api/artifacts/download":
            qs = urllib.parse.parse_qs(parsed.query)
            fname = os.path.basename((qs.get("file") or [""])[0])
            if not fname:
                self._send_json(400, {"error": "Missing file parameter"})
                return
            candidates = [
                BUILDS_DIR / fname,
                ROOT / "build" / "app" / "outputs" / "flutter-apk" / fname,
                ROOT / "build" / "app" / "outputs" / "bundle" / "release" / fname,
            ]
            target = next((p for p in candidates if p.is_file()), None)
            if target is None:
                self._send_json(404, {"error": "Artifact not found"})
                return
            ctype, _ = mimetypes.guess_type(str(target))
            data = target.read_bytes()
            self.send_response(200)
            self.send_header("Content-Type", ctype or "application/octet-stream")
            self.send_header("Content-Disposition", f'attachment; filename="{fname}"')
            self.send_header("Content-Length", str(len(data)))
            self.end_headers()
            self.wfile.write(data)
            return

        if path == "/api/sync/manifest":
            ag_dir = Path.home() / ".gemini" / "antigravity-ide"
            files: dict[str, dict[str, float | int]] = {}
            csum = ag_dir / "conversation_summaries.db"
            if csum.is_file():
                st = csum.stat()
                files["conversation_summaries.db"] = {"size": st.st_size, "mtime": round(st.st_mtime, 3)}
            conv_dir = ag_dir / "conversations"
            if conv_dir.is_dir():
                for p in conv_dir.glob("*.db"):
                    if p.is_file():
                        st = p.stat()
                        files[f"conversations/{p.name}"] = {"size": st.st_size, "mtime": round(st.st_mtime, 3)}
            self._send_json(200, {"files": files, "ts": time.time()})
            return

        if path == "/api/sync/pull-db":
            import gzip
            import tempfile
            qs = urllib.parse.parse_qs(parsed.query)
            rel = (qs.get("rel") or [""])[0].strip()
            ag_dir = Path.home() / ".gemini" / "antigravity-ide"
            if rel == "conversation_summaries.db":
                target = ag_dir / "conversation_summaries.db"
            elif rel.startswith("conversations/") and re.fullmatch(r"conversations/[A-Za-z0-9._-]+\.db", rel):
                target = ag_dir / rel
            else:
                self._send_json(400, {"error": "Invalid rel path"})
                return
            if not target.is_file():
                self._send_json(404, {"error": "DB not found"})
                return
            with tempfile.NamedTemporaryFile(suffix=".db", delete=False) as tf:
                tmp_db = tf.name
            try:
                c1 = sqlite3.connect(f"file:{target}?mode=ro", uri=True)
                c2 = sqlite3.connect(tmp_db)
                c1.backup(c2)
                c1.close()
                c2.close()
                gz = gzip.compress(Path(tmp_db).read_bytes(), compresslevel=1)
            finally:
                try:
                    os.unlink(tmp_db)
                except OSError:
                    pass
            self.send_response(200)
            self.send_header("Content-Type", "application/gzip")
            self.send_header("Content-Length", str(len(gz)))
            self.end_headers()
            self.wfile.write(gz)
            return

        if path == "/api/history/detail":
            qs = urllib.parse.parse_qs(parsed.query)
            provider = (qs.get("provider") or [""])[0].strip()
            sid = (qs.get("id") or [""])[0].strip()
            if provider not in ("codex", "opencode", "antigem") or not re.fullmatch(r"[A-Za-z0-9_.:-]{4,120}", sid):
                self._send_json(400, {"error": "Invalid provider or id"})
                return
            self._send_json(200, _get_history_detail(provider, sid))
            return

        if path == "/api/webview/next-cmd":
            with _WV_LOCK:
                cmd = _WV_QUEUE.pop(0) if _WV_QUEUE else None
            self._send_json(200, {"cmd": cmd})
            return

        if path == "/api/events/stream":
            self.send_response(200)
            self.send_header("Content-Type", "text/event-stream")
            self.send_header("Cache-Control", "no-cache")
            self.end_headers()
            try:
                for _ in range(20):
                    payload = json.dumps({"tasks": _list_tasks(10), "events": _list_events(12), "system": _read_cpu_ram()})
                    self.wfile.write(f"data: {payload}\n\n".encode("utf-8"))
                    self.wfile.flush()
                    time.sleep(3)
            except (BrokenPipeError, ConnectionResetError):
                pass
            return

        self._send_json(404, {"error": "Not found"})

    def do_POST(self) -> None:
        ok, _ = self._check_auth()
        if not ok:
            self._send_json(401, {"error": "Unauthorized"})
            return
        parsed = urllib.parse.urlparse(self.path)
        path = parsed.path
        if path not in ("/api/sync/push-history", "/api/webview/result"):
            touch_activity()
        body = self._read_json_body()

        if path == "/api/auto-stop/status":
            import auto_stop_guard  # noqa: E402
            verify_file = STATE_DIR / "auto_stop_verify.json"
            verify_data = {}
            if verify_file.is_file():
                try:
                    verify_data = json.loads(verify_file.read_text(encoding="utf-8"))
                except Exception:
                    verify_data = {}
            guard_alive = subprocess.run(["pgrep", "-f", r"monitoring/auto_stop_guard\.py"], capture_output=True).returncode == 0
            eval_snap = auto_stop_guard.evaluate_once(dry_run=True)
            self._send_json(200, {"guard_daemon_alive": guard_alive, "evaluation": eval_snap, "last_verify": verify_data})
            return

        if path == "/api/tasks":
            agent = str(body.get("agent", "shell")).strip()
            kind = str(body.get("kind", "agent")).strip()
            prompt = str(body.get("prompt", "")).strip()
            auto_stop = bool(body.get("auto_stop", False))
            if not prompt:
                self._send_json(400, {"error": "Missing prompt/command"})
                return
            task = submit_task(agent, kind, prompt, auto_stop=auto_stop)
            self._send_json(201, task)
            return

        if path.startswith("/api/tasks/") and path.endswith("/cancel"):
            task_id = path.split("/")[3]
            with _DB_LOCK:
                conn = sqlite3.connect(str(DB_PATH))
                try:
                    row = conn.execute("SELECT pgid, pid FROM tasks WHERE id=?", (task_id,)).fetchone()
                    if not row:
                        self._send_json(404, {"error": "Task not found"})
                        return
                    conn.execute("UPDATE tasks SET status=?, finished_at=? WHERE id=?", ("CANCELLED", time.time(), task_id))
                    conn.commit()
                finally:
                    conn.close()
            pgid = row[0] or row[1]
            if pgid:
                try:
                    os.killpg(int(pgid), signal.SIGTERM)
                except ProcessLookupError:
                    pass
            log_event("task", f"Cancelled task {task_id}", "warn")
            self._send_json(200, {"cancelled": task_id})
            return

        if path == "/api/actions/build":
            target = str(body.get("target", "flutter-apk")).strip()
            task = submit_task("build", "build", target)
            self._send_json(202, task)
            return

        if path == "/api/actions/restart-antigem":
            log_event("service", "Restarting AntiGem Web UI on port 1270")
            subprocess.Popen(
                ["bash", "-lc", "sleep 1; antigem --stop >/dev/null 2>&1 || true; sleep 1; antigem --no-open --host 0.0.0.0 >/dev/null 2>&1"],
                cwd=str(ROOT),
                start_new_session=True,
                stdin=subprocess.DEVNULL,
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
            )
            self._send_json(202, {"restarting": True})
            return

        if path == "/api/actions/sync-now":
            telemetry_sync.publish_once("Available")
            ag_dir = Path.home() / ".gemini" / "antigravity-ide" / "conversations"
            conv_cnt = len(list(ag_dir.glob("*.db"))) if ag_dir.is_dir() else 0
            log_event("sync", f"Cloud Studio requested Sync Now ({conv_cnt} conversations synced)")
            self._send_json(200, {"ok": True, "conversations": conv_cnt, "ts": int(time.time())})
            return

        if path == "/api/actions/cool-cpu":
            subprocess.run(["bash", "-lc", "pkill -f '[c]hromium|x11vnc|websockify|pulseaudio' >/dev/null 2>&1 || true"], check=False)
            log_event("cpu", "Cool CPU triggered: stopped idle Chromium/desktop/audio helpers")
            self._send_json(200, {"ok": True, "system": _read_cpu_ram()})
            return

        if path == "/api/actions/clean-disk":
            task = submit_task(
                "shell",
                "shell",
                "rm -rf build/app/outputs .workstation/builds/*.apk .workstation/builds/*.apk.sha256 ~/.gradle/caches/build-cache-* ~/.npm/_cacache 2>/dev/null || true; df -h /",
            )
            self._send_json(202, task)
            return

        if path == "/api/actions/start-desktop":
            task = submit_task("shell", "shell", "bash scripts/start-ubuntu-desktop.sh")
            self._send_json(202, task)
            return

        if path == "/api/actions/git-push":
            if not body.get("confirm"):
                self._send_json(400, {"error": "Confirmation required: {confirm: true}"})
                return
            msg = str(body.get("message", "chore(workstation): checkpoint from Cloud Dashboard")).strip()
            task = submit_task("shell", "shell", f"git status -s && git push origin HEAD && echo 'Pushed ({msg})'")
            self._send_json(202, task)
            return

        if path == "/api/sync/push-db":
            import base64
            import gzip
            import tempfile
            rel = str(body.get("rel", "")).strip()
            b64 = str(body.get("data_gzip_b64", "")).strip()
            ag_dir = Path.home() / ".gemini" / "antigravity-ide"
            if rel == "conversation_summaries.db":
                target = ag_dir / "conversation_summaries.db"
            elif rel.startswith("conversations/") and re.fullmatch(r"conversations/[A-Za-z0-9._-]+\.db", rel):
                target = ag_dir / rel
            else:
                self._send_json(400, {"error": "Invalid rel path"})
                return
            if not b64:
                self._send_json(400, {"error": "Missing data_gzip_b64"})
                return
            raw_db = gzip.decompress(base64.b64decode(b64))
            if not raw_db.startswith(b"SQLite format 3\x00"):
                self._send_json(400, {"error": "Invalid SQLite payload"})
                return
            target.parent.mkdir(parents=True, exist_ok=True)
            with tempfile.NamedTemporaryFile(dir=str(target.parent), prefix=".sync_", suffix=".db", delete=False) as tf:
                tf.write(raw_db)
                tmp_path = tf.name
            try:
                os.replace(tmp_path, target)
                for suf in ("-wal", "-shm"):
                    side = Path(str(target) + suf)
                    if side.exists():
                        side.unlink(missing_ok=True)
            except Exception as exc:
                try:
                    os.unlink(tmp_path)
                except OSError:
                    pass
                self._send_json(500, {"error": str(exc)})
                return
            self._send_json(200, {"ok": True, "rel": rel, "bytes": len(raw_db)})
            return

        if path == "/api/sync/push-chunk":
            import base64
            rel = str(body.get("rel", "")).strip()
            upload_id = str(body.get("uploadId", "")).strip()
            idx = int(body.get("index", -1))
            chunk_b64 = str(body.get("chunkB64", "")).strip()
            if not re.fullmatch(r"[A-Za-z0-9_-]{8,48}", upload_id) or idx < 0 or not chunk_b64:
                self._send_json(400, {"error": "Invalid uploadId, index, or chunkB64"})
                return
            if rel != "conversation_summaries.db" and not (
                rel.startswith("conversations/") and re.fullmatch(r"conversations/[A-Za-z0-9._-]+\.db", rel)
            ):
                self._send_json(400, {"error": "Invalid rel path"})
                return
            chunk_dir = STATE_DIR / ".sync_chunks" / upload_id
            chunk_dir.mkdir(parents=True, exist_ok=True)
            raw_chunk = base64.b64decode(chunk_b64)
            (chunk_dir / f"{idx:05d}.part").write_bytes(raw_chunk)
            self._send_json(200, {"ok": True, "index": idx, "bytes": len(raw_chunk)})
            return

        if path == "/api/sync/commit-chunks":
            import gzip
            import shutil
            import tempfile
            rel = str(body.get("rel", "")).strip()
            upload_id = str(body.get("uploadId", "")).strip()
            total = int(body.get("total", 0))
            if not re.fullmatch(r"[A-Za-z0-9_-]{8,48}", upload_id) or total <= 0:
                self._send_json(400, {"error": "Invalid uploadId or total"})
                return
            ag_dir = Path.home() / ".gemini" / "antigravity-ide"
            if rel == "conversation_summaries.db":
                target = ag_dir / "conversation_summaries.db"
            elif rel.startswith("conversations/") and re.fullmatch(r"conversations/[A-Za-z0-9._-]+\.db", rel):
                target = ag_dir / rel
            else:
                self._send_json(400, {"error": "Invalid rel path"})
                return
            chunk_dir = STATE_DIR / ".sync_chunks" / upload_id
            parts = [chunk_dir / f"{i:05d}.part" for i in range(total)]
            if any(not p.is_file() for p in parts):
                self._send_json(400, {"error": "Missing chunk parts"})
                return
            try:
                assembled = b"".join(p.read_bytes() for p in parts)
                raw_db = gzip.decompress(assembled)
                if not raw_db.startswith(b"SQLite format 3\x00"):
                    self._send_json(400, {"error": "Invalid assembled SQLite payload"})
                    return
                target.parent.mkdir(parents=True, exist_ok=True)
                with tempfile.NamedTemporaryFile(dir=str(target.parent), prefix=".sync_", suffix=".db", delete=False) as tf:
                    tf.write(raw_db)
                    tmp_path = tf.name
                os.replace(tmp_path, target)
                for suf in ("-wal", "-shm"):
                    Path(str(target) + suf).unlink(missing_ok=True)
                self._send_json(200, {"ok": True, "rel": rel, "bytes": len(raw_db), "chunks": total})
            finally:
                shutil.rmtree(chunk_dir, ignore_errors=True)
            return

        if path == "/api/webview/cmd":
            cid = secrets.token_hex(8)
            ev = threading.Event()
            cmd_obj = {
                "id": cid,
                "action": str(body.get("action", "eval_js")),
                "tab": str(body.get("tab", "")),
                "url": str(body.get("url", "")),
                "script": str(body.get("script", "")),
                "selector": str(body.get("selector", "")),
            }
            with _WV_LOCK:
                if len(_WV_QUEUE) > 20:
                    _WV_QUEUE.pop(0)
                _WV_QUEUE.append(cmd_obj)
                _WV_EVENTS[cid] = ev
            wait_s = min(15.0, max(1.0, float(body.get("timeout", 10.0))))
            if ev.wait(timeout=wait_s):
                with _WV_LOCK:
                    res = _WV_RESULTS.pop(cid, {"ok": False, "error": "Missing result"})
                    _WV_EVENTS.pop(cid, None)
                self._send_json(200, res)
            else:
                with _WV_LOCK:
                    _WV_EVENTS.pop(cid, None)
                self._send_json(504, {"ok": False, "id": cid, "error": "Cloud Studio WebView did not respond in time (is AntiGem/Browser tab open?)"})
            return

        if path == "/api/webview/result":
            cid = str(body.get("id", "")).strip()
            if not cid:
                self._send_json(400, {"error": "Missing id"})
                return
            with _WV_LOCK:
                _WV_RESULTS[cid] = {
                    "ok": bool(body.get("ok", True)),
                    "id": cid,
                    "result": body.get("result"),
                    "error": body.get("error"),
                }
                ev = _WV_EVENTS.get(cid)
            if ev is not None:
                ev.set()
            self._send_json(200, {"ok": True})
            return

        if path == "/api/sync/push-history":
            if not isinstance(body, dict):
                self._send_json(400, {"error": "Invalid JSON object"})
                return
            STATE_DIR.mkdir(parents=True, exist_ok=True)
            tmp_snap = STATE_DIR / ".phone_history_snapshot.tmp"
            tmp_snap.write_text(scrub_secrets(json.dumps(body)), encoding="utf-8")
            os.replace(tmp_snap, PHONE_HISTORY_SNAPSHOT)
            counts = {k: len(body.get(k) or []) for k in ("codex", "opencode", "antigem")}
            self._send_json(200, {"ok": True, "counts": counts})
            return

        if path == "/api/actions/stop-codespace":
            if not body.get("confirm"):
                self._send_json(400, {"error": "Confirmation required: {confirm: true}"})
                return
            tasks = _list_tasks(50)
            active = [t for t in tasks if t["status"] in ("QUEUED", "RUNNING")]
            if active and not body.get("force"):
                self._send_json(409, {"error": "Active tasks running", "active_tasks": len(active)})
                return
            cs_name = os.environ.get("CODESPACE_NAME", "")
            log_event("codespace", f"Manual checkpoint & stop requested for {cs_name or 'host'}", "warn")
            if cs_name and shutil.which("gh"):
                subprocess.Popen(["bash", "-lc", f"sleep 1 && gh codespace stop -c '{cs_name}'"], start_new_session=True)
                self._send_json(202, {"stopping": cs_name})
            else:
                self._send_json(200, {"note": "Not inside Codespace or gh missing; checkpoint saved only"})
            return

        self._send_json(404, {"error": "Not found"})


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--host", default="0.0.0.0")
    parser.add_argument("--port", type=int, default=8787)
    args = parser.parse_args()

    init_db()
    touch_activity()
    quota_ledger.record_start(reason="server_start")
    tok = ensure_token()
    log_event("system", f"Workstation server started on {args.host}:{args.port}")

    srv = ThreadingHTTPServer((args.host, args.port), WorkstationHandler)
    srv.auth_token = tok  # type: ignore[attr-defined]
    token_hash = hashlib.sha256(tok.encode()).hexdigest()[:10]
    print(f"[workstation] Listening on http://{args.host}:{args.port} (token sha256={token_hash}...; file={TOKEN_FILE})")
    try:
        srv.serve_forever()
    except KeyboardInterrupt:
        pass
    finally:
        srv.server_close()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
