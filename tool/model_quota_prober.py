#!/usr/bin/env python3
"""Live Multi-Model Quota, Latency & Vision Prober (`OpenCode Free`, `Codex`,
`OpenRouter`, `NVIDIA NIM`, `Claude`, `Gemini`, `0-Tok Local`).

Stores non-secret availability, latency, vision support, and quota/rate-limit
state inside `.antigem/repo_knowledge.db` (`model_quota_ledger` table).
Never prints, logs, or persists API keys or session cookies.
"""
from __future__ import annotations

import argparse
import json
import os
import shutil
import sqlite3
import subprocess
import time
from pathlib import Path
from typing import Any

REPO_ROOT = Path(__file__).resolve().parent.parent
DB_PATH = REPO_ROOT / ".antigem" / "repo_knowledge.db"

MODEL_CATALOG: list[dict[str, Any]] = [
    {"key": "nemotron-lightning", "provider": "opencode_free", "model_id": "opencode/nemotron-3.5-lightning-free", "runner": "opencode", "free": True, "vision": False, "role": "planner"},
    {"key": "nemotron-super-vl", "provider": "opencode_free", "model_id": "opencode/nemotron-3.5-super-vl-free", "runner": "opencode", "free": True, "vision": False, "role": "computer_use"},
    {"key": "deepseek-flash", "provider": "opencode_free", "model_id": "opencode/deepseek-v4.1-flash-free", "runner": "opencode", "free": True, "vision": False, "role": "slider_lab"},
    {"key": "muse-ember", "provider": "opencode_free", "model_id": "opencode/muse-ember-1.1-free", "runner": "opencode", "free": True, "vision": False, "role": "ux_layout"},
    {"key": "mimo-flash", "provider": "opencode_free", "model_id": "opencode/mimo-v2.6-flash-free", "runner": "opencode", "free": True, "vision": False, "role": "research"},
    {"key": "hy4-flash", "provider": "opencode_free", "model_id": "opencode/hy4-flash-free", "runner": "opencode", "free": True, "vision": False, "role": "fast_code"},
    {"key": "crux-alpha", "provider": "opencode_free", "model_id": "opencode/crux-alpha-free", "runner": "opencode", "free": True, "vision": False, "role": "critic"},
    {"key": "gpt-6-luna", "provider": "codex_cli", "model_id": "gpt-6-luna", "runner": "codex", "free": False, "vision": True, "role": "vision_director"},
    {"key": "gpt-6-astra-ultrafast", "provider": "codex_cli", "model_id": "gpt-6-astra-ultrafast", "runner": "codex", "free": False, "vision": True, "role": "fast_review"},
    {"key": "gemini-3.8-flash", "provider": "gemini_cli", "model_id": "google/gemini-3.8-flash", "runner": "opencode", "free": False, "vision": True, "role": "vision_alt"},
    {"key": "nvidia-nim-vlm", "provider": "nvidia_nim", "model_id": "nvidia/nemotron-nano-12b-v2-vl", "runner": "env_nvidia", "free": True, "vision": True, "role": "vision_nim"},
    {"key": "openrouter-free", "provider": "openrouter", "model_id": "openrouter/~deepseek/deepseek-flash-latest", "runner": "env_openrouter", "free": True, "vision": False, "role": "openrouter_pool"},
    {"key": "local-zero-token", "provider": "local", "model_id": "local-dart-coordinator", "runner": "local", "free": True, "vision": False, "role": "qa_guard"},
]


def ensure_quota_table(conn: sqlite3.Connection) -> None:
    conn.execute(
        """
        CREATE TABLE IF NOT EXISTS model_quota_ledger (
            model_key TEXT PRIMARY KEY,
            provider TEXT NOT NULL,
            model_id TEXT NOT NULL,
            free_tier INTEGER NOT NULL DEFAULT 1,
            vision_capable INTEGER NOT NULL DEFAULT 0,
            installed INTEGER NOT NULL DEFAULT 0,
            auth_ready INTEGER NOT NULL DEFAULT 0,
            quota_status TEXT NOT NULL DEFAULT 'unknown',
            remaining_pct INTEGER NOT NULL DEFAULT 100,
            latency_ms INTEGER NOT NULL DEFAULT 0,
            last_note TEXT NOT NULL DEFAULT '',
            updated_at REAL NOT NULL
        )
        """
    )


def _quick_status_for_spec(spec: dict[str, Any], opencode_models_cache: set[str]) -> dict[str, Any]:
    runner = spec["runner"]
    now = time.time()
    installed = False
    auth_ready = False
    quota_status = "unavailable"
    remaining_pct = 0
    note = ""

    if runner == "local":
        installed = True
        auth_ready = True
        quota_status = "unlimited_0tok"
        remaining_pct = 100
        note = "On-device deterministic engine always ready"
    elif runner == "opencode":
        installed = shutil.which("opencode") is not None
        in_list = (not opencode_models_cache) or (spec["model_id"] in opencode_models_cache)
        auth_ready = installed and in_list
        if auth_ready and spec["free"]:
            quota_status = "available_free"
            remaining_pct = 90
            note = "Free tier listed by OpenCode CLI"
        elif auth_ready:
            quota_status = "available_cli"
            remaining_pct = 75
            note = "Listed by OpenCode CLI (provider quota applies)"
        else:
            quota_status = "cli_missing_or_unlisted"
            note = "Install/configure opencode model"
    elif runner == "codex":
        installed = shutil.which("codex") is not None
        auth_ready = installed and (Path.home() / ".codex" / "auth.json").exists()
        quota_status = "available_pro_cli" if auth_ready else "auth_required"
        remaining_pct = 85 if auth_ready else 0
        note = "Codex CLI session detected" if auth_ready else "Codex auth.json not found"
    elif runner == "env_nvidia":
        has_key = bool(os.environ.get("NVIDIA_API_KEY", "").strip())
        installed = True
        auth_ready = has_key
        quota_status = "available_api" if has_key else "needs_NVIDIA_API_KEY"
        remaining_pct = 95 if has_key else 0
        note = "NVIDIA NIM API key present" if has_key else "Set NVIDIA_API_KEY for direct Nemotron VLM"
    elif runner == "env_openrouter":
        has_key = bool(os.environ.get("OPENROUTER_API_KEY", "").strip())
        installed = shutil.which("opencode") is not None or has_key
        auth_ready = has_key
        quota_status = "available_api" if has_key else "needs_OPENROUTER_API_KEY"
        remaining_pct = 90 if has_key else 0
        note = "OPENROUTER_API_KEY present" if has_key else "Set OPENROUTER_API_KEY to unlock OpenRouter free pool"

    return {
        "model_key": spec["key"],
        "provider": spec["provider"],
        "model_id": spec["model_id"],
        "role": spec["role"],
        "free_tier": int(bool(spec["free"])),
        "vision_capable": int(bool(spec["vision"])),
        "installed": int(installed),
        "auth_ready": int(auth_ready),
        "quota_status": quota_status,
        "remaining_pct": remaining_pct,
        "latency_ms": 0,
        "last_note": note,
        "updated_at": now,
    }


def _live_probe_one(row: dict[str, Any], timeout: int = 20) -> dict[str, Any]:
    if not row["auth_ready"] or row["model_key"] in ("nvidia-nim-vlm", "openrouter-free"):
        return row
    if row["provider"] == "local":
        row["latency_ms"] = 1
        row["quota_status"] = "unlimited_0tok"
        row["remaining_pct"] = 100
        return row

    t0 = time.monotonic()
    cmd: list[str]
    if row["provider"] == "codex_cli":
        cmd = ["codex", "exec", "--skip-git-repo-check", "-C", str(REPO_ROOT), "-m", row["model_id"], "-s", "read-only", "-c", 'approval_policy="never"', "-"]
        inp = '{"ok":true}'
    else:
        cmd = ["opencode", "run", "-m", row["model_id"], "--", "Reply strictly with {\"ok\":true}"]
        inp = None
    try:
        proc = subprocess.run(cmd, input=inp, capture_output=True, text=True, timeout=timeout)
        dt_ms = int((time.monotonic() - t0) * 1000)
        out = ((proc.stdout or "") + "\n" + (proc.stderr or "")).lower()
        row["latency_ms"] = dt_ms
        if "quota" in out or "429" in out or "rate limit" in out or "resource_exhausted" in out:
            row["quota_status"] = "rate_limited"
            row["remaining_pct"] = 5
            row["last_note"] = "Quota / 429 limit hit during live probe"
        elif proc.returncode == 0 and "ok" in out:
            row["quota_status"] = "live_verified"
            row["remaining_pct"] = 95 if row["free_tier"] else 85
            row["last_note"] = f"Live probe OK in {dt_ms}ms"
        else:
            row["quota_status"] = "probe_warn"
            row["remaining_pct"] = 30
            row["last_note"] = f"Exit {proc.returncode}"
    except subprocess.TimeoutExpired:
        row["latency_ms"] = timeout * 1000
        row["quota_status"] = "timeout"
        row["remaining_pct"] = 40
        row["last_note"] = "Timed out"
    except Exception as exc:
        row["quota_status"] = "probe_err"
        row["last_note"] = str(exc)[:120]
    row["updated_at"] = time.time()
    return row


def probe_all_models(*, live_keys: list[str] | None = None, timeout: int = 20) -> dict[str, Any]:
    """Refreshes SQLite `model_quota_ledger` across all catalog models."""
    oc_set: set[str] = set()
    if shutil.which("opencode"):
        try:
            proc = subprocess.run(["opencode", "models"], capture_output=True, text=True, timeout=8)
            if proc.returncode == 0:
                oc_set = {ln.strip() for ln in (proc.stdout or "").splitlines() if "/" in ln}
        except Exception:
            pass

    rows: list[dict[str, Any]] = []
    live_set = set(live_keys or [])
    for spec in MODEL_CATALOG:
        row = _quick_status_for_spec(spec, oc_set)
        if spec["key"] in live_set:
            row = _live_probe_one(row, timeout=timeout)
        rows.append(row)

    DB_PATH.parent.mkdir(parents=True, exist_ok=True)
    with sqlite3.connect(DB_PATH) as conn:
        ensure_quota_table(conn)
        for r in rows:
            conn.execute(
                """
                INSERT INTO model_quota_ledger
                (model_key, provider, model_id, free_tier, vision_capable, installed, auth_ready, quota_status, remaining_pct, latency_ms, last_note, updated_at)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                ON CONFLICT(model_key) DO UPDATE SET
                    provider=excluded.provider,
                    model_id=excluded.model_id,
                    free_tier=excluded.free_tier,
                    vision_capable=excluded.vision_capable,
                    installed=excluded.installed,
                    auth_ready=excluded.auth_ready,
                    quota_status=excluded.quota_status,
                    remaining_pct=excluded.remaining_pct,
                    latency_ms=excluded.latency_ms,
                    last_note=excluded.last_note,
                    updated_at=excluded.updated_at
                """,
                (
                    r["model_key"], r["provider"], r["model_id"], r["free_tier"],
                    r["vision_capable"], r["installed"], r["auth_ready"],
                    r["quota_status"], r["remaining_pct"], r["latency_ms"],
                    r["last_note"], r["updated_at"],
                ),
            )
        conn.commit()
    ready_count = sum(1 for r in rows if r["auth_ready"])
    free_ready = [r["model_key"] for r in rows if r["auth_ready"] and r["free_tier"]]
    return {
        "ok": True,
        "totalModels": len(rows),
        "readyModels": ready_count,
        "freeReady": free_ready,
        "models": rows,
    }


def get_cached_quota() -> dict[str, Any]:
    if not DB_PATH.exists():
        return probe_all_models()
    with sqlite3.connect(DB_PATH) as conn:
        ensure_quota_table(conn)
        conn.row_factory = sqlite3.Row
        rows = [dict(r) for r in conn.execute("SELECT * FROM model_quota_ledger ORDER BY auth_ready DESC, remaining_pct DESC").fetchall()]
    if not rows:
        return probe_all_models()
    return {
        "ok": True,
        "totalModels": len(rows),
        "readyModels": sum(1 for r in rows if r["auth_ready"]),
        "freeReady": [r["model_key"] for r in rows if r["auth_ready"] and r["free_tier"]],
        "models": rows,
    }


def main() -> int:
    ap = argparse.ArgumentParser(description="Probe & cache multi-model quota and health in SQLite")
    ap.add_argument("--live", nargs="*", default=[], help="Model keys to actively probe with a short prompt")
    args = ap.parse_args()
    res = probe_all_models(live_keys=args.live or None)
    print(json.dumps(res, indent=2))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
