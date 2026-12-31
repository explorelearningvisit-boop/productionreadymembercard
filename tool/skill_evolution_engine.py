#!/usr/bin/env python3
"""Continuous Self-Evolving Skill & Guard Rule Loop for BAD GYM.

Anti-poisoning verification gate:
  - Verified fix (no new overlaps, no contrast regression, zero Flutter errors,
    lint maintained/improved) updates `skill_catalog` + `model_perf_stats` +
    `routing_weights` and promotes proven multi-win recipes into `eng_knowledge_fts`
    (`kind='skill_def'`) + `.antigem/skills/<skill_id>.json`.
  - Regression / rollback automatically generates an active `learned_guard_rules`
    entry, logs `failedImpl` in `pref_memory_entries`, reinforces invariants in
    `ai_harness.py`, and demotes unsafe skills.
"""
from __future__ import annotations

import json
import re
import sqlite3
import time
from pathlib import Path
from typing import Any

import ai_harness
import ai_repo_db as repo_db
import preference_memory as pref_mem

REPO_ROOT = Path(__file__).resolve().parent.parent
DB_PATH = REPO_ROOT / ".antigem" / "repo_knowledge.db"
SKILLS_DIR = REPO_ROOT / ".antigem" / "skills"


def ensure_evolution_tables(conn: sqlite3.Connection) -> None:
    pref_mem.ensure_living_buckets(conn)


def _slugify(text: str) -> str:
    clean = re.sub(r"[^a-z0-9]+", "_", text.lower()).strip("_")
    return (clean[:48] or "skill_entry").strip("_")


def record_and_evolve(payload: dict[str, Any]) -> dict[str, Any]:
    goal = str(payload.get("goal") or "").strip() or "unspecified_goal"
    area = str(payload.get("featureArea") or payload.get("area") or "canva_shell").strip()
    tool_chain = str(payload.get("toolChain") or "studio_bridge,spatial_auditor").strip()
    model_id = str(payload.get("modelId") or "gemini-4-hydrogen").strip()
    provider = str(payload.get("provider") or "antigem").strip()
    target_id = str(payload.get("targetId") or "*").strip()
    file_path = str(payload.get("filePath") or "lib/studio_editor/").strip()
    duration_ms = int(payload.get("durationMs") or 0)
    tokens = int(payload.get("tokens") or 0)
    patch_op = payload.get("patchOp") or {}

    lint_before = int(payload.get("lintBefore") or 100)
    lint_after = int(payload.get("lintAfter") or lint_before)
    new_overlaps = int(payload.get("newOverlaps") or 0)
    contrast_reg = int(payload.get("contrastRegressions") or 0)
    flutter_errors = int(payload.get("flutterErrors") or 0)
    rolled_back = bool(payload.get("rolledBack", False))
    owner_approved = bool(payload.get("ownerApproved", False))
    explicit_ok = bool(payload.get("ok", payload.get("verified", True)))

    verified_pass = (
        explicit_ok
        and not rolled_back
        and lint_after >= lint_before
        and new_overlaps == 0
        and contrast_reg == 0
        and flutter_errors == 0
    )

    now = time.time()
    DB_PATH.parent.mkdir(parents=True, exist_ok=True)
    SKILLS_DIR.mkdir(parents=True, exist_ok=True)

    # 1. Record procedure outcome + model telemetry
    proc_res = repo_db.record_procedure_outcome(
        goal,
        tool_chain=tool_chain,
        plan_json=json.dumps({"patchOp": patch_op, "targetId": target_id}, ensure_ascii=False),
        ok=verified_pass,
        duration_ms=duration_ms,
        note=str(payload.get("note") or ("verified_pass" if verified_pass else "regression_guard")),
    )
    pref_mem.record_model_perf(
        model_id,
        provider=provider,
        ok=verified_pass,
        latency_ms=max(1, duration_ms),
        tokens=max(0, tokens),
    )

    skill_id = str(payload.get("skillId") or f"skill_{_slugify(area)}_{_slugify(goal[:32])}")
    keywords = ",".join(sorted(set(re.findall(r"[a-z0-9_]+", f"{area} {goal}".lower()))))

    conn = sqlite3.connect(DB_PATH)
    try:
        ensure_evolution_tables(conn)
        promoted = False
        created_guard_id: str | None = None
        skill_status = "candidate"

        row = conn.execute(
            "SELECT success_count, fail_count, confidence, status FROM skill_catalog WHERE skill_id=?",
            (skill_id,),
        ).fetchone()
        succ = int(row[0]) if row else 0
        fail = int(row[1]) if row else 0
        conf = float(row[2]) if row else 0.50
        cur_status = str(row[3]) if row else "candidate"

        if verified_pass:
            succ += 1
            conf = min(1.0, conf + 0.22)
            if (succ >= 2 or owner_approved) and conf >= 0.70:
                skill_status = "active"
                promoted = cur_status != "active"
            else:
                skill_status = cur_status
            delta_weight = 0.15
        else:
            fail += 1
            conf = max(0.05, conf - 0.28)
            skill_status = "deprecated" if conf < 0.35 else cur_status
            delta_weight = -0.20

        conn.execute(
            """
            INSERT INTO skill_catalog(
                skill_id, title, feature_area, trigger_keywords, tool_chain,
                patch_template_json, preconditions_json, verify_assertions_json,
                success_count, fail_count, confidence, status, updated_at
            ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            ON CONFLICT(skill_id) DO UPDATE SET
                title=excluded.title,
                tool_chain=excluded.tool_chain,
                patch_template_json=excluded.patch_template_json,
                success_count=excluded.success_count,
                fail_count=excluded.fail_count,
                confidence=excluded.confidence,
                status=excluded.status,
                updated_at=excluded.updated_at
            """,
            (
                skill_id,
                goal[:90],
                area,
                keywords,
                tool_chain,
                json.dumps(patch_op, ensure_ascii=False),
                json.dumps({"targetId": target_id}, ensure_ascii=False),
                json.dumps({"minContrast": 4.5, "maxNewOverlaps": 0}, ensure_ascii=False),
                succ,
                fail,
                round(conf, 3),
                skill_status,
                now,
            ),
        )

        # Update adaptive routing weight
        w_row = conn.execute(
            "SELECT weight, successes, failures FROM routing_weights WHERE area=? AND keyword=? AND file_path=? AND model_id=?",
            (area, _slugify(goal[:24]), file_path, model_id),
        ).fetchone()
        cur_w = float(w_row[0]) if w_row else 1.0
        ws = (int(w_row[1]) if w_row else 0) + (1 if verified_pass else 0)
        wf = (int(w_row[2]) if w_row else 0) + (0 if verified_pass else 1)
        next_w = round(max(0.1, min(3.0, cur_w + delta_weight)), 3)
        conn.execute(
            """
            INSERT INTO routing_weights(area, keyword, file_path, model_id, weight, successes, failures, updated_at)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?)
            ON CONFLICT(area, keyword, file_path, model_id) DO UPDATE SET
                weight=excluded.weight,
                successes=excluded.successes,
                failures=excluded.failures,
                updated_at=excluded.updated_at
            """,
            (area, _slugify(goal[:24]), file_path, model_id, next_w, ws, wf, now),
        )

        # Create active guard rule on any caught regression / rollback
        if not verified_pass:
            cat = "overlap" if new_overlaps > 0 else ("contrast" if contrast_reg > 0 else "invariant")
            created_guard_id = f"guard_{cat}_{_slugify(target_id)}"
            pred = {"minContrast": 4.5} if cat == "contrast" else {"maxSiblingOverlapRatio": 0.20}
            conn.execute(
                """
                INSERT INTO learned_guard_rules(
                    rule_id, category, target_pattern, predicate_json, fix_patch_json,
                    severity, hits_prevented, origin_bug, active, updated_at
                ) VALUES (?, ?, ?, ?, ?, ?, 1, ?, 1, ?)
                ON CONFLICT(rule_id) DO UPDATE SET
                    predicate_json=excluded.predicate_json,
                    hits_prevented=learned_guard_rules.hits_prevented + 1,
                    active=1,
                    updated_at=excluded.updated_at
                """,
                (
                    created_guard_id,
                    cat,
                    target_id,
                    json.dumps(pred),
                    json.dumps({"op": "autoFixContrast" if cat == "contrast" else "undo"}),
                    "block",
                    str(payload.get("note") or goal)[:140],
                    now,
                ),
            )
            ai_harness.reinforce(
                "invariant",
                f"Guard {created_guard_id}: prevent {cat} regression on {target_id} ({goal[:60]})",
            )
        conn.commit()
    finally:
        conn.close()

    # Sync preference memory outside open transaction lock
    pref_mem.store_preference(
        category="successfulImpl" if verified_pass else "failedImpl",
        pref_key=f"{area}:{target_id}",
        value_summary=f"{goal[:70]} -> {json.dumps(patch_op)[:80]}",
        evidence_ref=skill_id,
        source="skill_evolution_engine",
        confidence=0.88 if verified_pass else 0.78,
        approved=True,
    )

    if skill_status == "active":
        skill_doc = {
            "skill_id": skill_id,
            "title": goal[:90],
            "feature_area": area,
            "tool_chain": tool_chain,
            "patch_template": patch_op,
            "confidence": round(conf, 3),
            "success_count": succ,
            "updated_at": now,
        }
        (SKILLS_DIR / f"{skill_id}.json").write_text(
            json.dumps(skill_doc, indent=2, ensure_ascii=False) + "\n",
            encoding="utf-8",
        )
        pref_mem.index_engineering_doc(
            doc_id=skill_id,
            kind="skill_def",
            title=f"Skill: {goal[:70]}",
            body=json.dumps(skill_doc, ensure_ascii=False),
            source_url=f"local://.antigem/skills/{skill_id}.json",
        )

    return {
        "ok": True,
        "verifiedPass": verified_pass,
        "skillId": skill_id,
        "skillStatus": skill_status,
        "promoted": promoted,
        "createdGuardId": created_guard_id,
        "procedure": proc_res,
    }


def list_skills(status: str | None = None) -> list[dict[str, Any]]:
    if not DB_PATH.exists():
        return []
    conn = sqlite3.connect(DB_PATH)
    conn.row_factory = sqlite3.Row
    try:
        ensure_evolution_tables(conn)
        if status:
            rows = conn.execute(
                "SELECT * FROM skill_catalog WHERE status=? ORDER BY confidence DESC, success_count DESC LIMIT 50",
                (status,),
            ).fetchall()
        else:
            rows = conn.execute(
                "SELECT * FROM skill_catalog ORDER BY confidence DESC, updated_at DESC LIMIT 50"
            ).fetchall()
        return [dict(r) for r in rows]
    finally:
        conn.close()


def list_guard_rules(active_only: bool = True) -> list[dict[str, Any]]:
    if not DB_PATH.exists():
        return []
    conn = sqlite3.connect(DB_PATH)
    conn.row_factory = sqlite3.Row
    try:
        ensure_evolution_tables(conn)
        q = (
            "SELECT * FROM learned_guard_rules WHERE active=1 ORDER BY hits_prevented DESC, updated_at DESC"
            if active_only
            else "SELECT * FROM learned_guard_rules ORDER BY updated_at DESC"
        )
        return [dict(r) for r in conn.execute(q).fetchall()]
    finally:
        conn.close()
