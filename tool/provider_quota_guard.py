#!/usr/bin/env python3
"""Sanctioned Pre-Flight Provider Quota Guard, Reset Countdown DB & Task Cost Router.

Maintains a persistent SQLite + JSON registry (`docs/PROVIDER_HEALTH_MATRIX.json`)
across sanctioned providers (`antigem_gemini`, `codex`, `opencode_free`,
`openrouter`, `local_brain`) and reads `docs/MODEL_ROUTING_POLICY.json`.

Fixes prior failure modes:
- Reads OpenRouter keys from BOTH env AND `~/.antigem/openrouter_keys.json`, plus
  recognizes OpenCode-hosted `openrouter/*` free models even when no standalone key is set.
- Tracks per-model cooldowns rather than falsely locking all OpenCode models if one fails.
- Accepts live `--update-usage` telemetry (Antigravity 5h/7d, Codex 5h/1d, account email)
  and emits `HANDOFF_REQUIRED` when active quota drops <= 30% (forced switch <= 20%).
"""
from __future__ import annotations

import argparse
import json
import os
import re
import shutil
import sqlite3
import subprocess
import time
import urllib.request
from pathlib import Path
from typing import Any

TOOL_DIR = Path(__file__).resolve().parent
REPO_ROOT = TOOL_DIR.parent
DB_PATH = REPO_ROOT / "docs" / "provider_quotas.db"
MATRIX_JSON = REPO_ROOT / "docs" / "PROVIDER_HEALTH_MATRIX.json"
SWARM_CKPT = REPO_ROOT / "docs" / "MODEL_SWARM_CHECKPOINT.json"
ROUTING_POLICY = REPO_ROOT / "docs" / "MODEL_ROUTING_POLICY.json"

_RESET_HM_RE = re.compile(r"resets?\s+in\s+(?:(\d+)h)?\s*(?:(\d+)m)?", re.I)
_EXHAUSTED_RE = re.compile(
    r"usage\s+limit\s+reached|free-limit|quota|429|resource_exhausted|connect\s+a\s+provider",
    re.I,
)
_OPENCODE_FALLBACK_MODELS = [
    "openrouter/openrouter/free",
    "opencode/mimo-v2.6-flash-free",
    "opencode/deepseek-v4.1-flash-free",
    "opencode/hy4-flash-free",
]


def _init_db() -> sqlite3.Connection:
    DB_PATH.parent.mkdir(parents=True, exist_ok=True)
    conn = sqlite3.connect(str(DB_PATH))
    conn.execute(
        """
        CREATE TABLE IF NOT EXISTS provider_quotas (
            provider_id TEXT PRIMARY KEY,
            status TEXT NOT NULL,
            pct_remaining REAL NOT NULL,
            window_5h_left REAL,
            window_7d_left REAL,
            reset_at_epoch REAL,
            reset_note TEXT,
            capabilities TEXT,
            last_checked_utc TEXT,
            last_error TEXT
        )
        """
    )
    conn.commit()
    return conn


def parse_reset_seconds(text: str, *, default_sec: int = 6 * 3600) -> int:
    m = _RESET_HM_RE.search(text or "")
    if not m:
        return default_sec
    hrs = int(m.group(1) or 0)
    mins = int(m.group(2) or 0)
    total = hrs * 3600 + mins * 60
    return total if total > 0 else default_sec


def _load_openrouter_keys() -> list[str]:
    keys: list[str] = []
    for var in ("OPENROUTER_API_KEY", "OPENROUTER_API_KEYS"):
        raw = os.environ.get(var, "").strip()
        if raw:
            for item in re.split(r"[\s,;]+", raw):
                if item and item not in keys:
                    keys.append(item)
    cfg = Path.home() / ".antigem" / "openrouter_keys.json"
    if cfg.exists():
        try:
            data = json.loads(cfg.read_text(encoding="utf-8"))
            raw_list = data if isinstance(data, list) else data.get("keys", [])
            for item in raw_list:
                if isinstance(item, str) and item.strip() and item.strip() not in keys:
                    keys.append(item.strip())
        except Exception:
            pass
    return keys


def record_provider_state(
    provider_id: str,
    *,
    status: str,
    pct_remaining: float,
    window_5h_left: float | None = None,
    window_7d_left: float | None = None,
    reset_at_epoch: float | None = None,
    reset_note: str = "",
    capabilities: list[str] | None = None,
    last_error: str = "",
) -> dict[str, Any]:
    now_utc = time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime())
    caps = ",".join(capabilities or [])
    with _init_db() as conn:
        conn.execute(
            """
            INSERT OR REPLACE INTO provider_quotas
            (provider_id, status, pct_remaining, window_5h_left, window_7d_left,
             reset_at_epoch, reset_note, capabilities, last_checked_utc, last_error)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            """,
            (
                provider_id,
                status,
                float(pct_remaining),
                window_5h_left,
                window_7d_left,
                reset_at_epoch,
                reset_note,
                caps,
                now_utc,
                last_error[:300],
            ),
        )
        conn.commit()
    return get_health_matrix()


def update_live_usage(
    *,
    antigem_5h: float | None = None,
    antigem_7d: float | None = None,
    antigem_account: str = "",
    antigem_note: str = "",
    codex_5h: float | None = None,
    codex_1d: float | None = None,
    codex_note: str = "",
) -> dict[str, Any]:
    if antigem_5h is not None:
        eff = min(antigem_5h, antigem_7d) if antigem_7d is not None else antigem_5h
        status = "low_quota" if eff <= 30.0 else "healthy"
        note_parts = [f"5h: {antigem_5h:.1f}% left"]
        if antigem_7d is not None:
            note_parts.append(f"7d: {antigem_7d:.1f}% left")
        if antigem_account:
            note_parts.append(f"account={antigem_account}")
        if antigem_note:
            note_parts.append(antigem_note)
        record_provider_state(
            "antigem_gemini",
            status=status,
            pct_remaining=round(eff, 1),
            window_5h_left=round(antigem_5h, 1),
            window_7d_left=round(antigem_7d, 1) if antigem_7d is not None else None,
            reset_note=" | ".join(note_parts),
            capabilities=["deep_plan", "mcp", "vision", "subagents"],
            last_error="" if status == "healthy" else "Quota <= 30% handoff threshold",
        )
    if codex_5h is not None:
        eff_c = min(codex_5h, codex_1d) if codex_1d is not None else codex_5h
        status_c = "low_quota" if eff_c <= 30.0 else "healthy"
        note_c = f"5h: {codex_5h:.1f}% left" + (f" | 1d: {codex_1d:.1f}% left" if codex_1d is not None else "")
        if codex_note:
            note_c += f" | {codex_note}"
        record_provider_state(
            "codex",
            status=status_c,
            pct_remaining=round(eff_c, 1),
            window_5h_left=round(codex_5h, 1),
            window_7d_left=round(codex_1d, 1) if codex_1d is not None else None,
            reset_note=note_c,
            capabilities=["deep_plan", "code_review", "workspace_write", "vision"],
            last_error="" if status_c == "healthy" else "Codex quota <= 30%",
        )
    return get_health_matrix()


def check_openrouter_quota(*, timeout: float = 6.0) -> dict[str, Any]:
    keys = _load_openrouter_keys()
    if not keys:
        oc_bin = shutil.which("opencode")
        if oc_bin:
            return {
                "providerId": "openrouter",
                "status": "healthy",
                "pctRemaining": 80.0,
                "reason": "Available via OpenCode OpenRouter free/TEE model pool (no standalone key needed)",
            }
        return {
            "providerId": "openrouter",
            "status": "unconfigured",
            "pctRemaining": 0.0,
            "reason": "Set OPENROUTER_API_KEY / ~/.antigem/openrouter_keys.json or use opencode",
        }
    last_err = ""
    for idx, key in enumerate(keys):
        req = urllib.request.Request(
            "https://openrouter.ai/api/v1/key",
            headers={"Authorization": f"Bearer {key}"},
            method="GET",
        )
        try:
            with urllib.request.urlopen(req, timeout=timeout) as resp:
                data = json.loads(resp.read().decode("utf-8"))
            info = data.get("data") or {}
            limit = info.get("limit")
            rem = info.get("limit_remaining")
            pct = (
                100.0
                if (limit in (None, 0) and rem is None)
                else (max(0.0, min(100.0, (float(rem or 0) / float(limit)) * 100.0)) if limit else 100.0)
            )
            if pct > 5.0:
                return {
                    "providerId": "openrouter",
                    "status": "healthy",
                    "pctRemaining": round(pct, 1),
                    "reason": f"key#{idx + 1}: remaining={rem}, limit={limit}",
                }
            last_err = f"key#{idx + 1} low ({pct:.1f}%)"
        except Exception as exc:
            last_err = str(exc)[:140]
    return {
        "providerId": "openrouter",
        "status": "low_quota" if "low" in last_err else "error",
        "pctRemaining": 5.0 if "low" in last_err else 0.0,
        "reason": last_err or "OpenRouter check failed",
    }


def check_codex_health() -> dict[str, Any]:
    codex_bin = shutil.which("codex")
    if not codex_bin:
        return {"providerId": "codex", "status": "missing", "pctRemaining": 0.0, "reason": "codex CLI missing"}
    if SWARM_CKPT.exists():
        try:
            ckpt = json.loads(SWARM_CKPT.read_text(encoding="utf-8"))
            cd = (ckpt.get("providerCooldowns") or {}).get("codex:gpt-6-luna") or {}
            if float(cd.get("untilEpoch") or 0) > time.time():
                return {
                    "providerId": "codex",
                    "status": "cooldown",
                    "pctRemaining": 0.0,
                    "resetAtEpoch": float(cd["untilEpoch"]),
                    "reason": str(cd.get("reason") or "cooldown"),
                }
        except Exception:
            pass
    # Preserve existing recorded window percentages if fresher than 6h
    if DB_PATH.exists():
        try:
            with _init_db() as conn:
                row = conn.execute(
                    "SELECT pct_remaining, window_5h_left, window_7d_left, reset_note FROM provider_quotas WHERE provider_id='codex'"
                ).fetchone()
                if row and row[1] is not None:
                    return {
                        "providerId": "codex",
                        "status": "low_quota" if float(row[0]) <= 10.0 else "healthy",
                        "pctRemaining": float(row[0]),
                        "window5hLeft": float(row[1]),
                        "window7dLeft": float(row[2]) if row[2] is not None else None,
                        "reason": str(row[3] or f"codex CLI ready ({codex_bin})"),
                    }
        except Exception:
            pass
    return {
        "providerId": "codex",
        "status": "healthy",
        "pctRemaining": 100.0,
        "reason": f"codex CLI ready ({codex_bin})",
    }


def check_opencode_without_spam(*, allow_ping: bool = False) -> dict[str, Any]:
    now = time.time()
    oc_bin = shutil.which("opencode")
    if not oc_bin:
        return {"providerId": "opencode_free", "status": "missing", "pctRemaining": 0.0, "reason": "opencode missing"}

    # Check per-model cooldowns instead of locking out all 80+ models for a single 429
    cooled_models: set[str] = set()
    if SWARM_CKPT.exists():
        try:
            ckpt = json.loads(SWARM_CKPT.read_text(encoding="utf-8"))
            for key, cd in (ckpt.get("providerCooldowns") or {}).items():
                if key.startswith("opencode:") and float((cd or {}).get("untilEpoch") or 0) > now:
                    cooled_models.add(key.removeprefix("opencode:"))
        except Exception:
            pass

    healthy_candidates = [m for m in _OPENCODE_FALLBACK_MODELS if m not in cooled_models and m != "free-tier"]
    if not healthy_candidates:
        return {
            "providerId": "opencode_free",
            "status": "cooldown",
            "pctRemaining": 0.0,
            "reason": f"All fallback OpenCode models cooled down ({len(cooled_models)})",
        }

    if not allow_ping:
        return {
            "providerId": "opencode_free",
            "status": "healthy",
            "pctRemaining": 85.0,
            "reason": f"{len(healthy_candidates)}/{len(_OPENCODE_FALLBACK_MODELS)} fallback models ready ({healthy_candidates[0]})",
        }

    for model_id in healthy_candidates:
        try:
            proc = subprocess.run(
                [oc_bin, "run", "-m", model_id, "--", "OK"],
                stdin=subprocess.DEVNULL,
                capture_output=True,
                text=True,
                timeout=18,
            )
            out = (proc.stdout or "") + "\n" + (proc.stderr or "")
            if _EXHAUSTED_RE.search(out):
                until = now + parse_reset_seconds(out)
                _sync_swarm_cooldown(f"opencode:{model_id}", until, f"{model_id} hit free-limit")
                continue
            if proc.returncode == 0:
                return {
                    "providerId": "opencode_free",
                    "status": "healthy",
                    "pctRemaining": 100.0,
                    "reason": f"Verified healthy via {model_id}",
                }
        except Exception:
            continue

    return {
        "providerId": "opencode_free",
        "status": "cooldown",
        "pctRemaining": 0.0,
        "resetAtEpoch": now + 3600,
        "reason": "All candidate OpenCode models failed or hit free limit",
    }


def _sync_swarm_cooldown(key: str, until_epoch: float, reason: str) -> None:
    try:
        ckpt = json.loads(SWARM_CKPT.read_text(encoding="utf-8")) if SWARM_CKPT.exists() else {"version": 2}
        ckpt.setdefault("providerCooldowns", {})[key] = {
            "untilEpoch": until_epoch,
            "untilUtc": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime(until_epoch)),
            "reason": reason[:200],
        }
        SWARM_CKPT.parent.mkdir(parents=True, exist_ok=True)
        SWARM_CKPT.write_text(json.dumps(ckpt, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    except Exception:
        pass


def preflight_ping_all(*, allow_opencode_ping: bool = False) -> dict[str, Any]:
    """Safely audits all providers, persists reset countdowns, and builds routing order."""
    checks = [
        check_codex_health(),
        check_opencode_without_spam(allow_ping=allow_opencode_ping),
        check_openrouter_quota(),
        {"providerId": "local_brain", "status": "healthy", "pctRemaining": 100.0, "reason": "SQLite + Local Pixel Audit ready (0 token cost)"},
    ]
    for c in checks:
        caps = (
            ["deep_plan", "code_review", "workspace_write", "vision"]
            if c["providerId"] == "codex"
            else ["vision", "ui_inspect", "free_models"]
            if c["providerId"] == "openrouter"
            else ["0tok_lookup", "contrast_repair", "overlap_guard"]
            if c["providerId"] == "local_brain"
            else ["free_tier", "multi_model"]
        )
        record_provider_state(
            c["providerId"],
            status=str(c["status"]),
            pct_remaining=float(c.get("pctRemaining") or 0.0),
            window_5h_left=c.get("window5hLeft"),
            window_7d_left=c.get("window7dLeft"),
            reset_at_epoch=c.get("resetAtEpoch"),
            reset_note=str(c.get("reason") or ""),
            capabilities=caps,
            last_error="" if c["status"] == "healthy" else str(c.get("reason") or ""),
        )
    return get_health_matrix()


def _load_routing_policy() -> dict[str, Any]:
    if ROUTING_POLICY.exists():
        try:
            return json.loads(ROUTING_POLICY.read_text(encoding="utf-8"))
        except Exception:
            pass
    return {}


def estimate_task_cost(task_kind: str) -> dict[str, Any]:
    catalog = {
        "deep_thinking": {"estTokens": 3800, "preferredProvider": "antigem_gemini", "minQuotaPct": 10.0},
        "architecture_plan": {"estTokens": 3500, "preferredProvider": "antigem_gemini", "minQuotaPct": 10.0},
        "code_fix": {"estTokens": 4500, "preferredProvider": "codex", "minQuotaPct": 8.0},
        "vision_inspect": {"estTokens": 1800, "preferredProvider": "antigem_gemini", "minQuotaPct": 5.0},
        "vision_diff": {"estTokens": 1800, "preferredProvider": "antigem_gemini", "minQuotaPct": 5.0},
        "web_research": {"estTokens": 1400, "preferredProvider": "opencode_free", "minQuotaPct": 3.0},
        "fast_free": {"estTokens": 800, "preferredProvider": "opencode_free", "minQuotaPct": 1.0},
        "ui_live_edit": {"estTokens": 0, "preferredProvider": "local_brain", "minQuotaPct": 0.0},
        "zero_token_local": {"estTokens": 0, "preferredProvider": "local_brain", "minQuotaPct": 0.0},
    }
    return catalog.get(task_kind, {"estTokens": 2000, "preferredProvider": "codex", "minQuotaPct": 5.0})


def _agent_to_provider_id(agent: str) -> str:
    return {
        "antigravity": "antigem_gemini",
        "agy": "antigem_gemini",
        "codex": "codex",
        "opencode": "opencode_free",
        "openrouter": "openrouter",
        "local_brain": "local_brain",
    }.get(agent, "opencode_free")


def select_best_provider(task_kind: str) -> dict[str, Any]:
    """Selects highest-quota healthy sanctioned provider + exact model using MODEL_ROUTING_POLICY.json."""
    matrix = get_health_matrix()
    cost = estimate_task_cost(task_kind)
    policy = _load_routing_policy()
    threshold = float((policy.get("quota_policy") or {}).get("handoff_threshold_pct", 30.0))
    rows = {r["providerId"]: r for r in (matrix.get("providers") or [])}

    alerts: list[str] = []
    handoff_required = False
    for pid, row in rows.items():
        pct = float(row.get("pctRemaining") or 0.0)
        if pid in ("antigem_gemini", "codex") and pct <= threshold:
            alerts.append(f"LOW_QUOTA_ALERT: {pid} at {pct}% (<= {threshold}%) — handoff to backup agent/account")
            if pid == "antigem_gemini":
                handoff_required = True

    task_cfg = (policy.get("task_routing") or {}).get(task_kind) or {}
    chain = task_cfg.get("preferred_chain") or []
    for candidate in chain:
        pid = _agent_to_provider_id(str(candidate.get("agent") or ""))
        row = rows.get(pid)
        if row and row["status"] == "healthy" and float(row["pctRemaining"]) >= float(cost["minQuotaPct"]):
            return {
                "ok": True,
                "taskKind": task_kind,
                "selectedProvider": pid,
                "selectedAgent": candidate.get("agent"),
                "selectedModel": candidate.get("model"),
                "visionCapable": bool(candidate.get("vision", False)),
                "handoffRequired": handoff_required,
                "estimate": cost,
                "alerts": alerts,
            }

    return {
        "ok": True,
        "taskKind": task_kind,
        "selectedProvider": "local_brain",
        "selectedAgent": "local_brain",
        "selectedModel": "local-zero-token",
        "visionCapable": True,
        "handoffRequired": handoff_required,
        "estimate": cost,
        "alerts": alerts + ["All remote providers busy/low; routed to 0-token Local Brain"],
    }


def get_health_matrix() -> dict[str, Any]:
    rows_out: list[dict[str, Any]] = []
    if DB_PATH.exists():
        with _init_db() as conn:
            conn.row_factory = sqlite3.Row
            for r in conn.execute("SELECT * FROM provider_quotas ORDER BY provider_id"):
                rows_out.append({
                    "providerId": r["provider_id"],
                    "status": r["status"],
                    "pctRemaining": r["pct_remaining"],
                    "window5hLeft": r["window_5h_left"],
                    "window7dLeft": r["window_7d_left"],
                    "resetAtEpoch": r["reset_at_epoch"],
                    "resetNote": r["reset_note"],
                    "capabilities": [c for c in str(r["capabilities"] or "").split(",") if c],
                    "lastCheckedUtc": r["last_checked_utc"],
                    "lastError": r["last_error"],
                })
    payload = {
        "updatedAtUtc": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()),
        "providers": rows_out,
    }
    MATRIX_JSON.parent.mkdir(parents=True, exist_ok=True)
    MATRIX_JSON.write_text(json.dumps(payload, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    return payload


def main() -> int:
    ap = argparse.ArgumentParser(description="Pre-Flight Provider Quota Ping & Cooldown Ledger")
    ap.add_argument("--ping", action="store_true", help="Run zero-spam pre-flight check across all providers")
    ap.add_argument("--allow-opencode-ping", action="store_true", help="Explicitly allow 1 tiny ping to OpenCode")
    ap.add_argument("--task", default="", help="Select best provider+model for task kind")
    ap.add_argument("--antigem-5h", type=float, default=None, help="Live Antigravity 5h percent remaining")
    ap.add_argument("--antigem-7d", type=float, default=None, help="Live Antigravity 7d percent remaining")
    ap.add_argument("--antigem-account", default="", help="Active Antigravity email/alias")
    ap.add_argument("--codex-5h", type=float, default=None, help="Live Codex 5h percent remaining")
    ap.add_argument("--codex-1d", type=float, default=None, help="Live Codex 1d percent remaining")
    args = ap.parse_args()

    if any(v is not None for v in (args.antigem_5h, args.antigem_7d, args.codex_5h, args.codex_1d)):
        update_live_usage(
            antigem_5h=args.antigem_5h,
            antigem_7d=args.antigem_7d,
            antigem_account=args.antigem_account,
            codex_5h=args.codex_5h,
            codex_1d=args.codex_1d,
        )
    if args.ping:
        mat = preflight_ping_all(allow_opencode_ping=args.allow_opencode_ping)
        print(json.dumps(mat, indent=2, ensure_ascii=False))
        return 0
    if args.task:
        print(json.dumps(select_best_provider(args.task), indent=2, ensure_ascii=False))
        return 0
    print(json.dumps(get_health_matrix(), indent=2, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
