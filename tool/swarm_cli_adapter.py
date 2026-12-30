#!/usr/bin/env python3
"""Phase 3 Authorized Multi-CLI Adapter for BAD GYM Ultra-Swarm.

Connects `tool/swarm_manager.py` provider slots to real local CLI tools
(`agy`, `opencode`, `codex`, `claude`) and zero-token local routing
(`tool/ai_harness.py`) without ever storing, reading, printing, or
committing API keys, OAuth tokens, or session cookies.

Usage:
  python3 tool/swarm_cli_adapter.py --probe
  python3 tool/swarm_cli_adapter.py --dispatch --goal "audit pass frame contrast" --cap code
  python3 tool/swarm_cli_adapter.py --dispatch --goal "summarize docs" --cap fast_text --live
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
from dataclasses import asdict, dataclass
from pathlib import Path
from typing import Callable

REPO_ROOT = Path(__file__).resolve().parent.parent
if str(REPO_ROOT / "tool") not in sys.path:
    sys.path.insert(0, str(REPO_ROOT / "tool"))

import swarm_manager as sm  # noqa: E402

QUOTA_ERROR_RE = re.compile(
    r"(429|rate[ _-]?limit|quota|credit|insufficient|resource_exhausted|"
    r"billing|usage limit|too many requests|exhausted|cooldown)",
    re.IGNORECASE,
)

# Maps logical swarm provider slots to documented local CLI binaries.
# Multiple AntiGem / AGY accounts are configured privately by the owner
# via separate CLI profile dirs (never stored in git).
SLOT_BINDINGS: dict[str, dict] = {
    "antigem_slot_1": {
        "cli": "agy",
        "args": lambda prompt, timeout_s: [
            "agy",
            "--print",
            f"--print-timeout={timeout_s}s",
            prompt,
        ],
        "config_hint": Path.home() / ".gemini",
    },
    "antigem_slot_2": {
        "cli": "claude",
        "args": lambda prompt, timeout_s: ["claude", "-p", prompt],
        "config_hint": Path.home() / ".claude",
    },
    "antigem_slot_3": {
        "cli": "codex",
        "args": lambda prompt, timeout_s: ["codex", "exec", prompt],
        "config_hint": Path.home() / ".codex",
    },
    "opencode_pool": {
        "cli": "opencode",
        "args": lambda prompt, timeout_s: ["opencode", "run", prompt],
        "config_hint": Path.home() / ".config" / "opencode" / "opencode.json",
    },
    "openrouter_pool": {
        "cli": "env_only",
        "env_var": "OPENROUTER_API_KEY",
    },
    "colab_gpu": {
        "cli": "manifest_only",
        "manifest": REPO_ROOT / ".antigem" / "drive_sync_manifest.json",
    },
    "local_zero_token": {
        "cli": "local_harness",
    },
}


@dataclass
class AdapterProbe:
    slot_id: str
    binary: str
    installed: bool
    configured: bool
    ready: bool
    note: str


def is_quota_or_limit_error(text: str) -> bool:
    """Returns True when CLI output indicates quota exhaustion or 429."""
    return bool(QUOTA_ERROR_RE.search(text or ""))


def probe_adapters() -> list[AdapterProbe]:
    """Safely inspects binary and config presence (boolean only; zero secrets read)."""
    results: list[AdapterProbe] = []
    for slot_id, spec in SLOT_BINDINGS.items():
        cli = spec["cli"]
        if cli == "local_harness":
            harness_ok = (REPO_ROOT / "tool" / "ai_harness.py").is_file()
            results.append(
                AdapterProbe(
                    slot_id=slot_id,
                    binary="python3 tool/ai_harness.py",
                    installed=harness_ok,
                    configured=harness_ok,
                    ready=harness_ok,
                    note="0-token SQLite/harness fallback always ready" if harness_ok else "missing ai_harness.py",
                )
            )
            continue

        if cli == "env_only":
            var = spec["env_var"]
            present = bool(os.environ.get(var, "").strip())
            results.append(
                AdapterProbe(
                    slot_id=slot_id,
                    binary=f"env:{var}",
                    installed=present,
                    configured=present,
                    ready=False,  # Requires explicit HTTPS runner opt-in
                    note=f"{var} set (bool check only)" if present else f"{var} not set in env",
                )
            )
            continue

        if cli == "manifest_only":
            manifest: Path = spec["manifest"]
            present = manifest.is_file()
            results.append(
                AdapterProbe(
                    slot_id=slot_id,
                    binary="notebooks/badgym_colab_gpu_worker.ipynb",
                    installed=(REPO_ROOT / "notebooks" / "badgym_colab_gpu_worker.ipynb").is_file(),
                    configured=present,
                    ready=present,
                    note="Colab Drive manifest ready" if present else "run export_drive_manifest first",
                )
            )
            continue

        found = shutil.which(cli) is not None
        hint: Path = spec["config_hint"]
        configured = hint.exists()
        ready = found and configured
        note = "ready (authorized local CLI)" if ready else (
            "binary installed; owner login/config pending" if found else "binary not installed"
        )
        results.append(
            AdapterProbe(
                slot_id=slot_id,
                binary=cli,
                installed=found,
                configured=configured,
                ready=ready,
                note=note,
            )
        )
    return results


def _run_local_harness(goal: str) -> tuple[bool, str, float]:
    """Deterministic zero-token routing via `tool/ai_harness.py`."""
    harness = REPO_ROOT / "tool" / "ai_harness.py"
    if not harness.is_file():
        return False, "ai_harness.py missing", 100.0
    try:
        proc = subprocess.run(
            [sys.executable, str(harness), "--route", goal],
            cwd=str(REPO_ROOT),
            capture_output=True,
            text=True,
            timeout=15,
            check=False,
        )
        out = (proc.stdout or proc.stderr).strip()
        if proc.returncode == 0 and out:
            snippet = out[:400].replace("\n", " | ")
            return True, f"local_zero_token routed: {snippet}", 100.0
        return False, f"local_harness rc={proc.returncode}: {out[:160]}", 100.0
    except Exception as exc:  # noqa: BLE001
        return False, f"local_harness error: {exc}", 100.0


def build_cli_runner(
    *,
    live: bool = False,
    timeout_s: int = 60,
    probes: list[AdapterProbe] | None = None,
    subproc_fn: Callable[..., subprocess.CompletedProcess[str]] = subprocess.run,
) -> Callable[[str, dict], tuple[bool, str, float]]:
    """Returns a `runner_fn` compatible with `swarm_manager.execute_with_failover`."""
    probe_map = {p.slot_id: p for p in (probes if probes is not None else probe_adapters())}

    def _runner(slot_id: str, checkpoint: dict) -> tuple[bool, str, float]:
        goal = str(checkpoint.get("goal", "")).strip()
        if slot_id == "local_zero_token":
            return _run_local_harness(goal)

        probe = probe_map.get(slot_id)
        if probe is None or not probe.ready:
            return False, f"adapter_not_ready:{slot_id}", 100.0

        spec = SLOT_BINDINGS.get(slot_id, {})
        if spec.get("cli") in ("env_only", "manifest_only"):
            return False, f"async_or_manual_slot:{slot_id}", 100.0

        if not live:
            return True, f"dry_run_verified:{slot_id}:{probe.binary}", 95.0

        cmd = spec["args"](goal, timeout_s)
        try:
            proc = subproc_fn(
                cmd,
                cwd=str(REPO_ROOT),
                capture_output=True,
                text=True,
                timeout=timeout_s + 10,
                check=False,
            )
            combined = f"{proc.stdout or ''}\n{proc.stderr or ''}".strip()
            if proc.returncode == 0 and combined and not is_quota_or_limit_error(combined):
                return True, combined[:400].replace("\n", " | "), 90.0
            if is_quota_or_limit_error(combined):
                return False, f"quota_or_429:{slot_id}:{combined[:160]}", 0.0
            return False, f"cli_rc_{proc.returncode}:{combined[:160]}", 50.0
        except subprocess.TimeoutExpired:
            return False, f"timeout_{timeout_s}s:{slot_id}", 60.0
        except Exception as exc:  # noqa: BLE001
            return False, f"exec_error:{slot_id}:{exc}", 50.0

    return _runner


def dispatch_with_adapters(
    conn: sqlite3.Connection,
    task_id: str,
    goal: str,
    required_cap: str = "code",
    *,
    live: bool = False,
    timeout_s: int = 60,
) -> dict:
    sm.init_swarm_schema(conn)
    sm.seed_swarm(conn)
    runner = build_cli_runner(live=live, timeout_s=timeout_s)
    result = sm.execute_with_failover(conn, task_id, goal, required_cap, runner)
    result["live"] = live
    result["probes"] = [asdict(p) for p in probe_adapters()]
    return result


def main() -> int:
    parser = argparse.ArgumentParser(description="BAD GYM Phase 3 Authorized Multi-CLI Adapter")
    parser.add_argument("--probe", action="store_true", help="Probe installed CLI adapters (no secrets read)")
    parser.add_argument("--dispatch", action="store_true", help="Dispatch goal across failover ledger")
    parser.add_argument("--goal", default="audit pass frame contrast", help="Task goal string")
    parser.add_argument("--cap", default="code", help="Required capability tag")
    parser.add_argument("--task-id", default="cli_dispatch_task", help="Checkpoint task ID")
    parser.add_argument("--live", action="store_true", help="Execute live local CLI instead of dry-run")
    parser.add_argument("--timeout", type=int, default=60, help="Per-CLI timeout in seconds")
    args = parser.parse_args()

    if args.probe or not args.dispatch:
        payload = {"adapters": [asdict(p) for p in probe_adapters()]}
        print(json.dumps(payload, indent=2))
        return 0

    sm.DB_PATH.parent.mkdir(parents=True, exist_ok=True)
    conn = sqlite3.connect(sm.DB_PATH)
    try:
        res = dispatch_with_adapters(
            conn,
            args.task_id,
            args.goal,
            args.cap,
            live=args.live,
            timeout_s=args.timeout,
        )
        print(json.dumps(res, indent=2))
        return 0 if res.get("ok") else 1
    finally:
        conn.close()


if __name__ == "__main__":
    raise SystemExit(main())
