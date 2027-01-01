#!/usr/bin/env python3
"""Unlimited Quota-Aware Multi-Model Orchestrator with Cooldown Guard & Full Git Diff Ledger.

Runs independent tasks across healthy AI models (`codex:gpt-6-luna`,
`codex:gpt-6-astra-fast`, OpenRouter, and non-cooled OpenCode fallbacks), detects
provider quota limits immediately and places exhausted free providers on cooldown so
no empty zombie sessions spawn, removes artificial timeout/400-char output caps, writes
complete untruncated reports under `docs/swarm_reports/`, and records exact git file
changes (`who`, `when`, `why`, `which files`, `diffStat`) in `docs/MODEL_SWARM_CHECKPOINT.json`.
"""
from __future__ import annotations

import argparse
import concurrent.futures
import json
import os
import shutil
import subprocess
import sys
import threading
import time
from pathlib import Path
from typing import Any

TOOL_DIR = Path(__file__).resolve().parent
if str(TOOL_DIR) not in sys.path:
    sys.path.insert(0, str(TOOL_DIR))

import pluggable_vision_agent as pva  # noqa: E402

REPO_ROOT = TOOL_DIR.parent
CHECKPOINT_PATH = REPO_ROOT / "docs" / "MODEL_SWARM_CHECKPOINT.json"
REPORTS_DIR = REPO_ROOT / "docs" / "swarm_reports"
DEFAULT_COOLDOWN_SEC = 6 * 3600

# Codex (GPT-6 Luna / Astra Fast) primary — exhausted OpenCode free models only tried if NOT in cooldown.
DEFAULT_SWARM_CHAIN = [
    "gpt-6-luna",
    "gpt-6-astra-fast",
    "deepseek-flash",
    "nemotron-lightning",
    "muse-ember",
    "hy4-flash-free",
]

_QUOTA_MARKERS = (
    "429",
    "quota",
    "usage limit reached",
    "free-limit",
    "connect a provider",
    "subscribe to opencode go",
    "rate limit",
    "resource_exhausted",
    "insufficient",
    "credit",
)

_STATE_LOCK = threading.Lock()


def _load_checkpoint() -> dict[str, Any]:
    if CHECKPOINT_PATH.exists():
        try:
            data = json.loads(CHECKPOINT_PATH.read_text(encoding="utf-8"))
            if isinstance(data, dict):
                data.setdefault("providerCooldowns", {})
                data.setdefault("auditLedger", [])
                data.setdefault("dialogue", [])
                data.setdefault("tasks", {})
                return data
        except Exception:
            pass
    return {
        "version": 2,
        "runs": [],
        "providerCooldowns": {},
        "auditLedger": [],
        "dialogue": [],
        "tasks": {},
    }


def _save_checkpoint(state: dict[str, Any]) -> None:
    state["version"] = 2
    state["updatedAt"] = time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime())
    CHECKPOINT_PATH.parent.mkdir(parents=True, exist_ok=True)
    CHECKPOINT_PATH.write_text(json.dumps(state, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")


def _cooldown_key(runner: str, model_key: str) -> str:
    return "opencode:free-tier" if runner == "opencode" else f"{runner}:{model_key}"


def _is_in_cooldown(state: dict[str, Any], runner: str, model_key: str) -> tuple[bool, str]:
    now = time.time()
    cooldowns = state.get("providerCooldowns") or {}
    for key in (_cooldown_key(runner, model_key), f"{runner}:{model_key}"):
        entry = cooldowns.get(key)
        if isinstance(entry, dict) and float(entry.get("untilEpoch") or 0) > now:
            return True, str(entry.get("reason") or "provider cooldown")
    return False, ""


def _mark_cooldown(state: dict[str, Any], runner: str, model_key: str, reason: str, *, duration_sec: int = DEFAULT_COOLDOWN_SEC) -> None:
    until = time.time() + max(60, duration_sec)
    key = _cooldown_key(runner, model_key)
    state.setdefault("providerCooldowns", {})[key] = {
        "untilEpoch": until,
        "untilUtc": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime(until)),
        "lastModelKey": model_key,
        "reason": reason.splitlines()[0][:240] if reason else "quota exhausted",
    }


def _git_status_map() -> dict[str, str]:
    try:
        proc = subprocess.run(
            ["git", "status", "--porcelain"],
            cwd=str(REPO_ROOT),
            capture_output=True,
            text=True,
            timeout=10,
        )
        mapping: dict[str, str] = {}
        for line in (proc.stdout or "").splitlines():
            if len(line) >= 4:
                path = line[3:].strip()
                mapping[path] = line[:2]
        return mapping
    except Exception:
        return {}


def _git_diff_stat(files: list[str]) -> str:
    if not files:
        return ""
    try:
        proc = subprocess.run(
            ["git", "diff", "--stat", "--", *files[:30]],
            cwd=str(REPO_ROOT),
            capture_output=True,
            text=True,
            timeout=10,
        )
        return (proc.stdout or "").strip()
    except Exception:
        return ""


def _invoke_text_model(
    model_key: str,
    prompt: str,
    *,
    timeout: int = 0,
    allow_write: bool = False,
) -> dict[str, Any]:
    resolved_key, spec = pva.resolve_model_spec(model_key)
    runner = spec["runner"]
    model_id = spec["model_id"]
    effective_timeout = None if timeout <= 0 else timeout
    t0 = time.monotonic()

    if runner == "openrouter":
        ok_or, used_or, raw_or = pva.openrouter_chat_completion(
            model_id=model_id,
            prompt=prompt,
            timeout=effective_timeout or 300,
        )
        return {
            "ok": ok_or,
            "runner": runner,
            "modelKey": resolved_key,
            "modelId": used_or,
            "elapsedSec": round(time.monotonic() - t0, 2),
            "output": raw_or,
            "quotaHit": (not ok_or) and any(m in raw_or.lower() for m in _QUOTA_MARKERS),
        }

    if runner == "codex":
        codex_bin = shutil.which("codex")
        if not codex_bin:
            return {
                "ok": False,
                "runner": runner,
                "modelKey": resolved_key,
                "modelId": f"codex:{model_id}",
                "elapsedSec": 0.0,
                "output": "codex missing",
                "quotaHit": False,
            }
        sandbox_mode = "workspace-write" if allow_write else "read-only"
        cmd = [
            codex_bin,
            "exec",
            "--skip-git-repo-check",
            "-C",
            str(REPO_ROOT),
            "-m",
            model_id,
            "-s",
            sandbox_mode,
            "-c",
            'approval_policy="never"',
            "-",
        ]
        try:
            proc = subprocess.run(
                cmd,
                input=prompt,
                capture_output=True,
                text=True,
                timeout=effective_timeout,
            )
            out = (proc.stdout or "").strip() or (proc.stderr or "").strip()
            hit_q = any(m in out.lower() for m in _QUOTA_MARKERS) and proc.returncode != 0
            return {
                "ok": proc.returncode == 0 and bool(out) and not hit_q,
                "runner": runner,
                "modelKey": resolved_key,
                "modelId": f"codex:{model_id}",
                "elapsedSec": round(time.monotonic() - t0, 2),
                "output": out,
                "quotaHit": hit_q,
            }
        except Exception as exc:
            msg = str(exc)
            return {
                "ok": False,
                "runner": runner,
                "modelKey": resolved_key,
                "modelId": f"codex:{model_id}",
                "elapsedSec": round(time.monotonic() - t0, 2),
                "output": msg,
                "quotaHit": any(m in msg.lower() for m in _QUOTA_MARKERS),
            }

    oc_bin = shutil.which("opencode")
    if not oc_bin:
        return {
            "ok": False,
            "runner": runner,
            "modelKey": resolved_key,
            "modelId": f"opencode:{model_id}",
            "elapsedSec": 0.0,
            "output": "opencode missing",
            "quotaHit": False,
        }
    cmd = [oc_bin, "run", "-m", model_id, "--", prompt]
    try:
        proc = subprocess.run(
            cmd,
            cwd=str(REPO_ROOT),
            stdin=subprocess.DEVNULL,
            capture_output=True,
            text=True,
            timeout=effective_timeout,
        )
        out = (proc.stdout or "").strip() or (proc.stderr or "").strip()
        hit_q = any(m in out.lower() for m in _QUOTA_MARKERS)
        return {
            "ok": proc.returncode == 0 and bool(out) and not hit_q,
            "runner": runner,
            "modelKey": resolved_key,
            "modelId": f"opencode:{model_id}",
            "elapsedSec": round(time.monotonic() - t0, 2),
            "output": out,
            "quotaHit": hit_q,
        }
    except Exception as exc:
        msg = str(exc)
        return {
            "ok": False,
            "runner": runner,
            "modelKey": resolved_key,
            "modelId": f"opencode:{model_id}",
            "elapsedSec": round(time.monotonic() - t0, 2),
            "output": msg,
            "quotaHit": any(m in msg.lower() for m in _QUOTA_MARKERS),
        }


def _write_task_report(record: dict[str, Any], why: str) -> str:
    REPORTS_DIR.mkdir(parents=True, exist_ok=True)
    report_path = REPORTS_DIR / f"{record['taskId']}_latest.md"
    files = record.get("changedFiles") or []
    lines = [
        f"# Swarm Task Report: `{record['taskId']}`",
        "",
        f"- **Model:** `{record.get('modelUsed')}`",
        f"- **When:** `{record.get('finishedAt')}` (`{record.get('elapsedSec')}s`)",
        f"- **Mode:** `{'workspace-write' if record.get('allowWrite') else 'read-only'}`",
        f"- **Purpose / Why:** {why}",
        f"- **Changed Files ({len(files)}):** {', '.join(files) if files else 'None (analysis/review only)'}",
        "",
    ]
    if record.get("diffStat"):
        lines += ["## Git Diff Stat", "```", str(record["diffStat"]), "```", ""]
    lines += ["## Full Output", "", str(record.get("output") or ""), ""]
    report_path.write_text("\n".join(lines), encoding="utf-8")
    try:
        return str(report_path.relative_to(REPO_ROOT))
    except ValueError:
        return str(report_path)


def run_resumable_task(
    task_id: str,
    prompt: str,
    *,
    fallback_chain: list[str] | None = None,
    timeout: int = 0,
    allow_write: bool = False,
    why: str = "",
) -> dict[str, Any]:
    """Runs an unlimited task cleanly, skips cooled-down free models, and logs file diffs."""
    with _STATE_LOCK:
        state = _load_checkpoint()
        existing = (state.get("tasks") or {}).get(task_id) or {}
        if existing.get("status") == "completed" and existing.get("output"):
            return {"ok": True, "resumedFromCache": True, **existing}
        partial = str(existing.get("partialOutput") or "").strip()
        tried = list(existing.get("failedModels") or [])

    base_chain = list(fallback_chain or DEFAULT_SWARM_CHAIN)
    chain = [m for m in base_chain if m not in tried] or list(base_chain)
    effective_prompt = (
        prompt
        if not partial
        else f"{prompt}\n\nPrevious partial progress extracted before handoff:\n{partial}\nContinue completely from here."
    )

    for mk in chain:
        resolved_key, spec = pva.resolve_model_spec(mk)
        runner = spec["runner"]
        with _STATE_LOCK:
            state = _load_checkpoint()
            cooled, reason = _is_in_cooldown(state, runner, resolved_key)
        if cooled:
            with _STATE_LOCK:
                state = _load_checkpoint()
                state.setdefault("dialogue", []).append({
                    "ts": time.strftime("%H:%M:%S"),
                    "taskId": task_id,
                    "model": resolved_key,
                    "ok": False,
                    "skippedCooldown": True,
                    "summary": f"Skipped cooled-down {runner}: {reason}",
                })
                state["dialogue"] = state["dialogue"][-60:]
                _save_checkpoint(state)
            continue

        started_utc = time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime())
        before_status = _git_status_map()
        res = _invoke_text_model(mk, effective_prompt, timeout=timeout, allow_write=allow_write)
        after_status = _git_status_map()
        changed_files = sorted(
            f for f, st in after_status.items() if before_status.get(f) != st
        )
        diff_stat = _git_diff_stat(changed_files)
        finished_utc = time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime())

        with _STATE_LOCK:
            state = _load_checkpoint()
            state.setdefault("dialogue", []).append({
                "ts": time.strftime("%H:%M:%S"),
                "taskId": task_id,
                "model": res["modelKey"],
                "modelId": res["modelId"],
                "ok": res["ok"],
                "elapsedSec": res["elapsedSec"],
                "changedFiles": changed_files,
                "summary": (res["output"] or "").splitlines()[0][:240] if res.get("output") else "no output",
            })
            state["dialogue"] = state["dialogue"][-60:]

            if res["ok"]:
                record = {
                    "taskId": task_id,
                    "status": "completed",
                    "modelUsed": res["modelId"],
                    "why": why or prompt.splitlines()[0][:180],
                    "startedAt": started_utc,
                    "finishedAt": finished_utc,
                    "elapsedSec": res["elapsedSec"],
                    "allowWrite": allow_write,
                    "changedFiles": changed_files,
                    "diffStat": diff_stat,
                    "failedModels": tried,
                    "output": res["output"],
                }
                record["reportPath"] = _write_task_report(record, record["why"])
                state.setdefault("tasks", {})[task_id] = record
                state.setdefault("auditLedger", []).append({
                    "when": finished_utc,
                    "who": res["modelId"],
                    "taskId": task_id,
                    "why": record["why"],
                    "changedFiles": changed_files,
                    "diffStat": diff_stat,
                    "elapsedSec": res["elapsedSec"],
                    "reportPath": record["reportPath"],
                })
                state["auditLedger"] = state["auditLedger"][-80:]
                _save_checkpoint(state)
                return {"ok": True, **record}

            if res.get("quotaHit"):
                _mark_cooldown(state, runner, resolved_key, str(res.get("output") or ""))

            tried.append(mk)
            if res.get("output"):
                partial = (partial + "\n" + str(res["output"])).strip()
            state.setdefault("tasks", {})[task_id] = {
                "taskId": task_id,
                "status": "quota_handoff" if res.get("quotaHit") else "error_handoff",
                "failedModels": tried,
                "partialOutput": partial,
                "lastError": str(res.get("output") or ""),
            }
            _save_checkpoint(state)

    return {"ok": False, "taskId": task_id, "failedModels": tried, "partialOutput": partial}


def run_parallel_swarm(
    assignments: list[dict[str, Any]],
    *,
    force_fresh: bool = True,
    timeout: int = 0,
    allow_write: bool = False,
) -> dict[str, Any]:
    """Dispatches independent model assignments concurrently without word/timeout caps."""
    if force_fresh:
        with _STATE_LOCK:
            state = _load_checkpoint()
            for a in assignments:
                state.get("tasks", {}).pop(str(a["id"]), None)
            _save_checkpoint(state)

    results: list[dict[str, Any]] = []
    # Note: run sequential if allow_write is true to avoid file/git collision, parallel for reviews.
    max_workers = 1 if allow_write else min(4, max(1, len(assignments)))
    with concurrent.futures.ThreadPoolExecutor(max_workers=max_workers) as ex:
        fut_map = {
            ex.submit(
                run_resumable_task,
                str(a["id"]),
                str(a["prompt"]),
                fallback_chain=a.get("chain"),
                timeout=timeout,
                allow_write=bool(a.get("allowWrite", allow_write)),
                why=str(a.get("why") or ""),
            ): str(a["id"])
            for a in assignments
        }
        for fut in concurrent.futures.as_completed(fut_map):
            results.append(fut.result())

    results.sort(key=lambda r: str(r.get("taskId") or ""))
    return {
        "ok": any(r.get("ok") for r in results),
        "total": len(results),
        "succeeded": sum(1 for r in results if r.get("ok")),
        "checkpointPath": str(CHECKPOINT_PATH),
        "reportsDir": str(REPORTS_DIR),
        "results": results,
    }


def main() -> int:
    ap = argparse.ArgumentParser(description="Unlimited Quota-Aware Multi-Model Swarm with Git Audit Ledger")
    ap.add_argument("--audit-swarm", action="store_true", help="Run Codex-primary parallel Alpha/Beta audit (unlimited output & timeout)")
    ap.add_argument("--timeout", type=int, default=0, help="Seconds per attempt (0 = unlimited, no forced cutoff)")
    ap.add_argument("--write", action="store_true", help="Allow Codex workspace-write mode and track git diff per task")
    ap.add_argument("--reset-cooldown", action="store_true", help="Clear provider cooldowns before running")
    args = ap.parse_args()

    if args.reset_cooldown:
        with _STATE_LOCK:
            st = _load_checkpoint()
            st["providerCooldowns"] = {}
            _save_checkpoint(st)

    if args.audit_swarm:
        tasks = [
            {
                "id": "stage5_typography_check",
                "why": "Verify Stage 1-4 + 320dp KPI header/PayKPI/UpdatesBell spacing fixes in b313",
                "chain": ["gpt-6-luna", "gpt-6-astra-fast", "deepseek-flash", "nemotron-lightning"],
                "prompt": (
                    "Audit BAD GYM b313 UI responsiveness and typography completeness with FULL detail "
                    "(no artificial word limit). Inspect lib/widgets/dashboard_primitives.dart and "
                    "lib/widgets/member_pass_widgets.dart, verify 320dp/360dp/390dp bounds at textScaler 1.25-1.35x "
                    "including PayKPI value+Due, metric header labels, UpdatesBell vs MemberPassHeaderPill clearance, "
                    "and PromoGfx containment. Cite exact file paths, line numbers, symbols, and pass/fail findings."
                ),
            },
            {
                "id": "stage5_security_gate",
                "why": "Verify b313 kIsUserEdition, loopback/token bridges, and SafeBoundsGuard enforcement",
                "chain": ["gpt-6-astra-fast", "gpt-6-luna", "nemotron-lightning", "hy4-flash-free"],
                "prompt": (
                    "Audit BAD GYM b313 security posture with FULL technical evidence (no artificial word limit). "
                    "Verify kIsUserEdition gating :8766, :8765 loopback+Bearer token enforcement, and A2UI "
                    "SafeBoundsGuard clamp behavior. Cite exact files, line numbers, conditions, and concrete pass/fail checks."
                ),
            },
            {
                "id": "stage5_motion_and_a11y",
                "why": "Verify Stage 1-4 zero-occlusion artboard, slim 5-Layer Explorer, and release A11y polish",
                "chain": ["gpt-6-luna", "gpt-6-astra-fast", "muse-ember", "crux-alpha-free"],
                "prompt": (
                    "Review BAD GYM Studio b313 Stage 1-5 (`LayerExplorerOverlay` slim mode, `StudioZoomCanvas` "
                    "auto-fit artboard, `DebugAnimType.blurRise`, `alpha_beta_release_gate_test.dart`). Provide a complete "
                    "Alpha/Beta verification breakdown with exact line references, hit targets, reduced-motion checks, "
                    "and any remaining Beta risks."
                ),
            },
        ]
        res = run_parallel_swarm(tasks, force_fresh=True, timeout=args.timeout, allow_write=args.write)
        print(json.dumps(res, indent=2, ensure_ascii=False))
        return 0
    ap.print_help()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
