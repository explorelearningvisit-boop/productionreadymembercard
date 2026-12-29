#!/usr/bin/env python3
"""Secret-free Private GitHub Gist telemetry publisher for Mobile HUD worldwide sync."""

from __future__ import annotations

import argparse
import fcntl
import json
import os
import re
import shutil
import subprocess
import sys
import time
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
STATE_DIR = ROOT / ".workstation"
LOGS_DIR = STATE_DIR / "logs"
GIST_ID_FILE = Path.home() / ".config" / "badgym-workstation" / "telemetry_gist_id"
GIST_FILENAME = "badgym-workstation-telemetry.json"

sys.path.insert(0, str(Path(__file__).resolve().parent))
import quota_ledger  # noqa: E402

SECRET_PATTERNS = [
    re.compile(r"gh[opusr]_[A-Za-z0-9_]{12,}"),
    re.compile(r"github_pat_[A-Za-z0-9_]{16,}"),
    re.compile(r"(?<![A-Za-z0-9])sk-[A-Za-z0-9\-_]{16,}"),
    re.compile(r"tskey-[A-Za-z0-9\-_]{12,}"),
    re.compile(r"(?i)(authorization:\s*bearer\s+|token=)[^\s&\"']+"),
]


def scrub_text(text: str) -> str:
    out = text
    for pat in SECRET_PATTERNS:
        out = pat.sub("[REDACTED]", out)
    return out


ERROR_WORD_RE = re.compile(r"\b(error|failed|failure|exception|traceback|killed|fatal|timeout)\b", re.I)
NOISE_LINE_RE = re.compile(r"(CLOUD_FAILSAFE_OK|BrokenPipeError|ConnectionResetError|Broken pipe|http://127\.0\.0\.1)")


def collect_error_log_tail(max_lines: int = 20) -> list[str]:
    candidates: list[Path] = []
    if LOGS_DIR.exists():
        candidates.extend(sorted(LOGS_DIR.glob("*.log"), key=lambda p: p.stat().st_mtime, reverse=True)[:5])
    ag_state = Path.home() / ".antigem-web" / "state"
    for name in ("server.log", "bridge.log"):
        p = ag_state / name
        if p.exists():
            candidates.append(p)
    if not candidates:
        return []
    hits: list[str] = []
    for f in candidates:
        try:
            lines = f.read_text(errors="replace").splitlines()[-45:]
            for idx, line in enumerate(lines):
                s = line.strip()
                if not s or NOISE_LINE_RE.search(s):
                    continue
                if s.startswith("Exception occurred during processing of request") or s.startswith("Traceback (most recent call last)"):
                    window = "\n".join(lines[idx : idx + 6])
                    if "BrokenPipeError" in window or "ConnectionResetError" in window:
                        continue
                if ERROR_WORD_RE.search(s):
                    hits.append(f"[{f.name}] {scrub_text(s)[:180]}")
        except OSError:
            pass
    return hits[-max_lines:]


def collect_live_output_tail(max_lines: int = 16) -> list[str]:
    sources: list[Path] = []
    if LOGS_DIR.exists():
        task_logs = sorted(LOGS_DIR.glob("tsk-*.log"), key=lambda p: p.stat().st_mtime, reverse=True)
        if task_logs:
            sources.append(task_logs[0])
        for name in ("workstation_server.log", "auto_stop_guard.log"):
            p = LOGS_DIR / name
            if p.exists():
                sources.append(p)
    ag_state = Path.home() / ".antigem-web" / "state"
    for name in ("server.log", "bridge.log"):
        p = ag_state / name
        if p.exists():
            sources.append(p)
    if not sources:
        return []
    sources = sorted(sources, key=lambda p: p.stat().st_mtime if p.exists() else 0, reverse=True)[:4]
    out: list[str] = []
    per_file = max(3, max_lines // max(1, len(sources)))
    for src in sources:
        try:
            lines = [scrub_text(l.rstrip())[:180] for l in src.read_text(errors="replace").splitlines()[-30:] if l.strip()]
            for l in lines[-per_file:]:
                out.append(f"[{src.name}] {l}")
        except OSError:
            pass
    return out[-max_lines:]


def _fetch_local_overview() -> dict:
    tok_file = Path.home() / ".config" / "badgym-workstation" / "token"
    tok = os.environ.get("WORKSTATION_TOKEN", "").strip()
    if not tok and tok_file.exists():
        tok = tok_file.read_text().strip()
    if tok:
        try:
            req = urllib.request.Request(
                "http://127.0.0.1:8787/api/overview?fast=1",
                headers={"Authorization": f"Bearer {tok}"},
            )
            with urllib.request.urlopen(req, timeout=12) as resp:
                return json.loads(resp.read().decode("utf-8"))
        except Exception:
            pass
    du = shutil.disk_usage(str(ROOT))
    return {
        "system": {
            "codespace_name": os.environ.get("CODESPACE_NAME", os.uname().nodename),
            "cores": os.cpu_count() or 2,
            "cpu_pct_est": 0,
            "ram_used_gb": 0.0,
            "ram_total_gb": 7.8,
            "disk_free_gb": round(du.free / (1024**3), 2),
            "disk_used_gb": round(du.used / (1024**3), 2),
            "disk_total_gb": round(du.total / (1024**3), 2),
        },
        "health": {"tools_inventory": {"installed_count": 0, "total_count": 0, "ready": [], "missing": []}, "mcp_servers": []},
        "tasks": [],
        "idle_seconds": 0,
        "auto_stop_threshold_seconds": int(os.environ.get("WORKSTATION_IDLE_SECONDS", "600")),
    }


def _gh_env() -> dict[str, str]:
    # Prefer stored ~/.config/gh/hosts.yml (with codespace+gist scopes) over Codespace default GITHUB_TOKEN
    return {k: v for k, v in os.environ.items() if k not in ("GITHUB_TOKEN", "GH_TOKEN")}


def _find_or_create_gist_id(payload_path: Path) -> str:
    if GIST_ID_FILE.exists():
        gid = GIST_ID_FILE.read_text().strip()
        if gid:
            return gid
    res = subprocess.run(["gh", "api", "/gists?per_page=30"], env=_gh_env(), text=True, capture_output=True)
    if res.returncode == 0 and res.stdout.strip():
        try:
            for g in json.loads(res.stdout):
                files = g.get("files") or {}
                if GIST_FILENAME in files and not g.get("public", True):
                    gid = str(g["id"])
                    GIST_ID_FILE.parent.mkdir(parents=True, exist_ok=True)
                    GIST_ID_FILE.write_text(gid + "\n")
                    return gid
        except Exception:
            pass

    cr = subprocess.run(
        ["gh", "gist", "create", str(payload_path), "--desc", "BAD GYM Cloud Workstation Telemetry (Redacted)"],
        env=_gh_env(),
        text=True,
        capture_output=True,
    )
    if cr.returncode == 0 and cr.stdout.strip():
        gid = cr.stdout.strip().rstrip("/").split("/")[-1]
        GIST_ID_FILE.parent.mkdir(parents=True, exist_ok=True)
        GIST_ID_FILE.write_text(gid + "\n")
        return gid
    return ""


def publish_once(state_label: str = "Available") -> dict:
    ov = _fetch_local_overview()
    ledger = quota_ledger.get_summary()
    errors = collect_error_log_tail()
    live_tail = ov.get("live_output_tail") or collect_live_output_tail()
    tasks_sanitized = [
        {
            "id": t.get("id", ""),
            "agent": t.get("agent", "shell"),
            "status": t.get("status", ""),
            "prompt": scrub_text(str(t.get("prompt", "")))[:90],
        }
        for t in (ov.get("tasks") or [])[:8]
    ]
    cur_sess = ledger.get("current_session") or {}
    recent_s = ledger.get("recent_sessions") or []
    cs_started_ms = int(float(cur_sess["started_at"]) * 1000) if cur_sess.get("started_at") else 0
    last_stopped_ms = int(float(recent_s[0]["ended_at"]) * 1000) if recent_s and recent_s[0].get("ended_at") else 0
    payload = {
        "schema": "badgym.workstation_telemetry/v1",
        "updated_ts": time.time(),
        "cs_started_epoch_ms": cs_started_ms,
        "last_stopped_epoch_ms": last_stopped_ms,
        "codespace_name": (ov.get("system") or {}).get("codespace_name", ""),
        "codespace_state": state_label,
        "system": ov.get("system") or {},
        "idle_seconds": ov.get("idle_seconds", 0),
        "auto_stop_threshold_seconds": ov.get("auto_stop_threshold_seconds", 600),
        "health": {
            "antigem_web_running": bool((ov.get("health") or {}).get("antigem_web_running", False)),
            "antigem_bridge_running": bool((ov.get("health") or {}).get("antigem_bridge_running", False)),
            "chromium_cdp_running": bool((ov.get("health") or {}).get("chromium_cdp_running", False)),
            "desktop_running": bool((ov.get("health") or {}).get("desktop_running", False)),
            "tailscale_ip": (ov.get("health") or {}).get("tailscale_ip", ""),
            "mcp_servers": (ov.get("health") or {}).get("mcp_servers", []),
            "tools_inventory": (ov.get("health") or {}).get("tools_inventory", {}),
            "skills_inventory": (ov.get("health") or {}).get("skills_inventory", {}),
        },
        "tasks": tasks_sanitized,
        "quota_ledger": ledger,
        "error_log_tail": errors,
        "live_output_tail": live_tail,
    }
    tmp_file = STATE_DIR / GIST_FILENAME
    STATE_DIR.mkdir(parents=True, exist_ok=True)
    clean_json = scrub_text(json.dumps(payload, indent=2))
    tmp_file.write_text(clean_json, encoding="utf-8")

    synced = False
    gist_id = ""
    sync_error = ""
    if shutil.which("gh"):
        lock_path = STATE_DIR / ".gist_sync.lock"
        STATE_DIR.mkdir(parents=True, exist_ok=True)
        with lock_path.open("w") as lf:
            fcntl.flock(lf.fileno(), fcntl.LOCK_EX)
            gid = _find_or_create_gist_id(tmp_file)
            if gid:
                gist_id = gid
                patch_body = json.dumps({"files": {GIST_FILENAME: {"content": clean_json}}})
                for attempt in range(2):
                    ed = subprocess.run(
                        ["gh", "api", "-X", "PATCH", "--silent", f"/gists/{gid}", "--input", "-"],
                        input=patch_body,
                        env=_gh_env(),
                        text=True,
                        capture_output=True,
                    )
                    synced = ed.returncode == 0
                    if synced:
                        sync_error = ""
                        break
                    sync_error = scrub_text((ed.stderr or ed.stdout or f"rc={ed.returncode}").strip())[:200]
                    if "404" in sync_error:
                        GIST_ID_FILE.unlink(missing_ok=True)
                        break
                    if "409" in sync_error and attempt == 0:
                        time.sleep(0.8)
                        continue
                    break
            else:
                sync_error = "no_gist_id"
    else:
        sync_error = "gh_missing"
    out = {
        "synced": synced,
        "gist_id": gist_id,
        "errors_count": len(errors),
        "month_core_hours": ledger.get("month_core_hours_est"),
    }
    if sync_error:
        out["sync_error"] = sync_error
    return out


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--state", default="Available")
    args = parser.parse_args()
    res = publish_once(state_label=args.state)
    print(json.dumps(res))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
