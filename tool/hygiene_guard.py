#!/usr/bin/env python3
"""On-demand Hygiene & Storage Guard Bot for BAD GYM Ultra-Swarm.

Audits phone disk headroom, leftover installed APK setup files, workspace
`build/` bloat, stale `$TMPDIR` caches, SQLite `slider_audit` regressions,
and Termux tool DB sizes. Defaults to read-only audit; `--clean-safe` only
removes verified build/temp caches (NEVER user assets, notes, or DBs).

Usage:
  python3 tool/hygiene_guard.py --audit
  python3 tool/hygiene_guard.py --clean-safe
"""
from __future__ import annotations

import argparse
import json
import os
import shutil
import sqlite3
import time
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parent.parent
DB_PATH = REPO_ROOT / ".antigem" / "repo_knowledge.db"
APP_DIR = Path("/sdcard/Download/BADGYM_APP")


def _dir_size_mb(path: Path) -> float:
    if not path.exists():
        return 0.0
    if path.is_file():
        return round(path.stat().st_size / (1024 * 1024), 2)
    total = 0
    for root, _, files in os.walk(path):
        for fn in files:
            try:
                total += (Path(root) / fn).stat().st_size
            except OSError:
                pass
    return round(total / (1024 * 1024), 2)


def audit_hygiene(
    *,
    repo_root: Path = REPO_ROOT,
    app_dir: Path = APP_DIR,
    tmp_dir: Path | None = None,
    db_path: Path = DB_PATH,
) -> dict:
    td = tmp_dir or Path(os.environ.get("TMPDIR", "/data/user/0/ai.antigem/files/usr/tmp"))
    findings: list[dict] = []

    disk_free_gb = 0.0
    try:
        usage = shutil.disk_usage(repo_root)
        disk_free_gb = round(usage.free / (1024 ** 3), 2)
    except OSError:
        pass
    if disk_free_gb < 3.0:
        findings.append({"severity": "WARN", "area": "disk", "detail": f"Low free storage: {disk_free_gb} GB"})

    build_dir = repo_root / "build"
    build_mb = _dir_size_mb(build_dir)
    if build_mb > 10.0:
        findings.append({"severity": "CLEANABLE", "area": "workspace_build", "detail": f"build/ uses {build_mb} MB", "path": str(build_dir)})

    tmp_bloat_mb = 0.0
    cleanable_tmp: list[str] = []
    if td.is_dir():
        for entry in td.iterdir():
            if entry.name.startswith(("flutter_tools.", "badgym-", "bad-gym-", "rea-android-", "voicenet-")):
                sz = _dir_size_mb(entry)
                tmp_bloat_mb += sz
                cleanable_tmp.append(str(entry))
    tmp_bloat_mb = round(tmp_bloat_mb, 2)
    if tmp_bloat_mb > 5.0:
        findings.append({"severity": "CLEANABLE", "area": "tmpdir", "detail": f"Stale temp caches/APKs use {tmp_bloat_mb} MB", "paths": cleanable_tmp})

    leftover_apks: list[dict] = []
    if app_dir.is_dir():
        for apk in sorted(app_dir.glob("*.apk")):
            leftover_apks.append({"name": apk.name, "size_mb": _dir_size_mb(apk)})
    if leftover_apks:
        findings.append({"severity": "INFO", "area": "setup_apks", "detail": f"{len(leftover_apks)} APK(s) in {app_dir}", "items": leftover_apks})

    slider_summary = {"total": 0, "unwired": 0, "partial": 0}
    if db_path.is_file():
        conn = sqlite3.connect(db_path)
        try:
            tables = {r[0] for r in conn.execute("SELECT name FROM sqlite_master WHERE type='table'")}
            if "slider_audit" in tables:
                rows = dict(conn.execute("SELECT status, COUNT(*) FROM slider_audit GROUP BY status").fetchall())
                slider_summary = {
                    "total": sum(rows.values()),
                    "live": rows.get("LIVE_CORE", 0) + rows.get("LIVE_WIRED", 0),
                    "partial": rows.get("PARTIAL", 0),
                    "unwired": rows.get("UNWIRED", 0),
                }
        finally:
            conn.close()
    if slider_summary.get("unwired", 0) > 0:
        findings.append({"severity": "WARN", "area": "slider_audit", "detail": f"{slider_summary['unwired']} unwired Studio properties"})

    opencode_db = Path.home() / ".local" / "share" / "opencode" / "opencode.db"
    opencode_mb = _dir_size_mb(opencode_db)
    if opencode_mb > 300.0:
        findings.append({"severity": "INFO", "area": "opencode_db", "detail": f"opencode.db is {opencode_mb} MB (chat history preserved)"})

    return {
        "ok": True,
        "checked_at": time.strftime("%Y-%m-%d %H:%M:%S IST"),
        "disk_free_gb": disk_free_gb,
        "workspace_build_mb": build_mb,
        "tmp_bloat_mb": tmp_bloat_mb,
        "leftover_apks": leftover_apks,
        "slider_audit": slider_summary,
        "opencode_db_mb": opencode_mb,
        "cleanable_count": sum(1 for f in findings if f["severity"] == "CLEANABLE"),
        "findings": findings,
    }


def clean_safe_caches(*, repo_root: Path = REPO_ROOT, tmp_dir: Path | None = None) -> dict:
    td = tmp_dir or Path(os.environ.get("TMPDIR", "/data/user/0/ai.antigem/files/usr/tmp"))
    removed: list[str] = []
    freed_mb = 0.0

    build_dir = repo_root / "build"
    if build_dir.is_dir():
        freed_mb += _dir_size_mb(build_dir)
        shutil.rmtree(build_dir, ignore_errors=True)
        removed.append(str(build_dir))

    if td.is_dir():
        for entry in td.iterdir():
            if entry.name.startswith(("flutter_tools.", "badgym-", "bad-gym-", "rea-android-", "voicenet-")):
                freed_mb += _dir_size_mb(entry)
                if entry.is_dir():
                    shutil.rmtree(entry, ignore_errors=True)
                else:
                    try:
                        entry.unlink()
                    except OSError:
                        pass
                removed.append(str(entry))

    return {"ok": True, "removed": removed, "freed_mb": round(freed_mb, 2)}


def main() -> int:
    parser = argparse.ArgumentParser(description="BAD GYM On-Demand Hygiene Guard Bot")
    parser.add_argument("--audit", action="store_true", help="Run read-only hygiene audit")
    parser.add_argument("--clean-safe", action="store_true", help="Remove verified stale build/temp caches")
    args = parser.parse_args()

    if args.clean_safe:
        print(json.dumps({"cleaned": clean_safe_caches(), "audit_after": audit_hygiene()}, indent=2))
        return 0
    print(json.dumps(audit_hygiene(), indent=2))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
