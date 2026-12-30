#!/usr/bin/env python3
"""Automatic Two-Way Head <-> Worker AI Council Loop (ZERO copy-paste!).

Lets the owner pick ANY installed official CLI as the **HEAD** (Chief Boss)
and ANY others as **WORKERS**:
  - `codex`    : Official ChatGPT/OpenAI Codex CLI (already logged in via ChatGPT!)
                 Auto-discovers extra accounts: `~/.codex`, `~/.codex-acc2`, ...
  - `agy`      : Antigravity CLI (`--model`, `--effort low|medium|high|xhigh|max`)
  - `opencode` : OpenCode CLI (`--model provider/model#variant`)
  - `claude`   : Claude CLI (`claude -p`)
  - `local`    : Zero-token local router (`tool/ai_harness.py`)

How the automatic dialogue works (up to `max_rounds`, stops early on `DONE`):
  1. HEAD reads USER GOAL + compact shared transcript of all prior turns.
  2. HEAD outputs strict JSON deciding `status: CONTINUE | DONE` and sending
     exact instructions directly to chosen workers (+ models/efforts).
  3. Each WORKER automatically executes, writes its reply into the shared
     SQLite transcript (`.antigem/boss_missions.db` -> `council_messages`),
     and fires live robot events to `286 BADGYM` (`:8766`).
  4. Loop feeds every worker's real output automatically back to HEAD until
     HEAD replies `DONE` or `max_rounds` is reached (hard quota guard).

Zero cookie scraping, zero secrets stored in git, zero copy-paste required.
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

HEAD_PROMPT_TEMPLATE = """You are the **HEAD (Chief Architect)** in an automated multi-AI council for BAD GYM.
Available workers you can command directly: {workers}
Default models (override per task if helpful): agy={agy_model} (effort={effort}), opencode={opencode_model}

Round {round_no} of {max_rounds}.
USER GOAL:
{goal}

SHARED CONVERSATION SO FAR (previous worker outputs — read carefully before deciding):
{transcript}

Respond with ONLY a compact JSON object wrapped in ```json ... ```:
```json
{{
  "status": "CONTINUE",
  "thought": "Brief reasoning for the user",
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
- Set `"status": "DONE"` and put your concise final summary in `"final_answer"` (with `"assignments": []`) as soon as the goal is satisfied.
- Never ask the user to copy-paste anything. Assign tasks directly to workers.
- Never output secrets, cookies, or tokens. Keep tasks small, safe, and focused."""


@dataclass
class CouncilTurn:
    session_id: str
    round_no: int
    speaker: str       # codex | agy | opencode | claude | local | user
    role: str          # head | worker | goal
    model: str
    status: str        # ok | dry_run | quota_cooldown | error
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
                final_answer TEXT
            )
            """
        )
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
) -> None:
    try:
        _init_council_db()
        now = time.time()
        with sqlite3.connect(cb.MISSION_DB) as conn:
            conn.execute(
                """
                INSERT INTO council_sessions
                (session_id, created_at, updated_at, head, head_model, workers_json, goal, mode, state, max_rounds, current_round, final_answer)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                ON CONFLICT(session_id) DO UPDATE SET
                    updated_at=excluded.updated_at,
                    state=excluded.state,
                    current_round=excluded.current_round,
                    final_answer=excluded.final_answer
                """,
                (session_id, now, now, head, head_model, json.dumps(workers), goal, mode, state, max_rounds, current_round, final_answer),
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
    """Reads latest (or specific) council session and its full shared dialogue."""
    _init_council_db()
    with sqlite3.connect(cb.MISSION_DB) as conn:
        conn.row_factory = sqlite3.Row
        if session_id:
            row = conn.execute("SELECT * FROM council_sessions WHERE session_id = ?", (session_id,)).fetchone()
        else:
            row = conn.execute("SELECT * FROM council_sessions ORDER BY created_at DESC LIMIT 1").fetchone()
        if not row:
            return {"ok": True, "session": None, "messages": []}
        sid = row["session_id"]
        msgs = conn.execute(
            "SELECT round_no, speaker, role, model, status, duration_ms, content, created_at FROM council_messages WHERE session_id = ? ORDER BY id ASC",
            (sid,),
        ).fetchall()
    session = dict(row)
    session["workers"] = json.loads(session.pop("workers_json") or "[]")
    return {"ok": True, "session": session, "messages": [dict(m) for m in msgs]}


def build_agent_cmd(
    agent: str,
    prompt: str,
    *,
    model: str = "",
    effort: str = "medium",
    timeout_s: int = 120,
    codex_profile_path: str = "",
    read_only_sandbox: bool = False,
) -> tuple[list[str], dict[str, str]]:
    """Constructs a safe CLI invocation (`shell=False`) for any supported AI."""
    env = dict(os.environ)
    if agent == "codex":
        if codex_profile_path:
            env["CODEX_HOME"] = codex_profile_path
        cmd = ["codex", "exec", "--skip-git-repo-check"]
        if read_only_sandbox:
            cmd.extend(["-s", "read-only"])
        if model:
            cmd.extend(["-c", f'model="{model}"'])
        cmd.append(prompt)
        return cmd, env
    if agent == "agy":
        cmd = ["agy", "--print", f"--print-timeout={timeout_s}s"]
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
        cmd = ["claude", "-p", prompt]
        return cmd, env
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
) -> tuple[str, int, str]:
    """Invokes an official CLI agent with automatic Codex account rotation on quota errors."""
    profiles = cb.discover_codex_profiles() if agent == "codex" else []
    active_paths = [p["path"] for p in profiles if p.get("exists")] or [""]

    t0 = time.monotonic()
    last_out = ""
    for path in active_paths:
        cmd, env = build_agent_cmd(
            agent,
            prompt,
            model=model,
            effort=effort,
            timeout_s=timeout_s,
            codex_profile_path=path,
            read_only_sandbox=read_only,
        )
        try:
            proc = subprocess.run(
                cmd,
                env=env,
                cwd=str(REPO_ROOT),
                capture_output=True,
                text=True,
                timeout=timeout_s,
            )
            dur = int((time.monotonic() - t0) * 1000)
            stdout = (proc.stdout or "").strip()
            stderr = (proc.stderr or "").strip()
            combined = stdout or stderr
            if proc.returncode == 0 and stdout:
                return "ok", dur, stdout
            if cb.QUOTA_ERROR_RE.search(stdout + "\n" + stderr):
                last_out = combined[:400]
                continue
            return "error", dur, (stderr or stdout or f"exit {proc.returncode}")[:600]
        except subprocess.TimeoutExpired:
            return "error", int((time.monotonic() - t0) * 1000), f"{agent} timed out after {timeout_s}s"
        except Exception as e:
            return "error", int((time.monotonic() - t0) * 1000), str(e)[:400]
    return "quota_cooldown", int((time.monotonic() - t0) * 1000), last_out or f"{agent} quota exhausted"


def parse_head_decision(text: str, allowed_workers: list[str]) -> dict[str, Any]:
    """Parses HEAD's JSON directive safely; falls back to DONE on plain text reply."""
    try:
        data = cb._extract_json_object(text)
    except Exception:
        return {
            "status": "DONE",
            "thought": "Head replied in plain text",
            "final_answer": (text or "").strip()[:1200],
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
        return "(none yet — this is Round 1; assign initial work to your workers)"
    lines: list[str] = []
    for t in turns[-12:]:
        snippet = re.sub(r"\s+", " ", t.content).strip()[:max_per_turn]
        lines.append(f"[R{t.round_no} {t.role.upper()} {t.speaker}{'/' + t.model if t.model else ''} ({t.status})]: {snippet}")
    return "\n".join(lines)


def run_council(
    goal: str,
    *,
    head: str = "codex",
    workers: list[str] | None = None,
    head_model: str = "",
    agy_model: str = "",
    opencode_model: str = "",
    effort: str = "medium",
    max_rounds: int = 3,
    timeout_s: int = 90,
    live: bool = False,
    read_only: bool = True,
    agent_url: str = cb.DEFAULT_AGENT_URL,
    runner: Callable[..., tuple[str, int, str]] | None = None,
) -> dict[str, Any]:
    """Runs the automatic Head <-> Worker dialogue loop until DONE or max_rounds."""
    if head not in ALLOWED_HEADS:
        raise ValueError(f"Unsupported head '{head}'; allowed: {ALLOWED_HEADS}")
    worker_list = [w.strip().lower() for w in (workers or ["agy", "opencode", "local"]) if w.strip().lower() in ALLOWED_AGENTS]
    if not worker_list:
        worker_list = ["local"]
    rounds_cap = max(1, min(6, int(max_rounds)))
    session_id = f"council_{int(time.time() * 1000)}"
    mode = "live" if live else "dry_run"
    invoke = runner or invoke_cli_agent

    turns: list[CouncilTurn] = []
    _save_session(
        session_id,
        head=head,
        head_model=head_model,
        workers=worker_list,
        goal=goal,
        mode=mode,
        state="running",
        max_rounds=rounds_cap,
        current_round=0,
    )

    final_answer = ""
    for r in range(1, rounds_cap + 1):
        _save_session(
            session_id,
            head=head,
            head_model=head_model,
            workers=worker_list,
            goal=goal,
            mode=mode,
            state="running",
            max_rounds=rounds_cap,
            current_round=r,
        )
        cb.emit_cursor_event(
            agent_url,
            {
                "botId": f"council_head_{head}",
                "role": "ux",
                "modelSlot": f"{head.upper()}·HEAD",
                "accountAlias": "HEAD",
                "effort": effort,
                "mood": "thinking",
                "thought": f"R{r}: deciding next step",
                "intentTitle": f"{head.upper()} Council Head",
                "phase": "inspecting",
                "ttl": 60,
            },
        )
        head_prompt = HEAD_PROMPT_TEMPLATE.format(
            workers=", ".join(worker_list),
            agy_model=agy_model or "default",
            opencode_model=opencode_model or "default",
            effort=effort,
            round_no=r,
            max_rounds=rounds_cap,
            goal=goal,
            transcript=format_transcript(turns),
        )
        if not live and runner is None:
            head_status, head_ms = "dry_run", 0
            if r == 1:
                head_raw = json.dumps(
                    {
                        "status": "CONTINUE",
                        "thought": f"Dry-run delegation from {head} to {worker_list[0]}",
                        "assignments": [{"worker": worker_list[0], "model": agy_model, "effort": effort, "task": goal}],
                    }
                )
            else:
                head_raw = json.dumps(
                    {
                        "status": "DONE",
                        "thought": "Worker reported back cleanly",
                        "final_answer": f"Dry-run completed between HEAD={head} and workers={worker_list}",
                        "assignments": [],
                    }
                )
        else:
            head_status, head_ms, head_raw = invoke(
                head,
                head_prompt,
                model=head_model,
                effort=effort,
                timeout_s=timeout_s,
                read_only=read_only,
            )

        decision = parse_head_decision(head_raw, worker_list)
        head_turn = CouncilTurn(
            session_id=session_id,
            round_no=r,
            speaker=head,
            role="head",
            model=head_model,
            status=head_status,
            duration_ms=head_ms,
            content=head_raw[:1500],
            created_at=time.time(),
        )
        turns.append(head_turn)
        _append_turn(head_turn)

        if head_status != "ok" and head_status != "dry_run":
            final_answer = f"HEAD ({head}) stopped with {head_status}: {head_raw[:300]}"
            break
        if decision["status"] == "DONE" or not decision["assignments"]:
            final_answer = decision["final_answer"] or decision["thought"] or head_raw[:500]
            break

        for idx, asn in enumerate(decision["assignments"], start=1):
            w = asn["worker"]
            w_model = asn["model"] or (agy_model if w == "agy" else (opencode_model if w == "opencode" else ""))
            w_effort = asn["effort"] if asn["effort"] in cb.ALLOWED_EFFORTS else effort
            if w == "local":
                # Keep deterministic harness prompt free of wrapper keywords like "codex"/"agent".
                w_prompt = asn["task"]
            else:
                w_prompt = (
                    f"You are worker `{w}` reporting automatically to HEAD `{head}` in BAD GYM Council (Round {r}).\n"
                    f"TASK FROM HEAD:\n{asn['task']}\n\n"
                    f"Reply concisely with facts/results so HEAD can verify immediately."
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
                w_status, w_ms, w_out = invoke(
                    w,
                    w_prompt,
                    model=w_model,
                    effort=w_effort,
                    timeout_s=timeout_s,
                    read_only=read_only,
                )

            w_turn = CouncilTurn(
                session_id=session_id,
                round_no=r,
                speaker=w,
                role="worker",
                model=w_model,
                status=w_status,
                duration_ms=w_ms,
                content=w_out[:1500],
                created_at=time.time(),
            )
            turns.append(w_turn)
            _append_turn(w_turn)
            cb.emit_cursor_event(
                agent_url,
                {
                    "botId": f"council_w_{w}_{idx}",
                    "role": "code",
                    "modelSlot": f"{w.upper()}",
                    "accountAlias": "WORKER",
                    "effort": w_effort,
                    "mood": "happy" if w_status in ("ok", "dry_run") else "warning",
                    "thought": w_status,
                    "intentTitle": f"{w.upper()} replied to {head.upper()}",
                    "phase": "verifying",
                    "ttl": 20,
                },
            )

    if not final_answer:
        final_answer = f"Reached max_rounds={rounds_cap}; inspect transcript for latest worker output."

    _save_session(
        session_id,
        head=head,
        head_model=head_model,
        workers=worker_list,
        goal=goal,
        mode=mode,
        state="done",
        max_rounds=rounds_cap,
        current_round=turns[-1].round_no if turns else 0,
        final_answer=final_answer,
    )
    return {
        "ok": True,
        "session_id": session_id,
        "head": head,
        "workers": worker_list,
        "mode": mode,
        "rounds_used": turns[-1].round_no if turns else 0,
        "final_answer": final_answer,
        "messages": [asdict(t) for t in turns],
    }


def main() -> int:
    ap = argparse.ArgumentParser(description="Automatic Two-Way Head <-> Worker AI Council")
    ap.add_argument("--goal", default="", help="Goal given once — Head and Workers talk automatically")
    ap.add_argument("--head", default="codex", choices=ALLOWED_HEADS, help="Who is the BOSS")
    ap.add_argument("--workers", default="agy,opencode,local", help="Comma-separated worker agents")
    ap.add_argument("--head-model", default="")
    ap.add_argument("--agy-model", default="")
    ap.add_argument("--opencode-model", default="")
    ap.add_argument("--effort", default="medium", choices=cb.ALLOWED_EFFORTS)
    ap.add_argument("--max-rounds", type=int, default=3)
    ap.add_argument("--timeout", type=int, default=90)
    ap.add_argument("--allow-edits", action="store_true", help="Disable Codex read-only sandbox (default: read-only)")
    ap.add_argument("--agent-url", default=cb.DEFAULT_AGENT_URL)
    ap.add_argument("--live", action="store_true", help="Run real CLIs (default: dry-run)")
    ap.add_argument("--status", action="store_true", help="Show latest council session transcript")
    ap.add_argument("--session-id", default="")
    args = ap.parse_args()

    if args.status:
        print(json.dumps(get_session_status(args.session_id or None), indent=2))
        return 0
    if not args.goal:
        ap.error("Provide --goal or --status")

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
        agent_url=args.agent_url,
    )
    print(json.dumps(report, indent=2))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
