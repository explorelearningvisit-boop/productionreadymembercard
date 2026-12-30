#!/usr/bin/env python3
"""ChatGPT Chief-of-Staff Multi-Agent Orchestrator for BAD GYM.

Architecture (100% sanctioned official CLIs, zero cookie scraping, zero secrets in git):
  TOP BRAIN (Planner):
    - Official `codex exec` CLI supporting multiple authorized ChatGPT/Codex
      profile directories (`~/.codex`, `~/.codex-acc2`, `~/.codex-acc3`, ...).
    - OR a pasted/shared ChatGPT Web plan (`--plan-file` / `docs/CHATGPT_PLAN.md`).
    - OR optional OpenRouter GPT model (`OPENROUTER_API_KEY` env var).

  EXECUTION SWARM (Workers under ChatGPT's structured JSON orders):
    - `agy`        : Antigravity CLI (`--model`, `--effort`, `--print`)
    - `opencode`   : OpenCode CLI (`--model provider/model#variant`)
    - `codex`      : Extra authorized ChatGPT/Codex account slots (round-robin)
    - `openrouter` : OpenRouter multi-model pool (requires `OPENROUTER_API_KEY`)
    - `local`      : Zero-token local router (`tool/ai_harness.py`)

Dry-run is the default so running probes/tests spends ZERO LLM quota. Pass
`--live` explicitly to invoke real worker CLIs.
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
import urllib.error
import urllib.request
from dataclasses import asdict, dataclass, field
from pathlib import Path
from typing import Any

REPO_ROOT = Path(__file__).resolve().parent.parent
MISSION_DB = REPO_ROOT / ".antigem" / "boss_missions.db"
DEFAULT_AGENT_URL = "http://127.0.0.1:8766"

ALLOWED_WORKERS = ("agy", "opencode", "codex", "openrouter", "local")
ALLOWED_EFFORTS = ("low", "medium", "high", "xhigh", "max")
MAX_TASKS_PER_MISSION = 12

QUOTA_ERROR_RE = re.compile(
    r"(429|rate[ _-]?limit|quota|credit|insufficient|resource_exhausted|"
    r"usage limit|too many requests|exhausted|cooldown)",
    re.IGNORECASE,
)

BOSS_SYSTEM_PROMPT = """You are the Chief Technical Architect (Top Boss) for BAD GYM (Flutter Android + Python bridge).
Think deeply, plan cleanly, and output ONLY a compact JSON object wrapped in ```json ... ``` so the local
orchestrator can dispatch subtasks directly to specialized worker models:

```json
{
  "summary": "1-line strategy",
  "tasks": [
    {
      "id": "t1",
      "title": "Short title",
      "worker": "agy",
      "model": "gemini-4-hydrogen",
      "effort": "high",
      "role": "ux",
      "target_element": "PassFrame",
      "goal": "Exact, minimal, verifiable engineering instruction",
      "files": ["lib/..."]
    }
  ]
}
```

Valid `worker` values:
- `agy`: Antigravity (owner's Hydrogen / Helium / Flash models; supports `effort`: low|medium|high|xhigh|max)
- `opencode`: OpenCode CLI multi-model pool (e.g. `muse-ember-1.1-free`, `nemotron`)
- `codex`: Extra authorized ChatGPT/Codex account slots for code review/planning
- `openrouter`: OpenRouter multi-model pool (only if `OPENROUTER_API_KEY` is configured)
- `local`: Zero-token deterministic local helper (`tool/ai_harness.py`, audits, checks)

Rules: keep tasks minimal (<= 6), non-overlapping files, never run full `flutter test` or APK builds on phone CPU,
and never output API keys, passwords, or cookies."""


@dataclass
class MissionTask:
    id: str
    title: str
    worker: str
    goal: str
    model: str = ""
    effort: str = "medium"
    role: str = "code"
    target_element: str = ""
    files: list[str] = field(default_factory=list)


@dataclass
class TaskResult:
    id: str
    title: str
    worker: str
    model: str
    effort: str
    account_slot: str
    status: str  # dry_run | ok | quota_cooldown | error | skipped
    duration_ms: int
    output_preview: str


def discover_codex_profiles(home: Path | None = None) -> list[dict[str, Any]]:
    """Discovers authorized `~/.codex` and `~/.codex-*` profile dirs without reading secrets."""
    base = home or Path.home()
    candidates = [base / ".codex"]
    candidates.extend(sorted(p for p in base.glob(".codex-*") if p.is_dir()))
    profiles: list[dict[str, Any]] = []
    for idx, p in enumerate(candidates, start=1):
        exists = p.is_dir()
        has_config = (p / "config.toml").is_file() or (p / "auth.json").is_file()
        profiles.append(
            {
                "slot": f"codex#{idx}",
                "path": str(p),
                "exists": exists,
                "configured": has_config,
            }
        )
    return profiles


def worker_readiness() -> dict[str, Any]:
    """Boolean-only probe of installed CLIs & API key presence (zero secret values exposed)."""
    return {
        "agy": {"installed": bool(shutil.which("agy")), "config_dir": (Path.home() / ".gemini").is_dir()},
        "opencode": {"installed": bool(shutil.which("opencode")), "config_dir": (Path.home() / ".config" / "opencode").is_dir()},
        "codex": {
            "installed": bool(shutil.which("codex")),
            "profiles": discover_codex_profiles(),
        },
        "claude": {"installed": bool(shutil.which("claude")), "config_dir": (Path.home() / ".claude").is_dir()},
        "openrouter": {"api_key_set": bool(os.environ.get("OPENROUTER_API_KEY", "").strip())},
        "local": {"ready": (REPO_ROOT / "tool" / "ai_harness.py").is_file()},
    }


def _extract_json_object(text: str) -> dict[str, Any]:
    """Extracts a JSON object from raw text or a ```json ... ``` fenced block."""
    raw = (text or "").strip()
    if not raw:
        raise ValueError("Empty planner response")
    fence = re.search(r"```(?:json)?\s*(\{.*?\})\s*```", raw, re.DOTALL | re.IGNORECASE)
    if fence:
        return json.loads(fence.group(1))
    if raw.startswith("{"):
        return json.loads(raw)
    start = raw.find("{")
    end = raw.rfind("}")
    if start >= 0 and end > start:
        return json.loads(raw[start : end + 1])
    raise ValueError("No valid JSON mission plan found in planner response")


def parse_mission_plan(text_or_obj: str | dict[str, Any]) -> tuple[str, list[MissionTask]]:
    """Validates and normalizes a ChatGPT Boss mission plan."""
    data = text_or_obj if isinstance(text_or_obj, dict) else _extract_json_object(text_or_obj)
    summary = str(data.get("summary") or "Mission plan").strip()[:200]
    raw_tasks = data.get("tasks")
    if not isinstance(raw_tasks, list) or not raw_tasks:
        raise ValueError("Mission plan must include a non-empty 'tasks' list")
    tasks: list[MissionTask] = []
    for i, item in enumerate(raw_tasks[:MAX_TASKS_PER_MISSION], start=1):
        if not isinstance(item, dict):
            raise ValueError(f"Task #{i} must be an object")
        worker = str(item.get("worker") or "local").strip().lower()
        if worker not in ALLOWED_WORKERS:
            raise ValueError(f"Unsupported worker '{worker}' in task #{i}; allowed: {ALLOWED_WORKERS}")
        effort = str(item.get("effort") or "medium").strip().lower()
        if effort not in ALLOWED_EFFORTS:
            effort = "medium"
        goal = str(item.get("goal") or "").strip()
        if not goal:
            raise ValueError(f"Task #{i} is missing 'goal'")
        files_raw = item.get("files") or []
        files = [str(f).strip() for f in files_raw if str(f).strip()][:12] if isinstance(files_raw, list) else []
        tasks.append(
            MissionTask(
                id=str(item.get("id") or f"t{i}").strip()[:24],
                title=str(item.get("title") or goal[:48]).strip()[:80],
                worker=worker,
                goal=goal,
                model=str(item.get("model") or "").strip()[:80],
                effort=effort,
                role=str(item.get("role") or "code").strip()[:24],
                target_element=str(item.get("target_element") or "").strip()[:48],
                files=files,
            )
        )
    return summary, tasks


def build_worker_command(
    task: MissionTask,
    *,
    timeout_s: int = 180,
    codex_profile: dict[str, Any] | None = None,
) -> tuple[list[str], dict[str, str]]:
    """Builds a safe argument list (`shell=False`) and minimal env overrides."""
    env = dict(os.environ)
    if task.worker == "agy":
        cmd = ["agy", "--print", f"--print-timeout={timeout_s}s"]
        if task.model:
            cmd.extend(["--model", task.model])
        if task.effort in ALLOWED_EFFORTS:
            cmd.extend(["--effort", task.effort])
        cmd.append(task.goal)
        return cmd, env

    if task.worker == "opencode":
        cmd = ["opencode", "run"]
        if task.model:
            cmd.extend(["--model", task.model])
        cmd.append(task.goal)
        return cmd, env

    if task.worker == "codex":
        if codex_profile and codex_profile.get("path"):
            env["CODEX_HOME"] = str(codex_profile["path"])
        cmd = ["codex", "exec"]
        if task.model:
            cmd.extend(["-c", f'model="{task.model}"'])
        cmd.append(task.goal)
        return cmd, env

    if task.worker == "local":
        return [sys.executable, str(REPO_ROOT / "tool" / "ai_harness.py"), "--route", task.goal], env

    raise ValueError(f"Worker '{task.worker}' does not use a local CLI command")


def emit_cursor_event(agent_url: str, payload: dict[str, Any]) -> None:
    """Best-effort live robot notification into `286 BADGYM` (:8766)."""
    try:
        req = urllib.request.Request(
            f"{agent_url.rstrip('/')}/agent/cursor-event",
            data=json.dumps(payload).encode("utf-8"),
            headers={"Content-Type": "application/json"},
            method="POST",
        )
        urllib.request.urlopen(req, timeout=1.5).read()
    except Exception:
        pass


def _init_db() -> None:
    MISSION_DB.parent.mkdir(parents=True, exist_ok=True)
    with sqlite3.connect(MISSION_DB) as conn:
        conn.execute(
            """
            CREATE TABLE IF NOT EXISTS missions (
                mission_id TEXT PRIMARY KEY,
                created_at REAL,
                boss_source TEXT,
                goal TEXT,
                summary TEXT,
                mode TEXT,
                report_json TEXT
            )
            """
        )


def save_mission(mission_id: str, boss_source: str, goal: str, summary: str, mode: str, report: dict[str, Any]) -> None:
    try:
        _init_db()
        with sqlite3.connect(MISSION_DB) as conn:
            conn.execute(
                "INSERT OR REPLACE INTO missions VALUES (?, ?, ?, ?, ?, ?, ?)",
                (mission_id, time.time(), boss_source, goal, summary, mode, json.dumps(report)),
            )
    except Exception:
        pass


def recent_missions(limit: int = 10) -> list[dict[str, Any]]:
    if not MISSION_DB.is_file():
        return []
    with sqlite3.connect(MISSION_DB) as conn:
        conn.row_factory = sqlite3.Row
        rows = conn.execute(
            "SELECT mission_id, created_at, boss_source, goal, summary, mode FROM missions ORDER BY created_at DESC LIMIT ?",
            (limit,),
        ).fetchall()
    return [dict(r) for r in rows]


def _run_openrouter(task: MissionTask, timeout_s: int = 90) -> TaskResult:
    key = os.environ.get("OPENROUTER_API_KEY", "").strip()
    if not key:
        return TaskResult(
            id=task.id,
            title=task.title,
            worker="openrouter",
            model=task.model or "default",
            effort=task.effort,
            account_slot="openrouter",
            status="skipped",
            duration_ms=0,
            output_preview="OPENROUTER_API_KEY is not set in environment",
        )
    t0 = time.monotonic()
    body = {
        "model": task.model or "openai/gpt-4o-mini",
        "messages": [{"role": "user", "content": task.goal}],
    }
    req = urllib.request.Request(
        "https://openrouter.ai/api/v1/chat/completions",
        data=json.dumps(body).encode("utf-8"),
        headers={
            "Authorization": f"Bearer {key}",
            "Content-Type": "application/json",
            "HTTP-Referer": "https://github.com/explorelearningvisit-boop/productionreadymembercard",
            "X-Title": "BAD GYM ChatGPT Boss Orchestrator",
        },
        method="POST",
    )
    try:
        with urllib.request.urlopen(req, timeout=timeout_s) as resp:
            payload = json.loads(resp.read().decode("utf-8"))
        text = payload["choices"][0]["message"]["content"]
        return TaskResult(
            id=task.id,
            title=task.title,
            worker="openrouter",
            model=body["model"],
            effort=task.effort,
            account_slot="openrouter",
            status="ok",
            duration_ms=int((time.monotonic() - t0) * 1000),
            output_preview=str(text).strip()[:400],
        )
    except urllib.error.HTTPError as e:
        msg = f"HTTP {e.code}"
        status = "quota_cooldown" if e.code == 429 else "error"
        return TaskResult(task.id, task.title, "openrouter", body["model"], task.effort, "openrouter", status, int((time.monotonic() - t0) * 1000), msg)
    except Exception as e:
        return TaskResult(task.id, task.title, "openrouter", body["model"], task.effort, "openrouter", "error", int((time.monotonic() - t0) * 1000), str(e)[:300])


def run_boss_planning(
    goal: str,
    *,
    boss_model: str = "",
    timeout_s: int = 120,
    codex_profiles: list[dict[str, Any]] | None = None,
    agent_url: str = DEFAULT_AGENT_URL,
) -> tuple[str, str]:
    """Asks the top ChatGPT/Codex Boss CLI to produce a structured JSON mission plan."""
    emit_cursor_event(
        agent_url,
        {
            "botId": "chatgpt_boss",
            "role": "ux",
            "modelSlot": f"ChatGPT·Boss",
            "accountAlias": "TOP",
            "effort": "high",
            "mood": "thinking",
            "thought": f"Planning: {goal[:28]}",
            "intentTitle": "ChatGPT Chief Planner",
            "phase": "inspecting",
            "ttl": 60,
        },
    )
    prompt = f"{BOSS_SYSTEM_PROMPT}\n\nUSER GOAL:\n{goal}\n"
    profiles = [p for p in (codex_profiles or discover_codex_profiles()) if p.get("exists")]
    if not profiles:
        profiles = [{"slot": "codex#1", "path": str(Path.home() / ".codex"), "exists": False}]

    last_err = ""
    for prof in profiles:
        env = dict(os.environ)
        env["CODEX_HOME"] = prof["path"]
        cmd = ["codex", "exec"]
        if boss_model:
            cmd.extend(["-c", f'model="{boss_model}"'])
        cmd.append(prompt)
        try:
            proc = subprocess.run(cmd, env=env, cwd=str(REPO_ROOT), capture_output=True, text=True, timeout=timeout_s)
            combined = (proc.stdout or "") + "\n" + (proc.stderr or "")
            if proc.returncode == 0 and proc.stdout.strip():
                return prof["slot"], proc.stdout
            if QUOTA_ERROR_RE.search(combined):
                last_err = f"{prof['slot']} quota/rate-limit hit, trying next account"
                continue
            last_err = combined.strip()[:300] or f"exit {proc.returncode}"
        except Exception as e:
            last_err = str(e)[:250]
    raise RuntimeError(f"ChatGPT Boss planning failed across {len(profiles)} slot(s): {last_err}")


def build_feedback_report(mission_id: str, summary: str, results: list[TaskResult]) -> str:
    """Builds a compact report ready to feed back to ChatGPT Boss for the next step."""
    lines = [f"### Mission `{mission_id}` — {summary}"]
    for r in results:
        lines.append(
            f"- `{r.id}` [{r.status}] `{r.worker}` ({r.account_slot}{'/' + r.model if r.model else ''}, {r.effort}) "
            f"`{r.duration_ms}ms`: {r.output_preview.replace(chr(10), ' ')[:160]}"
        )
    return "\n".join(lines)


def execute_mission(
    goal: str,
    *,
    plan_text: str | dict[str, Any] | None = None,
    live: bool = False,
    boss_model: str = "",
    default_agy_model: str = "",
    default_effort: str = "high",
    timeout_s: int = 180,
    agent_url: str = DEFAULT_AGENT_URL,
) -> dict[str, Any]:
    mission_id = f"boss_{int(time.time() * 1000)}"
    codex_profiles = discover_codex_profiles()
    configured_codex = [p for p in codex_profiles if p.get("exists")]
    codex_cursor = 0

    if plan_text is not None:
        boss_source = "external_chatgpt_plan"
        raw_plan = plan_text
    elif live:
        boss_source, raw_plan = run_boss_planning(
            goal,
            boss_model=boss_model,
            timeout_s=min(timeout_s, 150),
            codex_profiles=codex_profiles,
            agent_url=agent_url,
        )
    else:
        boss_source = "dry_run_template"
        raw_plan = {
            "summary": f"Dry-run mission plan for: {goal[:60]}",
            "tasks": [
                {
                    "id": "t1",
                    "title": "Route & context lookup",
                    "worker": "local",
                    "effort": "low",
                    "role": "code",
                    "goal": goal,
                },
                {
                    "id": "t2",
                    "title": "Antigravity primary execution",
                    "worker": "agy",
                    "model": default_agy_model or "gemini-4-hydrogen",
                    "effort": default_effort,
                    "role": "ux",
                    "goal": goal,
                },
            ],
        }

    summary, tasks = parse_mission_plan(raw_plan)
    results: list[TaskResult] = []

    for idx, task in enumerate(tasks):
        if task.worker == "agy" and not task.model and default_agy_model:
            task.model = default_agy_model

        prof = None
        slot = task.worker
        if task.worker == "codex" and configured_codex:
            prof = configured_codex[codex_cursor % len(configured_codex)]
            slot = prof["slot"]
            codex_cursor += 1
        elif task.worker == "agy":
            slot = f"agy:{task.model or 'default'}"
        elif task.worker == "opencode":
            slot = f"opencode:{task.model or 'default'}"

        emit_cursor_event(
            agent_url,
            {
                "botId": f"boss_{task.id}",
                "role": task.role,
                "modelSlot": slot,
                "accountAlias": task.worker.upper(),
                "effort": task.effort,
                "mood": "editing" if live else "scanning",
                "thought": task.title[:26],
                "intentTitle": task.title,
                "targetElementId": task.target_element or None,
                "phase": "mutating" if live else "inspecting",
                "ttl": 45,
            },
        )

        if not live:
            preview = "openrouter API call" if task.worker == "openrouter" else " ".join(
                build_worker_command(task, timeout_s=timeout_s, codex_profile=prof)[0]
            )
            results.append(TaskResult(task.id, task.title, task.worker, task.model, task.effort, slot, "dry_run", 0, preview[:240]))
            continue

        if task.worker == "openrouter":
            results.append(_run_openrouter(task, timeout_s=min(timeout_s, 90)))
            continue

        cmd, env = build_worker_command(task, timeout_s=timeout_s, codex_profile=prof)
        t0 = time.monotonic()
        try:
            proc = subprocess.run(cmd, env=env, cwd=str(REPO_ROOT), capture_output=True, text=True, timeout=timeout_s)
            dur = int((time.monotonic() - t0) * 1000)
            out = (proc.stdout or proc.stderr or "").strip()
            if proc.returncode == 0:
                status = "ok"
            elif QUOTA_ERROR_RE.search(out):
                status = "quota_cooldown"
            else:
                status = "error"
            results.append(TaskResult(task.id, task.title, task.worker, task.model, task.effort, slot, status, dur, out[:400]))
        except Exception as e:
            results.append(TaskResult(task.id, task.title, task.worker, task.model, task.effort, slot, "error", int((time.monotonic() - t0) * 1000), str(e)[:300]))

        emit_cursor_event(
            agent_url,
            {
                "botId": f"boss_{task.id}",
                "role": task.role,
                "modelSlot": slot,
                "accountAlias": task.worker.upper(),
                "effort": task.effort,
                "mood": "happy" if results[-1].status == "ok" else "warning",
                "thought": results[-1].status,
                "intentTitle": task.title,
                "phase": "verifying",
                "ttl": 20,
            },
        )

    report = {
        "ok": all(r.status in ("ok", "dry_run", "skipped") for r in results),
        "mission_id": mission_id,
        "boss_source": boss_source,
        "mode": "live" if live else "dry_run",
        "summary": summary,
        "results": [asdict(r) for r in results],
        "feedback_markdown": build_feedback_report(mission_id, summary, results),
    }
    save_mission(mission_id, boss_source, goal, summary, report["mode"], report)
    return report


def main() -> int:
    ap = argparse.ArgumentParser(description="ChatGPT Chief-of-Staff Multi-Agent Orchestrator")
    ap.add_argument("--probe", action="store_true", help="Print installed CLIs, codex accounts & key presence")
    ap.add_argument("--prompt", action="store_true", help="Print reusable ChatGPT Web Boss system prompt")
    ap.add_argument("--goal", default="", help="User goal for ChatGPT Boss to plan and delegate")
    ap.add_argument("--plan-file", default="", help="Path to a ChatGPT JSON/markdown plan file (skips Codex call)")
    ap.add_argument("--boss-model", default="", help="Optional Codex/ChatGPT Boss model override")
    ap.add_argument("--agy-model", default="", help="Default Antigravity model (e.g. gemini-4-hydrogen)")
    ap.add_argument("--effort", default="high", choices=ALLOWED_EFFORTS)
    ap.add_argument("--timeout", type=int, default=180)
    ap.add_argument("--agent-url", default=DEFAULT_AGENT_URL)
    ap.add_argument("--live", action="store_true", help="Execute worker CLIs (default: dry-run)")
    args = ap.parse_args()

    if args.probe:
        print(json.dumps({"ok": True, "workers": worker_readiness(), "recent_missions": recent_missions(5)}, indent=2))
        return 0
    if args.prompt:
        print(BOSS_SYSTEM_PROMPT)
        return 0
    if not args.goal and not args.plan_file:
        ap.error("Provide --probe, --prompt, --goal, or --plan-file")

    plan_text = Path(args.plan_file).read_text(encoding="utf-8") if args.plan_file else None
    report = execute_mission(
        args.goal or Path(args.plan_file).name,
        plan_text=plan_text,
        live=args.live,
        boss_model=args.boss_model,
        default_agy_model=args.agy_model,
        default_effort=args.effort,
        timeout_s=args.timeout,
        agent_url=args.agent_url,
    )
    print(json.dumps(report, indent=2))
    return 0 if report["ok"] else 1


if __name__ == "__main__":
    raise SystemExit(main())
