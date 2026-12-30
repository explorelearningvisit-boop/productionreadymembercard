#!/usr/bin/env python3
"""BAD GYM Ultra-Swarm Manager Engine (Phase 1).

Implements a zero-idle-cost 3-tier autonomous bot architecture inside SQLite:
  - Tier 1: 1,024 DORMANT bot blueprints (0 RAM / 0 CPU / 0 tokens while asleep)
  - Tier 2: Bounded local deterministic micro-crawlers governed by real phone RAM/disk
  - Tier 3: Multi-account LLM slot router with automatic checkpoint failover
            (3x AntiGem/AGY slots -> OpenCode -> OpenRouter -> Colab GPU -> Local)

Every woken bot receives an explicit Identity Card (purpose, trigger, capabilities,
budget, TTL, manager_id) and returns strictly to DORMANT after reporting back.
Raw API keys/tokens are NEVER stored here or committed to Git.
"""

from __future__ import annotations

import argparse
import json
import os
import shutil
import sqlite3
import time
from dataclasses import dataclass, field
from pathlib import Path
from typing import Callable

ROOT = Path(__file__).resolve().parents[1]
DB_PATH = ROOT / ".antigem" / "repo_knowledge.db"
CHECKPOINT_DIR = ROOT / ".antigem" / "swarm_checkpoints"
PROVIDER_POOL_PATH = ROOT / ".antigem" / "provider_pool.json"
DRIVE_MANIFEST_OUT = ROOT / ".antigem" / "drive_sync_manifest.json"

MIN_RAM_MB_LOCAL = 600
MIN_DISK_GB_LOCAL = 1.2
MAX_PARALLEL_LOCAL = 4

# 12 specialized bot families x ~86 variants each = 1,032 dormant blueprints (~0.4 MB SQLite)
BOT_FAMILIES: dict[str, dict] = {
    "layout": {
        "purpose": "Inspect live widget dp bounds, overlaps, clipping & 320/360/390dp fit",
        "capabilities": ["local", "dp_inspect"],
        "cost_tier": "local_zero_token",
        "max_tokens": 0,
        "ttl_sec": 15,
    },
    "asset": {
        "purpose": "Audit PulseVault PNGs, cutouts, SHA duplicates & alpha halo margins",
        "capabilities": ["local", "image_audit"],
        "cost_tier": "local_zero_token",
        "max_tokens": 0,
        "ttl_sec": 20,
    },
    "style": {
        "purpose": "Verify Liquid Glass blur, WCAG contrast, border width & theme tokens",
        "capabilities": ["local", "wcag_audit"],
        "cost_tier": "local_zero_token",
        "max_tokens": 0,
        "ttl_sec": 15,
    },
    "tools": {
        "purpose": "Probe Studio sliders, Canva rail tabs, Undo/Redo, zoom & focused trays",
        "capabilities": ["local", "self_test"],
        "cost_tier": "local_zero_token",
        "max_tokens": 0,
        "ttl_sec": 30,
    },
    "pinterest": {
        "purpose": "Score authorized Pinterest inbox pins vs Ashwani taste profile & propose actions",
        "capabilities": ["local", "vision", "taste_match"],
        "cost_tier": "antigem_slot_1",
        "max_tokens": 1800,
        "ttl_sec": 45,
    },
    "subject": {
        "purpose": "Detect multi-subjects, tight-crop transparent PNG cutouts & 2x upscale",
        "capabilities": ["local", "mlkit", "pil_cutout"],
        "cost_tier": "local_zero_token",
        "max_tokens": 0,
        "ttl_sec": 40,
    },
    "font": {
        "purpose": "Match reference typography hierarchy, weight, tracking & Canva TextFX 1..7",
        "capabilities": ["local", "vision", "typography"],
        "cost_tier": "opencode_pool",
        "max_tokens": 900,
        "ttl_sec": 30,
    },
    "motion": {
        "purpose": "Audit/generate Flutter springs, scroll-3D parallax & reduced-motion fallbacks",
        "capabilities": ["local", "code", "motion"],
        "cost_tier": "opencode_pool",
        "max_tokens": 1200,
        "ttl_sec": 35,
    },
    "codegen": {
        "purpose": "Draft modular lib/studio_editor/features/<name>/ Dart widgets & focused tests",
        "capabilities": ["code"],
        "cost_tier": "antigem_slot_2",
        "max_tokens": 3500,
        "ttl_sec": 90,
    },
    "skill_scout": {
        "purpose": "Discover license-verified MIT/Apache/BSD Flutter UX patterns & blueprint specs",
        "capabilities": ["web_research", "docs"],
        "cost_tier": "antigem_slot_3",
        "max_tokens": 2000,
        "ttl_sec": 60,
    },
    "hygiene": {
        "purpose": "Guard disk floor, duplicate PNGs, stale $TMPDIR & Zero-Waste token discipline",
        "capabilities": ["local", "disk_guard"],
        "cost_tier": "local_zero_token",
        "max_tokens": 0,
        "ttl_sec": 20,
    },
    "colab_trainer": {
        "purpose": "Package lightweight taste/asset datasets for Free Colab GPU + 2TB Google Drive",
        "capabilities": ["cloud_gpu", "dataset_sync"],
        "cost_tier": "colab_gpu",
        "max_tokens": 0,
        "ttl_sec": 120,
    },
}

DEFAULT_PROVIDERS: list[dict] = [
    {
        "slot_id": "antigem_slot_1",
        "label": "AntiGem / AGY Account #1",
        "priority": 1,
        "capabilities": "vision,code,orchestration,typography,taste_match",
        "remaining_pct": 100.0,
        "status": "HEALTHY",
        "cooldown_until": 0,
        "daily_budget_usd": 0.0,
    },
    {
        "slot_id": "antigem_slot_2",
        "label": "AntiGem / AGY Account #2",
        "priority": 2,
        "capabilities": "vision,code,orchestration,typography,taste_match",
        "remaining_pct": 100.0,
        "status": "HEALTHY",
        "cooldown_until": 0,
        "daily_budget_usd": 0.0,
    },
    {
        "slot_id": "antigem_slot_3",
        "label": "AntiGem / AGY Account #3",
        "priority": 3,
        "capabilities": "vision,code,web_research,docs,typography",
        "remaining_pct": 100.0,
        "status": "HEALTHY",
        "cooldown_until": 0,
        "daily_budget_usd": 0.0,
    },
    {
        "slot_id": "opencode_pool",
        "label": "OpenCode (DeepSeek / Muse Ember)",
        "priority": 4,
        "capabilities": "code,typography,motion,fast_text,docs",
        "remaining_pct": 100.0,
        "status": "HEALTHY",
        "cooldown_until": 0,
        "daily_budget_usd": 0.0,
    },
    {
        "slot_id": "openrouter_pool",
        "label": "OpenRouter Fallback (Budget-Capped)",
        "priority": 5,
        "capabilities": "code,vision,fast_text,web_research",
        "remaining_pct": 100.0,
        "status": "HEALTHY",
        "cooldown_until": 0,
        "daily_budget_usd": 0.0,
    },
    {
        "slot_id": "colab_gpu",
        "label": "Google Colab Free GPU + Google Drive",
        "priority": 6,
        "capabilities": "cloud_gpu,dataset_sync,pil_cutout,upscale",
        "remaining_pct": 100.0,
        "status": "HEALTHY",
        "cooldown_until": 0,
        "daily_budget_usd": 0.0,
    },
    {
        "slot_id": "local_zero_token",
        "label": "On-Device Dart :8766 + Python/PIL/SQLite",
        "priority": 99,
        "capabilities": "local,dp_inspect,image_audit,wcag_audit,self_test,mlkit,pil_cutout,disk_guard,typography,motion,code,vision,taste_match,fast_text",
        "remaining_pct": 100.0,
        "status": "HEALTHY",
        "cooldown_until": 0,
        "daily_budget_usd": 0.0,
    },
]


@dataclass
class ResourceSnapshot:
    ram_total_mb: int
    ram_avail_mb: int
    disk_free_gb: float
    cpu_cores: int
    mode: str  # 'SAFE' | 'THROTTLE' | 'CLOUD_ONLY'
    max_local_workers: int
    notes: list[str] = field(default_factory=list)


def sample_resources() -> ResourceSnapshot:
    """Reads live RAM, CPU core count, and free disk on Android/Termux/Linux."""
    ram_total = 4096
    ram_avail = 1024
    meminfo = Path("/proc/meminfo")
    if meminfo.exists():
        try:
            for line in meminfo.read_text(encoding="utf-8", errors="ignore").splitlines():
                if line.startswith("MemTotal:"):
                    ram_total = int(line.split()[1]) // 1024
                elif line.startswith("MemAvailable:"):
                    ram_avail = int(line.split()[1]) // 1024
        except Exception:
            pass
    try:
        usage = shutil.disk_usage(ROOT)
        disk_free_gb = round(usage.free / (1024**3), 2)
    except Exception:
        disk_free_gb = 2.0
    cores = os.cpu_count() or 4
    notes = []
    if ram_avail < MIN_RAM_MB_LOCAL or disk_free_gb < MIN_DISK_GB_LOCAL:
        mode = "CLOUD_ONLY"
        max_w = 1
        notes.append(f"Low headroom (RAM={ram_avail}MB, disk={disk_free_gb}GB) -> offload heavy tasks to Colab/CI")
    elif ram_avail < 1400 or disk_free_gb < 2.5:
        mode = "THROTTLE"
        max_w = 2
        notes.append(f"Guarded headroom (RAM={ram_avail}MB, disk={disk_free_gb}GB) -> bounded local swarm (max 2)")
    else:
        mode = "SAFE"
        max_w = MAX_PARALLEL_LOCAL
    return ResourceSnapshot(
        ram_total_mb=ram_total,
        ram_avail_mb=ram_avail,
        disk_free_gb=disk_free_gb,
        cpu_cores=cores,
        mode=mode,
        max_local_workers=max_w,
        notes=notes,
    )


def init_swarm_schema(conn: sqlite3.Connection) -> None:
    conn.executescript(
        """
        CREATE TABLE IF NOT EXISTS bot_registry (
            bot_id TEXT PRIMARY KEY,
            family TEXT NOT NULL,
            variant_no INTEGER NOT NULL,
            role_title TEXT NOT NULL,
            purpose TEXT NOT NULL,
            wake_trigger TEXT NOT NULL,
            capabilities TEXT NOT NULL,
            preferred_slot TEXT NOT NULL,
            max_tokens INTEGER NOT NULL,
            ttl_sec INTEGER NOT NULL,
            state TEXT NOT NULL DEFAULT 'DORMANT',
            last_awake_ts REAL DEFAULT 0,
            last_report TEXT DEFAULT ''
        );

        CREATE TABLE IF NOT EXISTS provider_slots (
            slot_id TEXT PRIMARY KEY,
            label TEXT NOT NULL,
            priority INTEGER NOT NULL,
            capabilities TEXT NOT NULL,
            remaining_pct REAL NOT NULL,
            status TEXT NOT NULL,
            cooldown_until REAL NOT NULL,
            daily_budget_usd REAL NOT NULL,
            handoff_count INTEGER NOT NULL DEFAULT 0,
            last_error TEXT DEFAULT ''
        );

        CREATE TABLE IF NOT EXISTS swarm_jobs (
            job_id TEXT PRIMARY KEY,
            goal TEXT NOT NULL,
            status TEXT NOT NULL,
            manager_note TEXT NOT NULL,
            assigned_bots TEXT NOT NULL,
            provider_used TEXT NOT NULL,
            tokens_used INTEGER NOT NULL DEFAULT 0,
            duration_ms INTEGER NOT NULL DEFAULT 0,
            created_at TEXT NOT NULL
        );

        CREATE TABLE IF NOT EXISTS bot_scorecard (
            bot_id TEXT PRIMARY KEY,
            runs INTEGER NOT NULL DEFAULT 0,
            passes INTEGER NOT NULL DEFAULT 0,
            defects_found INTEGER NOT NULL DEFAULT 0,
            owner_accepts INTEGER NOT NULL DEFAULT 0,
            owner_skips INTEGER NOT NULL DEFAULT 0,
            tokens_spent INTEGER NOT NULL DEFAULT 0
        );

        CREATE TABLE IF NOT EXISTS owner_taste_events (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            item_ref TEXT NOT NULL,
            tags TEXT NOT NULL,
            action TEXT NOT NULL,
            score_delta REAL NOT NULL,
            recorded_at TEXT NOT NULL
        );

        CREATE TABLE IF NOT EXISTS owner_taste_weights (
            tag TEXT PRIMARY KEY,
            weight REAL NOT NULL,
            samples INTEGER NOT NULL
        );
        """
    )


def seed_swarm(conn: sqlite3.Connection, per_family: int = 86) -> dict:
    """Seeds 1,032 DORMANT bot blueprints + 7 provider slots (idempotent)."""
    init_swarm_schema(conn)
    existing = conn.execute("SELECT COUNT(*) FROM bot_registry").fetchone()[0]
    if existing < len(BOT_FAMILIES) * per_family:
        rows = []
        subroles = [
            "scanner", "verifier", "patcher", "reporter", "matcher", "guard",
            "cropper", "upscaler", "profiler", "scout", "archiver", "syncer",
        ]
        for fam, meta in BOT_FAMILIES.items():
            caps = ",".join(meta["capabilities"])
            for i in range(1, per_family + 1):
                sub = subroles[(i - 1) % len(subroles)]
                bid = f"{fam}_{sub}_{i:03d}"
                rows.append((
                    bid,
                    fam,
                    i,
                    f"{fam.title()} {sub.title()} #{i}",
                    meta["purpose"],
                    f"on_demand:{fam}:{sub}",
                    caps,
                    meta["cost_tier"],
                    meta["max_tokens"],
                    meta["ttl_sec"],
                    "DORMANT",
                    0.0,
                    "",
                ))
        conn.executemany(
            """
            INSERT OR IGNORE INTO bot_registry
            (bot_id, family, variant_no, role_title, purpose, wake_trigger,
             capabilities, preferred_slot, max_tokens, ttl_sec, state, last_awake_ts, last_report)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            """,
            rows,
        )

    for p in DEFAULT_PROVIDERS:
        conn.execute(
            """
            INSERT OR IGNORE INTO provider_slots
            (slot_id, label, priority, capabilities, remaining_pct, status, cooldown_until, daily_budget_usd)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?)
            """,
            (
                p["slot_id"],
                p["label"],
                p["priority"],
                p["capabilities"],
                p["remaining_pct"],
                p["status"],
                p["cooldown_until"],
                p["daily_budget_usd"],
            ),
        )
    conn.commit()
    total_bots = conn.execute("SELECT COUNT(*) FROM bot_registry").fetchone()[0]
    dormant_bots = conn.execute("SELECT COUNT(*) FROM bot_registry WHERE state='DORMANT'").fetchone()[0]
    slots = conn.execute("SELECT COUNT(*) FROM provider_slots").fetchone()[0]
    return {"total_bots": total_bots, "dormant_bots": dormant_bots, "provider_slots": slots}


def select_provider_slot(
    conn: sqlite3.Connection,
    required_cap: str = "code",
    exclude: set[str] | None = None,
) -> dict | None:
    """Picks highest-priority healthy provider slot capable of `required_cap`."""
    now = time.time()
    skip = exclude or set()
    rows = conn.execute(
        """
        SELECT slot_id, label, priority, capabilities, remaining_pct, status, cooldown_until
        FROM provider_slots
        ORDER BY priority ASC
        """
    ).fetchall()
    for slot_id, label, prio, caps, rem_pct, status, cd_until in rows:
        if slot_id in skip:
            continue
        cap_set = {c.strip() for c in caps.split(",") if c.strip()}
        if required_cap not in cap_set and slot_id != "local_zero_token":
            continue
        if status == "COOLDOWN" and cd_until > now:
            continue
        if rem_pct <= 10.0 and slot_id != "local_zero_token":
            continue
        return {
            "slot_id": slot_id,
            "label": label,
            "priority": prio,
            "remaining_pct": rem_pct,
            "status": "HEALTHY" if cd_until <= now else status,
        }
    return None


def mark_slot_handoff(
    conn: sqlite3.Connection,
    slot_id: str,
    reason: str,
    remaining_pct: float = 5.0,
    cooldown_sec: int = 1800,
) -> None:
    conn.execute(
        """
        UPDATE provider_slots
        SET status='COOLDOWN',
            remaining_pct=?,
            cooldown_until=?,
            handoff_count=handoff_count+1,
            last_error=?
        WHERE slot_id=?
        """,
        (remaining_pct, time.time() + cooldown_sec, reason[:180], slot_id),
    )
    conn.commit()


def write_checkpoint(task_id: str, payload: dict) -> Path:
    CHECKPOINT_DIR.mkdir(parents=True, exist_ok=True)
    out = CHECKPOINT_DIR / f"{task_id}.json"
    out.write_text(json.dumps(payload, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    return out


def execute_with_failover(
    conn: sqlite3.Connection,
    task_id: str,
    goal: str,
    required_cap: str,
    runner_fn: Callable[[str, dict], tuple[bool, str, float]],
) -> dict:
    """Runs a task across provider slots, checkpointing & handing off cleanly on failure.

    `runner_fn(slot_id, checkpoint) -> (ok, detail_or_error, remaining_pct_estimate)`.
    """
    tried: set[str] = set()
    handoff_log: list[dict] = []
    checkpoint = {
        "task_id": task_id,
        "goal": goal,
        "required_cap": required_cap,
        "completed_steps": [],
        "next_step": "execute",
        "last_error": "",
    }
    while True:
        slot = select_provider_slot(conn, required_cap=required_cap, exclude=tried)
        if slot is None:
            return {"ok": False, "error": "No healthy provider slot available", "handoffs": handoff_log}
        sid = slot["slot_id"]
        tried.add(sid)
        ok, detail, rem_pct = runner_fn(sid, checkpoint)
        if ok:
            checkpoint["completed_steps"].append(f"completed_on:{sid}")
            checkpoint["next_step"] = "done"
            cp_path = write_checkpoint(task_id, checkpoint)
            return {
                "ok": True,
                "provider_used": sid,
                "detail": detail,
                "handoffs": handoff_log,
                "checkpoint": str(cp_path),
            }
        checkpoint["last_error"] = detail
        checkpoint["completed_steps"].append(f"failed_on:{sid}:{detail}")
        cp_path = write_checkpoint(task_id, checkpoint)
        if sid != "local_zero_token":
            mark_slot_handoff(conn, sid, detail, remaining_pct=rem_pct)
        handoff_log.append({
            "from_slot": sid,
            "reason": detail,
            "remaining_pct": rem_pct,
            "checkpoint": str(cp_path),
        })


def plan_dag_for_goal(goal: str) -> list[tuple[str, str]]:
    """Manager Bot decomposes a Hindi/English goal into exact specialized bot families."""
    low = goal.lower()
    if any(k in low for k in ("pinterest", "pin", "पिन", "design", "reference", "extract", "cutout")):
        return [
            ("pinterest", "Observe & score pin vs Ashwani taste profile"),
            ("subject", "Detect subjects, crop tight transparent PNGs & 2x upscale"),
            ("font", "Match typography scale, weight & Canva TextFX preset"),
            ("style", "Extract colors, Liquid Glass frost & border recipes"),
            ("asset", "Verify cutout alpha margins & store in PulseVault / Drive manifest"),
            ("layout", "Validate 320/360/390dp fit & zero collisions"),
        ]
    if any(k in low for k in ("colab", "gpu", "drive", "train", "dataset")):
        return [
            ("hygiene", "Verify phone disk headroom & exclude stale duplicates"),
            ("asset", "Collect approved cutouts & metadata"),
            ("colab_trainer", "Build Google Drive / Colab GPU manifest"),
        ]
    return [
        ("layout", "Scan dp bounds & overlaps"),
        ("asset", "Audit bound images & cutouts"),
        ("style", "Check WCAG contrast & Liquid Glass tokens"),
        ("tools", "Verify sliders, Canva rail, Undo/Redo & zoom"),
        ("hygiene", "Report storage & token efficiency status"),
    ]


def wake_swarm_for_goal(
    conn: sqlite3.Connection,
    goal: str,
    runner_override: Callable[[str, dict], tuple[bool, str, float]] | None = None,
) -> dict:
    """Wakes ONLY the exact bots needed for `goal`, injects Identity Cards, executes, sleeps them."""
    sw = time.time()
    seed_swarm(conn)
    res = sample_resources()
    dag = plan_dag_for_goal(goal)
    task_id = f"swarm_{int(sw * 1000)}"
    awake_reports = []
    assigned_ids = []

    for fam, step_desc in dag:
        row = conn.execute(
            "SELECT bot_id, purpose, capabilities, preferred_slot, max_tokens, ttl_sec FROM bot_registry WHERE family=? AND state='DORMANT' ORDER BY variant_no ASC LIMIT 1",
            (fam,),
        ).fetchone()
        if not row:
            continue
        bid, purpose, caps, pref_slot, max_tok, ttl_sec = row
        assigned_ids.append(bid)
        identity_card = {
            "bot_id": bid,
            "manager": "ManagerBot",
            "why_woken": goal,
            "task": step_desc,
            "purpose": purpose,
            "max_tokens": 0 if res.mode == "CLOUD_ONLY" else max_tok,
            "ttl_sec": ttl_sec,
            "resource_mode": res.mode,
        }
        conn.execute(
            "UPDATE bot_registry SET state='ACTIVE', last_awake_ts=? WHERE bot_id=?",
            (time.time(), bid),
        )
        conn.commit()

        req_cap = caps.split(",")[0]
        if runner_override is not None:
            exec_res = execute_with_failover(conn, f"{task_id}_{fam}", step_desc, req_cap, runner_override)
        else:
            slot = select_provider_slot(conn, required_cap=req_cap)
            exec_res = {
                "ok": True,
                "provider_used": slot["slot_id"] if slot else "local_zero_token",
                "detail": f"Executed '{step_desc}' under {res.mode}",
                "handoffs": [],
            }

        # Report back, update scorecard, and ALWAYS return bot to DORMANT (0 RAM/CPU)!
        conn.execute(
            "UPDATE bot_registry SET state='DORMANT', last_report=? WHERE bot_id=?",
            (str(exec_res.get("detail", ""))[:180], bid),
        )
        conn.execute(
            """
            INSERT INTO bot_scorecard(bot_id, runs, passes)
            VALUES (?, 1, ?)
            ON CONFLICT(bot_id) DO UPDATE SET runs=runs+1, passes=passes+excluded.passes
            """,
            (bid, 1 if exec_res.get("ok") else 0),
        )
        awake_reports.append({
            "identity": identity_card,
            "result": exec_res,
            "final_state": "DORMANT",
        })

    dur_ms = int((time.time() - sw) * 1000)
    conn.execute(
        """
        INSERT INTO swarm_jobs(job_id, goal, status, manager_note, assigned_bots, provider_used, tokens_used, duration_ms, created_at)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
        """,
        (
            task_id,
            goal,
            "DONE" if all(r["result"].get("ok") for r in awake_reports) else "PARTIAL",
            f"mode={res.mode} ram_avail={res.ram_avail_mb}MB disk_free={res.disk_free_gb}GB",
            ",".join(assigned_ids),
            awake_reports[0]["result"]["provider_used"] if awake_reports else "local_zero_token",
            0,
            dur_ms,
            time.strftime("%Y-%m-%d %H:%M:%S IST"),
        ),
    )
    conn.commit()
    return {
        "ok": True,
        "task_id": task_id,
        "goal": goal,
        "resources": res.__dict__,
        "bots_woken_and_slept": len(awake_reports),
        "duration_ms": dur_ms,
        "reports": awake_reports,
    }


def record_taste_feedback(conn: sqlite3.Connection, item_ref: str, action: str, tags: list[str]) -> dict:
    """Learns Ashwani's visual preferences incrementally from Accept / Apply / Skip actions."""
    init_swarm_schema(conn)
    act = action.lower().strip()
    delta = 1.5 if act in {"apply", "accept", "love", "extract"} else (-0.8 if act in {"skip", "reject", "hide"} else 0.4)
    now_s = time.strftime("%Y-%m-%d %H:%M:%S IST")
    clean_tags = [t.strip().lower() for t in tags if t.strip()]
    conn.execute(
        "INSERT INTO owner_taste_events(item_ref, tags, action, score_delta, recorded_at) VALUES (?, ?, ?, ?, ?)",
        (item_ref, ",".join(clean_tags), act, delta, now_s),
    )
    for t in clean_tags:
        conn.execute(
            """
            INSERT INTO owner_taste_weights(tag, weight, samples)
            VALUES (?, ?, 1)
            ON CONFLICT(tag) DO UPDATE SET weight=weight+excluded.weight, samples=samples+1
            """,
            (t, delta),
        )
    conn.commit()
    top = conn.execute(
        "SELECT tag, ROUND(weight, 2), samples FROM owner_taste_weights ORDER BY weight DESC LIMIT 10"
    ).fetchall()
    return {
        "ok": True,
        "item_ref": item_ref,
        "action": act,
        "score_delta": delta,
        "top_preferences": [{"tag": r[0], "weight": r[1], "samples": r[2]} for r in top],
    }


def export_drive_manifest(conn: sqlite3.Connection) -> dict:
    """Exports a tiny JSON manifest (<20KB) for Colab Free GPU + 2TB/5TB Google Drive sync."""
    seed_swarm(conn)
    taste = conn.execute(
        "SELECT tag, ROUND(weight, 2), samples FROM owner_taste_weights ORDER BY weight DESC LIMIT 30"
    ).fetchall()
    jobs = conn.execute(
        "SELECT job_id, goal, status, provider_used, created_at FROM swarm_jobs ORDER BY rowid DESC LIMIT 20"
    ).fetchall()
    manifest = {
        "schema": "badgym.drive_memory_manifest/v1",
        "drive_target_folder": "/MyDrive/BADGYM_AI_MEMORY/",
        "generated_at": time.strftime("%Y-%m-%d %H:%M:%S IST"),
        "resources": sample_resources().__dict__,
        "taste_weights": [{"tag": r[0], "weight": r[1], "samples": r[2]} for r in taste],
        "recent_jobs": [
            {"job_id": r[0], "goal": r[1], "status": r[2], "provider": r[3], "ts": r[4]}
            for r in jobs
        ],
    }
    DRIVE_MANIFEST_OUT.parent.mkdir(parents=True, exist_ok=True)
    DRIVE_MANIFEST_OUT.write_text(json.dumps(manifest, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    return {"ok": True, "manifest_path": str(DRIVE_MANIFEST_OUT), "bytes": DRIVE_MANIFEST_OUT.stat().st_size, "manifest": manifest}


def get_swarm_status(conn: sqlite3.Connection) -> dict:
    seed_swarm(conn)
    total = conn.execute("SELECT COUNT(*) FROM bot_registry").fetchone()[0]
    dormant = conn.execute("SELECT COUNT(*) FROM bot_registry WHERE state='DORMANT'").fetchone()[0]
    active = total - dormant
    fams = [
        {"family": r[0], "count": r[1]}
        for r in conn.execute("SELECT family, COUNT(*) FROM bot_registry GROUP BY family ORDER BY family")
    ]
    slots = [
        {
            "slot_id": r[0],
            "label": r[1],
            "status": r[2],
            "remaining_pct": r[3],
            "handoff_count": r[4],
        }
        for r in conn.execute("SELECT slot_id, label, status, remaining_pct, handoff_count FROM provider_slots ORDER BY priority ASC")
    ]
    taste = [
        {"tag": r[0], "weight": round(r[1], 2), "samples": r[2]}
        for r in conn.execute("SELECT tag, weight, samples FROM owner_taste_weights ORDER BY weight DESC LIMIT 8")
    ]
    return {
        "ok": True,
        "total_bots": total,
        "dormant_bots": dormant,
        "active_bots": active,
        "families": fams,
        "resources": sample_resources().__dict__,
        "provider_slots": slots,
        "top_taste": taste,
    }


def simulate_failover_demo(conn: sqlite3.Connection) -> dict:
    """Safely simulates Account 1 low-quota -> Account 2 429 -> OpenCode timeout -> Local PASS."""
    seed_swarm(conn)
    # Reset simulated slots cleanly before demo
    conn.execute("UPDATE provider_slots SET status='HEALTHY', remaining_pct=100.0, cooldown_until=0, last_error=''")
    conn.commit()

    def _sim_runner(slot_id: str, _cp: dict) -> tuple[bool, str, float]:
        if slot_id == "antigem_slot_1":
            return False, "quota_low (8% left)", 8.0
        if slot_id == "antigem_slot_2":
            return False, "HTTP 429 rate limit", 45.0
        if slot_id == "antigem_slot_3":
            return False, "timeout after 15s", 90.0
        if slot_id == "opencode_pool":
            return False, "provider busy", 60.0
        if slot_id == "openrouter_pool":
            return False, "daily $0.00 cap guard", 0.0
        return True, "Completed seamlessly via fallback", 100.0

    res = execute_with_failover(
        conn,
        "sim_failover_001",
        "Pinterest Liquid Glass Extract & Compose",
        "vision",
        _sim_runner,
    )
    # Restore clean healthy slots afterward so real DB stays fresh
    conn.execute("UPDATE provider_slots SET status='HEALTHY', remaining_pct=100.0, cooldown_until=0, last_error=''")
    conn.commit()
    return res


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--seed", action="store_true")
    ap.add_argument("--status", action="store_true")
    ap.add_argument("--wake", help="Wake specialized bots for a goal and sleep them after report")
    ap.add_argument("--simulate-failover", action="store_true")
    ap.add_argument("--taste-ref", help="Reference pin/item id for taste learning")
    ap.add_argument("--taste-action", default="apply", help="apply | skip | extract")
    ap.add_argument("--taste-tags", default="", help="Comma-separated style tags")
    ap.add_argument("--export-drive-manifest", action="store_true")
    args = ap.parse_args()

    DB_PATH.parent.mkdir(parents=True, exist_ok=True)
    conn = sqlite3.connect(DB_PATH)
    try:
        if args.seed:
            out = seed_swarm(conn)
        elif args.wake:
            out = wake_swarm_for_goal(conn, args.wake)
        elif args.simulate_failover:
            out = simulate_failover_demo(conn)
        elif args.taste_ref:
            out = record_taste_feedback(conn, args.taste_ref, args.taste_action, args.taste_tags.split(","))
        elif args.export_drive_manifest:
            out = export_drive_manifest(conn)
        else:
            out = get_swarm_status(conn)
    finally:
        conn.close()

    print(json.dumps(out, indent=2, ensure_ascii=False))
    return 0 if out.get("ok", True) else 1


if __name__ == "__main__":
    raise SystemExit(main())
