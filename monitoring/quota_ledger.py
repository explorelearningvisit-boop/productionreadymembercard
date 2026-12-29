#!/usr/bin/env python3
"""Persistent session history & monthly core-hour quota ledger for Cloud Workstation."""

from __future__ import annotations

import json
import os
import threading
import time
from datetime import datetime, timedelta, timezone
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
STATE_DIR = ROOT / ".workstation"
LEDGER_PATH = STATE_DIR / "quota_ledger.json"
_LOCK = threading.Lock()


def _utc_iso(ts: float) -> str:
    return datetime.fromtimestamp(ts, tz=timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")


def _month_key(ts: float) -> str:
    return datetime.fromtimestamp(ts, tz=timezone.utc).strftime("%Y-%m")


def _ist_date_key(ts: float) -> str:
    ist = timezone(timedelta(hours=5, minutes=30))
    return datetime.fromtimestamp(ts, tz=ist).strftime("%Y-%m-%d")


def _load() -> dict:
    if LEDGER_PATH.exists():
        try:
            data = json.loads(LEDGER_PATH.read_text(encoding="utf-8"))
            if isinstance(data, dict):
                data.setdefault("current_session", None)
                data.setdefault("sessions", [])
                data.setdefault("monthly_totals", {})
                data.setdefault("daily_totals", {})
                return data
        except Exception:
            pass
    return {"current_session": None, "sessions": [], "monthly_totals": {}, "daily_totals": {}}


def _save(data: dict) -> None:
    STATE_DIR.mkdir(parents=True, exist_ok=True)
    tmp = LEDGER_PATH.with_suffix(".tmp")
    tmp.write_text(json.dumps(data, indent=2), encoding="utf-8")
    tmp.replace(LEDGER_PATH)


def record_start(cores: int | None = None, reason: str = "boot") -> dict:
    now = time.time()
    n_cores = cores or (os.cpu_count() or 2)
    with _LOCK:
        data = _load()
        cur = data.get("current_session")
        # Close stale unclosed session cleanly using its last heartbeat before opening new
        if isinstance(cur, dict) and cur.get("started_at"):
            last_hb = float(cur.get("last_heartbeat_at") or cur["started_at"])
            if now - last_hb > 90:
                _finalize_unlocked(data, end_ts=last_hb, reason="previous_untracked_stop")
            else:
                cur["last_heartbeat_at"] = now
                _save(data)
                return data

        data["current_session"] = {
            "session_id": f"ses-{int(now)}",
            "started_at": now,
            "started_iso": _utc_iso(now),
            "last_heartbeat_at": now,
            "cores": n_cores,
            "start_reason": reason,
        }
        _save(data)
        return data


def record_heartbeat() -> dict:
    now = time.time()
    with _LOCK:
        data = _load()
        cur = data.get("current_session")
        if not isinstance(cur, dict) or not cur.get("started_at"):
            data["current_session"] = {
                "session_id": f"ses-{int(now)}",
                "started_at": now,
                "started_iso": _utc_iso(now),
                "last_heartbeat_at": now,
                "cores": os.cpu_count() or 2,
                "start_reason": "heartbeat",
            }
        else:
            cur["last_heartbeat_at"] = now
        _save(data)
        return data


def _finalize_unlocked(data: dict, *, end_ts: float, reason: str, error_summary: str = "") -> None:
    cur = data.get("current_session")
    if not isinstance(cur, dict) or not cur.get("started_at"):
        return
    started = float(cur["started_at"])
    dur_sec = max(0, int(end_ts - started))
    cores = int(cur.get("cores") or (os.cpu_count() or 2))
    core_hours = round((dur_sec / 3600.0) * cores, 3)
    entry = {
        "session_id": cur.get("session_id", f"ses-{int(started)}"),
        "started_at": started,
        "started_iso": cur.get("started_iso") or _utc_iso(started),
        "ended_at": end_ts,
        "ended_iso": _utc_iso(end_ts),
        "duration_sec": dur_sec,
        "cores": cores,
        "core_hours": core_hours,
        "end_reason": reason,
        "error_summary": error_summary[:240],
    }
    sessions = data.setdefault("sessions", [])
    sessions.insert(0, entry)
    data["sessions"] = sessions[:40]

    mk = _month_key(end_ts)
    totals = data.setdefault("monthly_totals", {})
    m = totals.get(mk, {"total_seconds": 0, "total_core_hours": 0.0, "session_count": 0})
    m["total_seconds"] = int(m.get("total_seconds", 0)) + dur_sec
    m["total_core_hours"] = round(float(m.get("total_core_hours", 0.0)) + core_hours, 3)
    m["session_count"] = int(m.get("session_count", 0)) + 1
    totals[mk] = m
    dk = _ist_date_key(end_ts)
    daily = data.setdefault("daily_totals", {})
    dy = daily.get(dk, {"total_seconds": 0, "total_core_hours": 0.0, "session_count": 0})
    dy["total_seconds"] = int(dy.get("total_seconds", 0)) + dur_sec
    dy["total_core_hours"] = round(float(dy.get("total_core_hours", 0.0)) + core_hours, 3)
    dy["session_count"] = int(dy.get("session_count", 0)) + 1
    daily[dk] = dy
    data["current_session"] = None


def record_stop(reason: str = "stop", error_summary: str = "") -> dict:
    now = time.time()
    with _LOCK:
        data = _load()
        _finalize_unlocked(data, end_ts=now, reason=reason, error_summary=error_summary)
        _save(data)
        return data


def get_summary() -> dict:
    now = time.time()
    with _LOCK:
        data = _load()
        cur = data.get("current_session")
        cur_elapsed = 0
        cur_core_hrs = 0.0
        cores = os.cpu_count() or 2
        cur_day = _ist_date_key(now)
        if isinstance(cur, dict) and cur.get("started_at"):
            cur_elapsed = max(0, int(now - float(cur["started_at"])))
            cores = int(cur.get("cores") or cores)
            cur_core_hrs = round((cur_elapsed / 3600.0) * cores, 3)
            cur_day = _ist_date_key(float(cur["started_at"]))
        mk = _month_key(now)
        m = (data.get("monthly_totals") or {}).get(mk, {"total_seconds": 0, "total_core_hours": 0.0, "session_count": 0})
        quota_limit = 120.0
        live_month_core_hrs = round(float(m.get("total_core_hours", 0.0)) + cur_core_hrs, 3)
        live_month_mins = round((int(m.get("total_seconds", 0)) + cur_elapsed) / 60.0, 1)
        remaining_ch = round(max(0.0, quota_limit - live_month_core_hrs), 3)
        quota_pct = round(min(100.0, (live_month_core_hrs / quota_limit) * 100.0), 1)

        daily_raw: dict[str, dict] = {}
        stored_daily = data.get("daily_totals") or {}
        if stored_daily:
            for k, v in stored_daily.items():
                daily_raw[k] = {
                    "total_seconds": int(v.get("total_seconds", 0)),
                    "total_core_hours": float(v.get("total_core_hours", 0.0)),
                    "session_count": int(v.get("session_count", 0)),
                }
        else:
            for s in (data.get("sessions") or []):
                ts = float(s.get("ended_at") or s.get("started_at") or now)
                dk = _ist_date_key(ts)
                b = daily_raw.setdefault(dk, {"total_seconds": 0, "total_core_hours": 0.0, "session_count": 0})
                b["total_seconds"] += int(s.get("duration_sec", 0))
                b["total_core_hours"] += float(s.get("core_hours", 0.0))
                b["session_count"] += 1

        if cur_elapsed > 0:
            b = daily_raw.setdefault(cur_day, {"total_seconds": 0, "total_core_hours": 0.0, "session_count": 0})
            b["total_seconds"] += cur_elapsed
            b["total_core_hours"] += cur_core_hrs
            b["session_count"] += 1

        today_ist = _ist_date_key(now)
        yest_ist = _ist_date_key(now - 86400)
        td = daily_raw.get(today_ist, {"total_seconds": 0, "total_core_hours": 0.0, "session_count": 0})
        yd = daily_raw.get(yest_ist, {"total_seconds": 0, "total_core_hours": 0.0, "session_count": 0})

        cutoff_24 = now - 86400
        cutoff_48 = now - 172800
        sec_24 = 0
        sec_48 = 0
        for s in (data.get("sessions") or []):
            st_s = float(s.get("started_at") or 0)
            en_s = float(s.get("ended_at") or st_s)
            if en_s > cutoff_24:
                sec_24 += max(0, int(en_s - max(st_s, cutoff_24)))
            if en_s > cutoff_48:
                sec_48 += max(0, int(en_s - max(st_s, cutoff_48)))
        if isinstance(cur, dict) and cur.get("started_at"):
            st_c = float(cur["started_at"])
            sec_24 += max(0, int(now - max(st_c, cutoff_24)))
            sec_48 += max(0, int(now - max(st_c, cutoff_48)))

        rem_wall_2c = round(remaining_ch / 2.0, 2)
        rem_days_2h = round(rem_wall_2c / 2.0, 1)
        daily_breakdown = [
            {
                "date": dk,
                "minutes": round(v["total_seconds"] / 60.0, 1),
                "core_hours": round(v["total_core_hours"], 3),
                "sessions": int(v["session_count"]),
            }
            for dk, v in sorted(daily_raw.items(), reverse=True)[:7]
        ]

        return {
            "month": mk,
            "current_session": cur,
            "current_elapsed_seconds": cur_elapsed,
            "month_sessions_count": int(m.get("session_count", 0)) + (1 if cur else 0),
            "month_total_minutes": live_month_mins,
            "month_core_hours_est": live_month_core_hrs,
            "free_quota_core_hours_limit": quota_limit,
            "remaining_core_hours": remaining_ch,
            "remaining_wall_hours_2core": rem_wall_2c,
            "remaining_days_at_2h": rem_days_2h,
            "quota_used_pct": quota_pct,
            "today_date": today_ist,
            "today_minutes": round(td["total_seconds"] / 60.0, 1),
            "today_core_hours": round(td["total_core_hours"], 3),
            "today_sessions_count": int(td["session_count"]),
            "yesterday_minutes": round(yd["total_seconds"] / 60.0, 1),
            "two_day_minutes": round((td["total_seconds"] + yd["total_seconds"]) / 60.0, 1),
            "last_24h_minutes": round(sec_24 / 60.0, 1),
            "last_48h_minutes": round(sec_48 / 60.0, 1),
            "daily_breakdown": daily_breakdown,
            "recent_sessions": (data.get("sessions") or [])[:10],
        }
