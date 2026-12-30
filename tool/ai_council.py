#!/usr/bin/env python3
"""Persistent-Thread Two-Way AI Council (ChatGPT/Luna <-> Antigravity <-> OpenCode).

Key capabilities built per owner directive:
1. **Single-Chat / Drawer Persistence (`--sticky`)**:
   Uses `codex exec --json` to capture the real `thread_id` (UUID) on turn 1,
   then reuses **`codex exec resume <thread_id>`** on subsequent turns so:
     - All history stays inside ONE ChatGPT/Codex drawer thread.
     - Prompt context stays intact (`cached_input_tokens` reused, 0 idle tokens
       when stopped between Termux hits).
2. **Automatic Context Rollover + Compact Handoff**:
   Monitors real `input_tokens` & `turns` from `--json` telemetry in SQLite
   (`.antigem/boss_missions.db -> council_threads`). When context exceeds
   `--rollover-tokens` (default 90,000) or `--max-turns-per-thread` (default 24),
   automatically summarizes the old thread and seeds the new ChatGPT thread!
3. **Two-Way Zero-Copy-Paste Execution & Quota Fallback**:
   Head (`codex` / `gpt-6-luna` / `agy` / `opencode` / `claude`) sends JSON
   assignments -> workers run via official CLIs & push live cursors to
   `:8766` -> if `agy` hits quota (`429`), fallback executes via `codex`
   (`gpt-6-luna`) or `opencode` cleanly!
"""
from __future__ import annotations

import argparse
import json
import os
import re
import sqlite3
import subprocess
import sys
import time
from dataclasses import asdict, dataclass
from pathlib import Path
from typing import Any, Callable

REPO_ROOT = Path(__file__).resolve().parent.parent
if str(REPO_ROOT / "tool") not in sys.path:
    sys.path.insert(0, str(REPO_ROOT / "tool"))

import chatgpt_boss as cb  # noqa: E402

ALLOWED_AGENTS = ("codex", "agy", "opencode", "claude", "local")
ALLOWED_HEADS = ("codex", "agy", "opencode", "claude")
DEFAULT_CODEX_MODEL = "gpt-6-luna"
DEFAULT_ROLLOVER_TOKENS = 90000
DEFAULT_MAX_TURNS_PER_THREAD = 24

HEAD_PROMPT_TEMPLATE = """You are the **HEAD (Chief Architect)** in an automated multi-AI council for BAD GYM.
Available workers you can command directly: {workers}
Default models: codex={head_model}, agy={agy_model} (effort={effort}), opencode={opencode_model}

Round {round_no} of {max_rounds}.
USER GOAL:
{goal}

SHARED CONVERSATION SO FAR (previous worker outputs — read carefully before deciding):
{transcript}

Respond with ONLY a compact JSON object wrapped in ```json ... ```:
```json
{{
  "status": "CONTINUE",
  "thought": "Brief reasoning",
  "final_answer": "",
  "assignments": [
    {{
      "worker": "agy",
      "model": "{agy_model}",
      "effort": "{effort}",
      "task": "Exact concise task for this worker"
    }}
  ]
}}
```
Rules:
- Set `"status": "DONE"` with `"assignments": []` and your concise summary in `"final_answer"` as soon as the goal is complete.
- Never ask the user to copy-paste. Keep tasks minimal, safe, and non-overlapping. Never expose secrets/cookies."""


@dataclass
class CouncilTurn:
    session_id: str
    round_no: int
    speaker: str
    role: str
    model: str
    status: str
    duration_ms: int
    content: str
    created_at: float


def _init_council_db() -> None:
    cb.MISSION_DB.parent.mkdir(parents=True, exist_ok=True)
    with sqlite3.connect(cb.MISSION_DB) as conn:
        conn.execute(
            """
            CREATE TABLE IF NOT EXISTS council_sessions (
                session_id TEXT PRIMARY KEY,
                created_at REAL,
                updated_at REAL,
                head TEXT,
                head_model TEXT,
                workers_json TEXT,
                goal TEXT,
                mode TEXT,
                state TEXT,
                max_rounds INTEGER,
                current_round INTEGER,
                final_answer TEXT,
                thread_id TEXT
            )
            """
        )
        # Backfill column for older DBs cleanly
        cols = {r[1] for r in conn.execute("PRAGMA table_info(council_sessions)").fetchall()}
        if "thread_id" not in cols:
            conn.execute("ALTER TABLE council_sessions ADD COLUMN thread_id TEXT DEFAULT ''")

        conn.execute(
            """
            CREATE TABLE IF NOT EXISTS council_messages (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                session_id TEXT,
                round_no INTEGER,
                speaker TEXT,
                role TEXT,
                model TEXT,
                status TEXT,
                duration_ms INTEGER,
                content TEXT,
                created_at REAL
            )
            """
        )
        conn.execute(
            """
            CREATE TABLE IF NOT EXISTS council_threads (
                thread_id TEXT PRIMARY KEY,
                agent TEXT,
                model TEXT,
                profile_path TEXT,
                turns INTEGER DEFAULT 0,
                input_tokens INTEGER DEFAULT 0,
                cached_tokens INTEGER DEFAULT 0,
                output_tokens INTEGER DEFAULT 0,
                state TEXT DEFAULT 'active',
                handoff_summary TEXT DEFAULT '',
                created_at REAL,
                updated_at REAL
            )
            """
        )


def get_active_thread(agent: str = "codex") -> dict[str, Any] | None:
    _init_council_db()
    with sqlite3.connect(cb.MISSION_DB) as conn:
        conn.row_factory = sqlite3.Row
        row = conn.execute(
            "SELECT * FROM council_threads WHERE agent = ? AND state = 'active' ORDER BY updated_at DESC LIMIT 1",
            (agent,),
        ).fetchone()
    return dict(row) if row else None


def upsert_thread(
    thread_id: str,
    *,
    agent: str,
    model: str,
    profile_path: str = "",
    add_turns: int = 1,
    input_tokens: int = 0,
    cached_tokens: int = 0,
    output_tokens: int = 0,
    state: str = "active",
    handoff_summary: str | None = None,
) -> None:
    if not thread_id:
        return
    _init_council_db()
    now = time.time()
    with sqlite3.connect(cb.MISSION_DB) as conn:
        existing = conn.execute("SELECT turns, input_tokens, cached_tokens, output_tokens, handoff_summary FROM council_threads WHERE thread_id = ?", (thread_id,)).fetchone()
        if existing:
            new_turns = (existing[0] or 0) + add_turns
            new_in = max(existing[1] or 0, input_tokens) if input_tokens else (existing[1] or 0)
            new_cached = (existing[2] or 0) + cached_tokens
            new_out = (existing[3] or 0) + output_tokens
            summary = handoff_summary if handoff_summary is not None else (existing[4] or "")
            conn.execute(
                """
                UPDATE council_threads
                SET turns=?, input_tokens=?, cached_tokens=?, output_tokens=?, state=?, handoff_summary=?, updated_at=?
                WHERE thread_id=?
                """,
                (new_turns, new_in, new_cached, new_out, state, summary, now, thread_id),
            )
        else:
            conn.execute(
                """
                INSERT INTO council_threads
                (thread_id, agent, model, profile_path, turns, input_tokens, cached_tokens, output_tokens, state, handoff_summary, created_at, updated_at)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                """,
                (thread_id, agent, model, profile_path, add_turns, input_tokens, cached_tokens, output_tokens, state, handoff_summary or "", now, now),
            )


def needs_thread_rollover(
    thread: dict[str, Any] | None,
    *,
    rollover_tokens: int = DEFAULT_ROLLOVER_TOKENS,
    max_turns: int = DEFAULT_MAX_TURNS_PER_THREAD,
) -> bool:
    if not thread:
        return False
    return (
        int(thread.get("input_tokens") or 0) >= rollover_tokens
        or int(thread.get("turns") or 0) >= max_turns
    )


def build_rollover_handoff(old_thread_id: str, max_msgs: int = 8) -> str:
    """Distills recent messages on the expiring thread into a compact seed for the next chat."""
    _init_council_db()
    with sqlite3.connect(cb.MISSION_DB) as conn:
        conn.row_factory = sqlite3.Row
        rows = conn.execute(
            """
            SELECT m.round_no, m.speaker, m.role, m.status, m.content
            FROM council_messages m
            JOIN council_sessions s ON s.session_id = m.session_id
            WHERE s.thread_id = ?
            ORDER BY m.id DESC LIMIT ?
            """,
            (old_thread_id, max_msgs),
        ).fetchall()
    if not rows:
        return f"[CONTINUITY FROM PREVIOUS CHAT {old_thread_id[:8]}]: Read docs/AI_LIVING_CONTEXT.md & current repo HEAD before continuing."
    bullets = []
    for r in reversed(rows):
        txt = re.sub(r"\s+", " ", r["content"] or "").strip()[:180]
        bullets.append(f"- R{r['round_no']} {r['speaker']}({r['role']},{r['status']}): {txt}")
    return f"[ROLLED OVER FROM CHAT {old_thread_id[:8]} — CONTEXT COMPACTED]\n" + "\n".join(bullets)


def parse_codex_jsonl(stdout: str) -> dict[str, Any]:
    """Extracts thread_id, agent message text, and real token counters from `codex exec --json`."""
    thread_id = ""
    messages: list[str] = []
    input_tokens = 0
    cached_tokens = 0
    output_tokens = 0
    for line in (stdout or "").splitlines():
        line = line.strip()
        if not line.startswith("{"):
            continue
        try:
            ev = json.loads(line)
        except Exception:
            continue
        etype = ev.get("type")
        if etype == "thread.started" and ev.get("thread_id"):
            thread_id = str(ev["thread_id"])
        elif etype == "item.completed":
            item = ev.get("item") or {}
            if item.get("type") == "agent_message" and item.get("text"):
                messages.append(str(item["text"]))
        elif etype == "turn.completed":
            u = ev.get("usage") or {}
            input_tokens = int(u.get("input_tokens") or 0)
            cached_tokens = int(u.get("cached_input_tokens") or 0)
            output_tokens = int(u.get("output_tokens") or 0)
    text = "\n".join(messages).strip()
    if not text and not thread_id:
        text = (stdout or "").strip()
    return {
        "thread_id": thread_id,
        "text": text,
        "input_tokens": input_tokens,
        "cached_tokens": cached_tokens,
        "output_tokens": output_tokens,
    }


def _save_session(
    session_id: str,
    *,
    head: str,
    head_model: str,
    workers: list[str],
    goal: str,
    mode: str,
    state: str,
    max_rounds: int,
    current_round: int,
    final_answer: str = "",
    thread_id: str = "",
) -> None:
    try:
        _init_council_db()
        now = time.time()
        with sqlite3.connect(cb.MISSION_DB) as conn:
            conn.execute(
                """
                INSERT INTO council_sessions
                (session_id, created_at, updated_at, head, head_model, workers_json, goal, mode, state, max_rounds, current_round, final_answer, thread_id)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                ON CONFLICT(session_id) DO UPDATE SET
                    updated_at=excluded.updated_at,
                    state=excluded.state,
                    current_round=excluded.current_round,
                    final_answer=excluded.final_answer,
                    thread_id=COALESCE(NULLIF(excluded.thread_id, ''), council_sessions.thread_id)
                """,
                (session_id, now, now, head, head_model, json.dumps(workers), goal, mode, state, max_rounds, current_round, final_answer, thread_id),
            )
    except Exception:
        pass


def _append_turn(turn: CouncilTurn) -> None:
    try:
        _init_council_db()
        with sqlite3.connect(cb.MISSION_DB) as conn:
            conn.execute(
                """
                INSERT INTO council_messages
                (session_id, round_no, speaker, role, model, status, duration_ms, content, created_at)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
                """,
                (
                    turn.session_id,
                    turn.round_no,
                    turn.speaker,
                    turn.role,
                    turn.model,
                    turn.status,
                    turn.duration_ms,
                    turn.content[:2400],
                    turn.created_at,
                ),
            )
    except Exception:
        pass


def get_session_status(session_id: str | None = None) -> dict[str, Any]:
    _init_council_db()
    with sqlite3.connect(cb.MISSION_DB) as conn:
        conn.row_factory = sqlite3.Row
        row = (
            conn.execute("SELECT * FROM council_sessions WHERE session_id = ?", (session_id,)).fetchone()
            if session_id
            else conn.execute("SELECT * FROM council_sessions ORDER BY created_at DESC LIMIT 1").fetchone()
        )
        threads = [
            dict(t)
            for t in conn.execute("SELECT thread_id, agent, model, turns, input_tokens, cached_tokens, state, updated_at FROM council_threads ORDER BY updated_at DESC LIMIT 6").fetchall()
        ]
        if not row:
            return {"ok": True, "session": None, "messages": [], "threads": threads}
        sid = row["session_id"]
        msgs = conn.execute(
            "SELECT round_no, speaker, role, model, status, duration_ms, content, created_at FROM council_messages WHERE session_id = ? ORDER BY id ASC",
            (sid,),
        ).fetchall()
    session = dict(row)
    session["workers"] = json.loads(session.pop("workers_json") or "[]")
    return {"ok": True, "session": session, "messages": [dict(m) for m in msgs], "threads": threads}


def build_agent_cmd(
    agent: str,
    prompt: str,
    *,
    model: str = "",
    effort: str = "medium",
    timeout_s: int = 120,
    codex_profile_path: str = "",
    read_only_sandbox: bool = False,
    resume_thread_id: str = "",
    json_events: bool = False,
) -> tuple[list[str], dict[str, str]]:
    """Constructs a safe CLI invocation (`shell=False`), including persistent `resume <thread_id>`."""
    env = dict(os.environ)
    if agent == "codex":
        if codex_profile_path:
            env["CODEX_HOME"] = codex_profile_path
        if resume_thread_id:
            cmd = ["codex", "exec", "resume", "--skip-git-repo-check"]
            if json_events:
                cmd.append("--json")
            if model:
                cmd.extend(["-c", f'model="{model}"'])
            cmd.extend([resume_thread_id, prompt])
        else:
            cmd = ["codex", "exec", "--skip-git-repo-check"]
            if json_events:
                cmd.append("--json")
            if read_only_sandbox:
                cmd.extend(["-s", "read-only"])
            if model:
                cmd.extend(["-c", f'model="{model}"'])
            cmd.append(prompt)
        return cmd, env
    if agent == "agy":
        cmd = ["agy", "--print", f"--print-timeout={timeout_s}s"]
        if resume_thread_id:
            cmd.extend(["--conversation", resume_thread_id])
        if model:
            cmd.extend(["--model", model])
        if effort in cb.ALLOWED_EFFORTS:
            cmd.extend(["--effort", effort])
        cmd.append(prompt)
        return cmd, env
    if agent == "opencode":
        cmd = ["opencode", "run"]
        if model:
            cmd.extend(["--model", model])
        cmd.append(prompt)
        return cmd, env
    if agent == "claude":
        return ["claude", "-p", prompt], env
    if agent == "local":
        return [sys.executable, str(REPO_ROOT / "tool" / "ai_harness.py"), "--route", prompt], env
    raise ValueError(f"Unsupported agent: {agent}")


def invoke_cli_agent(
    agent: str,
    prompt: str,
    *,
    model: str = "",
    effort: str = "medium",
    timeout_s: int = 120,
    read_only: bool = True,
    sticky: bool = False,
    rollover_tokens: int = DEFAULT_ROLLOVER_TOKENS,
    max_turns_per_thread: int = DEFAULT_MAX_TURNS_PER_THREAD,
) -> tuple[str, int, str, str]:
    """Invokes an official CLI with persistent thread reuse, rollover, and quota rotation.

    Returns `(status, duration_ms, text, thread_id)`.
    """
    profiles = cb.discover_codex_profiles() if agent == "codex" else []
    active_paths = [p["path"] for p in profiles if p.get("exists")] or [""]

    resume_id = ""
    effective_prompt = prompt
    if agent == "codex" and sticky:
        cur = get_active_thread("codex")
        if cur:
            if needs_thread_rollover(cur, rollover_tokens=rollover_tokens, max_turns=max_turns_per_thread):
                handoff = build_rollover_handoff(cur["thread_id"])
                upsert_thread(
                    cur["thread_id"],
                    agent="codex",
                    model=cur.get("model") or model,
                    add_turns=0,
                    state="rolled_over",
                    handoff_summary=handoff,
                )
                effective_prompt = f"{handoff}\n\n{prompt}"
                resume_id = ""
            else:
                resume_id = str(cur["thread_id"])
                if cur.get("profile_path"):
                    active_paths = [str(cur["profile_path"])] + [p for p in active_paths if p != str(cur["profile_path"])]

    t0 = time.monotonic()
    last_out = ""
    for idx, path in enumerate(active_paths):
        use_resume = resume_id if idx == 0 else ""
        cmd, env = build_agent_cmd(
            agent,
            effective_prompt,
            model=model or (DEFAULT_CODEX_MODEL if agent == "codex" else ""),
            effort=effort,
            timeout_s=timeout_s,
            codex_profile_path=path,
            read_only_sandbox=read_only,
            resume_thread_id=use_resume,
            json_events=(agent == "codex"),
        )
        try:
            proc = subprocess.run(cmd, env=env, cwd=str(REPO_ROOT), capture_output=True, text=True, timeout=timeout_s)
            dur = int((time.monotonic() - t0) * 1000)
            stdout = (proc.stdout or "").strip()
            stderr = (proc.stderr or "").strip()
            if agent == "codex" and proc.returncode == 0 and stdout:
                parsed = parse_codex_jsonl(stdout)
                tid = parsed["thread_id"] or use_resume
                if tid and sticky:
                    upsert_thread(
                        tid,
                        agent="codex",
                        model=model or DEFAULT_CODEX_MODEL,
                        profile_path=path,
                        add_turns=1,
                        input_tokens=parsed["input_tokens"],
                        cached_tokens=parsed["cached_tokens"],
                        output_tokens=parsed["output_tokens"],
                    )
                if parsed["text"]:
                    return "ok", dur, parsed["text"], tid
            if proc.returncode == 0 and stdout:
                return "ok", dur, stdout, use_resume
            combined = stdout + "\n" + stderr
            if cb.QUOTA_ERROR_RE.search(combined):
                last_out = combined.strip()[:400]
                continue
            return "error", dur, (stderr or stdout or f"exit {proc.returncode}")[:600], use_resume
        except subprocess.TimeoutExpired:
            return "error", int((time.monotonic() - t0) * 1000), f"{agent} timed out after {timeout_s}s", use_resume
        except Exception as e:
            return "error", int((time.monotonic() - t0) * 1000), str(e)[:400], use_resume
    return "quota_cooldown", int((time.monotonic() - t0) * 1000), last_out or f"{agent} quota exhausted", ""


def parse_head_decision(text: str, allowed_workers: list[str]) -> dict[str, Any]:
    try:
        data = cb._extract_json_object(text)
    except Exception:
        return {
            "status": "DONE",
            "thought": "Head replied in plain text",
            "final_answer": (text or "").strip()[:1500],
            "assignments": [],
        }
    status = str(data.get("status") or "DONE").strip().upper()
    if status not in ("CONTINUE", "DONE"):
        status = "DONE"
    raw_assignments = data.get("assignments") or []
    assignments: list[dict[str, str]] = []
    if isinstance(raw_assignments, list):
        for a in raw_assignments[:4]:
            if not isinstance(a, dict):
                continue
            w = str(a.get("worker") or "").strip().lower()
            task = str(a.get("task") or "").strip()
            if w in allowed_workers and task:
                assignments.append(
                    {
                        "worker": w,
                        "model": str(a.get("model") or "").strip()[:80],
                        "effort": str(a.get("effort") or "medium").strip().lower(),
                        "task": task,
                    }
                )
    if not assignments and status == "CONTINUE":
        status = "DONE"
    return {
        "status": status,
        "thought": str(data.get("thought") or "").strip()[:300],
        "final_answer": str(data.get("final_answer") or "").strip()[:1500],
        "assignments": assignments,
    }


def format_transcript(turns: list[CouncilTurn], max_per_turn: int = 800) -> str:
    if not turns:
        return "(none yet — Round 1; assign focused work to your workers)"
    lines: list[str] = []
    for t in turns[-12:]:
        snippet = re.sub(r"\s+", " ", t.content).strip()[:max_per_turn]
        lines.append(f"[R{t.round_no} {t.role.upper()} {t.speaker}{'/' + t.model if t.model else ''} ({t.status})]: {snippet}")
    return "\n".join(lines)


def _call_runner(runner: Callable[..., Any], agent: str, prompt: str, **kwargs: Any) -> tuple[str, int, str, str]:
    res = runner(agent, prompt, **kwargs)
    if len(res) == 4:
        return res
    st, ms, out = res
    return st, ms, out, ""


def run_council(
    goal: str,
    *,
    head: str = "codex",
    workers: list[str] | None = None,
    head_model: str = DEFAULT_CODEX_MODEL,
    agy_model: str = "",
    opencode_model: str = "",
    effort: str = "medium",
    max_rounds: int = 3,
    timeout_s: int = 90,
    live: bool = False,
    read_only: bool = True,
    sticky: bool = True,
    agent_url: str = cb.DEFAULT_AGENT_URL,
    runner: Callable[..., Any] | None = None,
) -> dict[str, Any]:
    if head not in ALLOWED_HEADS:
        raise ValueError(f"Unsupported head '{head}'; allowed: {ALLOWED_HEADS}")
    worker_list = [w.strip().lower() for w in (workers or ["agy", "opencode", "local"]) if w.strip().lower() in ALLOWED_AGENTS]
    if not worker_list:
        worker_list = ["local"]
    rounds_cap = max(1, min(6, int(max_rounds)))
    session_id = f"council_{int(time.time() * 1000)}"
    mode = "live" if live else "dry_run"
    invoke = runner or invoke_cli_agent
    eff_head_model = head_model or (DEFAULT_CODEX_MODEL if head == "codex" else "")

    turns: list[CouncilTurn] = []
    used_thread_id = ""
    _save_session(
        session_id,
        head=head,
        head_model=eff_head_model,
        workers=worker_list,
        goal=goal,
        mode=mode,
        state="running",
        max_rounds=rounds_cap,
        current_round=0,
    )

    final_answer = ""
    failed_workers: list[str] = []
    for r in range(1, rounds_cap + 1):
        _save_session(
            session_id,
            head=head,
            head_model=eff_head_model,
            workers=worker_list,
            goal=goal,
            mode=mode,
            state="running",
            max_rounds=rounds_cap,
            current_round=r,
            thread_id=used_thread_id,
        )
        cb.emit_cursor_event(
            agent_url,
            {
                "botId": f"council_head_{head}",
                "role": "ux",
                "modelSlot": f"{head.upper()}·{eff_head_model or 'HEAD'}",
                "accountAlias": "HEAD",
                "effort": effort,
                "mood": "thinking",
                "thought": f"R{r}: planning",
                "intentTitle": f"{head.upper()} Boss",
                "phase": "inspecting",
                "ttl": 60,
            },
        )
        head_prompt = HEAD_PROMPT_TEMPLATE.format(
            workers=", ".join(worker_list),
            head_model=eff_head_model or "default",
            agy_model=agy_model or "default",
            opencode_model=opencode_model or "default",
            effort=effort,
            round_no=r,
            max_rounds=rounds_cap,
            goal=goal,
            transcript=format_transcript(turns),
        )
        if not live and runner is None:
            head_status, head_ms, head_tid = "dry_run", 0, ""
            head_raw = json.dumps(
                {
                    "status": "CONTINUE" if r == 1 else "DONE",
                    "thought": "Dry-run delegation" if r == 1 else "Complete",
                    "final_answer": "" if r == 1 else f"Dry-run completed HEAD={head}({eff_head_model})",
                    "assignments": [{"worker": worker_list[0], "model": agy_model, "effort": effort, "task": goal}] if r == 1 else [],
                }
            )
        else:
            head_status, head_ms, head_raw, head_tid = _call_runner(
                invoke,
                head,
                head_prompt,
                model=eff_head_model,
                effort=effort,
                timeout_s=timeout_s,
                read_only=read_only,
                sticky=sticky,
            )
            if head_tid:
                used_thread_id = head_tid

        decision = parse_head_decision(head_raw, worker_list)
        head_turn = CouncilTurn(session_id, r, head, "head", eff_head_model, head_status, head_ms, head_raw[:1500], time.time())
        turns.append(head_turn)
        _append_turn(head_turn)

        if head_status not in ("ok", "dry_run"):
            final_answer = f"HEAD ({head}) stopped with {head_status}: {head_raw[:300]}"
            break
        if decision["status"] == "DONE" or not decision["assignments"]:
            final_answer = decision["final_answer"] or decision["thought"] or head_raw[:600]
            break

        for idx, asn in enumerate(decision["assignments"], start=1):
            w = asn["worker"]
            w_model = asn["model"] or (agy_model if w == "agy" else (opencode_model if w == "opencode" else ""))
            w_effort = asn["effort"] if asn["effort"] in cb.ALLOWED_EFFORTS else effort
            w_prompt = asn["task"] if w == "local" else (
                f"You are worker `{w}` reporting automatically to HEAD `{head}` (Round {r}).\n"
                f"TASK FROM HEAD:\n{asn['task']}\n\nReply concisely with verified facts/output."
            )
            cb.emit_cursor_event(
                agent_url,
                {
                    "botId": f"council_w_{w}_{idx}",
                    "role": "code",
                    "modelSlot": f"{w.upper()}{('·' + w_model) if w_model else ''}",
                    "accountAlias": "WORKER",
                    "effort": w_effort,
                    "mood": "editing" if live else "scanning",
                    "thought": asn["task"][:26],
                    "intentTitle": f"{w.upper()} Worker",
                    "phase": "mutating" if live else "inspecting",
                    "ttl": 45,
                },
            )
            if not live and runner is None:
                w_status, w_ms = "dry_run", 0
                cmd, _ = build_agent_cmd(w, asn["task"], model=w_model, effort=w_effort, timeout_s=timeout_s)
                w_out = f"Would run: {' '.join(cmd[:6])}"
            else:
                w_status, w_ms, w_out, _ = _call_runner(
                    invoke,
                    w,
                    w_prompt,
                    model=w_model,
                    effort=w_effort,
                    timeout_s=timeout_s,
                    read_only=read_only,
                    sticky=False,
                )
                # Quota fallback: if primary worker (e.g. `agy`) hits quota/cooldown, retry automatically on Luna (`codex`)!
                if w_status == "quota_cooldown" and w != "codex":
                    fallback_out = w_out
                    primary_worker = w
                    w_status, w_ms, w_out, _ = _call_runner(
                        invoke,
                        "codex",
                        w_prompt,
                        model=DEFAULT_CODEX_MODEL,
                        effort="medium",
                        timeout_s=timeout_s,
                        read_only=read_only,
                        sticky=False,
                    )
                    w = f"{w}->codex({DEFAULT_CODEX_MODEL})"
                    # Persist the executor that actually produced this result.
                    # The previous value left the primary model in the transcript,
                    # which made fallback telemetry and the drawer misleading.
                    w_model = DEFAULT_CODEX_MODEL
                    w_effort = "medium"
                    if w_status != "ok":
                        w_out = f"Primary {primary_worker} quota hit ({fallback_out[:120]}); fallback: {w_out}"

            w_turn = CouncilTurn(session_id, r, w, "worker", w_model, w_status, w_ms, w_out[:1500], time.time())
            turns.append(w_turn)
            _append_turn(w_turn)
            if w_status not in ("ok", "dry_run"):
                failed_workers.append(f"{w} ({w_status})")
            cb.emit_cursor_event(
                agent_url,
                {
                    "botId": f"council_w_{idx}",
                    "role": "code",
                    "modelSlot": w.upper(),
                    "accountAlias": "WORKER",
                    "effort": w_effort,
                    "mood": "happy" if w_status in ("ok", "dry_run") else "warning",
                    "thought": w_status,
                    "intentTitle": f"{w} replied",
                    "phase": "verifying",
                    "ttl": 20,
                },
            )

    if not final_answer:
        final_answer = f"Reached max_rounds={rounds_cap}; inspect transcript for latest worker output."

    session_state = "partial" if failed_workers else "done"
    if failed_workers:
        final_answer = (
            f"Partial result: {', '.join(failed_workers)} did not complete. "
            f"HEAD summary: {final_answer}"
        )

    _save_session(
        session_id,
        head=head,
        head_model=eff_head_model,
        workers=worker_list,
        goal=goal,
        mode=mode,
        state=session_state,
        max_rounds=rounds_cap,
        current_round=turns[-1].round_no if turns else 0,
        final_answer=final_answer,
        thread_id=used_thread_id,
    )
    return {
        "ok": not failed_workers,
        "state": session_state,
        "session_id": session_id,
        "thread_id": used_thread_id,
        "head": head,
        "head_model": eff_head_model,
        "workers": worker_list,
        "mode": mode,
        "rounds_used": turns[-1].round_no if turns else 0,
        "final_answer": final_answer,
        "messages": [asdict(t) for t in turns],
    }


def forward_prompt_to_chatgpt(
    prompt: str,
    *,
    model: str = DEFAULT_CODEX_MODEL,
    timeout_s: int = 120,
    read_only: bool = True,
    force_new_chat: bool = False,
) -> dict[str, Any]:
    """Sends a prompt straight to the persistent ChatGPT (`gpt-6-luna`) thread and stops cleanly.

    Minimal prompt overhead: reuses active `thread_id` in Codex drawer history so
    ChatGPT remembers previous turns across pauses and auto-rolls over with a compact
    summary when tokens/turns cross limits.
    """
    if force_new_chat:
        cur = get_active_thread("codex")
        if cur:
            upsert_thread(
                cur["thread_id"],
                agent="codex",
                model=cur.get("model") or model,
                add_turns=0,
                state="rolled_over",
                handoff_summary=build_rollover_handoff(cur["thread_id"]),
            )
    status, dur_ms, text, tid = invoke_cli_agent(
        "codex",
        prompt,
        model=model,
        timeout_s=timeout_s,
        read_only=read_only,
        sticky=True,
    )
    thread_meta = get_active_thread("codex") or {}
    return {
        "ok": status == "ok",
        "status": status,
        "duration_ms": dur_ms,
        "model": model,
        "thread_id": tid,
        "thread_turns": thread_meta.get("turns", 0),
        "thread_input_tokens": thread_meta.get("input_tokens", 0),
        "thread_cached_tokens": thread_meta.get("cached_tokens", 0),
        "reply": text,
    }


def main() -> int:
    ap = argparse.ArgumentParser(description="Persistent-Thread ChatGPT/Luna <-> Antigravity AI Council")
    ap.add_argument("--goal", default="", help="Goal given once")
    ap.add_argument("--forward-only", action="store_true", help="Send prompt straight to persistent ChatGPT/Luna thread and stop (zero extra loops)")
    ap.add_argument("--new-chat", action="store_true", help="Roll over to a fresh ChatGPT thread with compact handoff summary")
    ap.add_argument("--head", default="codex", choices=ALLOWED_HEADS)
    ap.add_argument("--workers", default="agy,opencode,local")
    ap.add_argument("--head-model", default=DEFAULT_CODEX_MODEL)
    ap.add_argument("--agy-model", default="")
    ap.add_argument("--opencode-model", default="")
    ap.add_argument("--effort", default="medium", choices=cb.ALLOWED_EFFORTS)
    ap.add_argument("--max-rounds", type=int, default=3)
    ap.add_argument("--timeout", type=int, default=120)
    ap.add_argument("--allow-edits", action="store_true")
    ap.add_argument("--no-sticky", action="store_true")
    ap.add_argument("--agent-url", default=cb.DEFAULT_AGENT_URL)
    ap.add_argument("--live", action="store_true")
    ap.add_argument("--status", action="store_true")
    ap.add_argument("--session-id", default="")
    args = ap.parse_args()

    if args.status:
        print(json.dumps(get_session_status(args.session_id or None), indent=2))
        return 0
    if not args.goal:
        ap.error("Provide --goal or --status")

    if args.forward_only:
        if not args.live:
            cur = get_active_thread("codex")
            print(json.dumps({"ok": True, "mode": "dry_run", "would_resume_thread": (cur or {}).get("thread_id", "(new)"), "model": args.head_model}, indent=2))
            return 0
        res = forward_prompt_to_chatgpt(
            args.goal,
            model=args.head_model,
            timeout_s=args.timeout,
            read_only=not args.allow_edits,
            force_new_chat=args.new_chat,
        )
        print(json.dumps(res, indent=2))
        return 0 if res["ok"] else 1

    report = run_council(
        args.goal,
        head=args.head,
        workers=[w.strip() for w in args.workers.split(",") if w.strip()],
        head_model=args.head_model,
        agy_model=args.agy_model,
        opencode_model=args.opencode_model,
        effort=args.effort,
        max_rounds=args.max_rounds,
        timeout_s=args.timeout,
        live=args.live,
        read_only=not args.allow_edits,
        sticky=not args.no_sticky,
        agent_url=args.agent_url,
    )
    print(json.dumps(report, indent=2))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
