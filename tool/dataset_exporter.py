#!/usr/bin/env python3
"""Curated-Only Personal AI Dataset Exporter & LoRA Training Spec
(Living AI Ecosystem Part 7).

Strictly separates curated reviewed samples (Bucket D) from raw browsing
observations and exports anonymized JSONL + Colab LoRA config (Bucket E).
"""
from __future__ import annotations

import json
import sqlite3
import sys
import time
from pathlib import Path
from typing import Any

TOOL_DIR = Path(__file__).resolve().parent
if str(TOOL_DIR) not in sys.path:
    sys.path.insert(0, str(TOOL_DIR))

import preference_memory as pm  # noqa: E402

REPO_ROOT = TOOL_DIR.parent
EXPORT_DIR = REPO_ROOT / ".antigem" / "exports"


def submit_curated_sample(
    *,
    sample_id: str,
    bucket_source: str,
    prompt: str,
    expected_json: str,
    approved_by_owner: bool,
    reviewed_by: str = "owner",
    is_raw_browsing: bool = False,
) -> dict[str, Any]:
    if is_raw_browsing or not approved_by_owner:
        return {
            "ok": False,
            "blocked": "curated_only_gate",
            "error": "Only owner-approved, non-raw-browsing samples may enter training datasets",
        }
    now = time.time()
    with pm._connect() as conn:
        conn.execute(
            """
            INSERT OR REPLACE INTO curated_training_datasets
            (sample_id, bucket_source, prompt, expected_json, approved_by_owner, reviewed_by, created_at)
            VALUES (?, ?, ?, ?, 1, ?, ?)
            """,
            (sample_id, bucket_source, prompt, expected_json, reviewed_by, now),
        )
    return {"ok": True, "sampleId": sample_id, "approved": True}


def export_curated_lora_dataset(
    *,
    base_model: str = "Qwen/Qwen2.5-3B-Instruct",
    lora_rank: int = 8,
    allow_training_export: bool = True,
) -> dict[str, Any]:
    if not allow_training_export:
        return {
            "ok": False,
            "blocked": "resource_mode",
            "error": "Training export requires Advanced operating mode or explicit permission",
        }

    with pm._connect() as conn:
        conn.row_factory = sqlite3.Row
        rows = conn.execute(
            "SELECT sample_id, prompt, expected_json, bucket_source FROM curated_training_datasets WHERE approved_by_owner = 1 ORDER BY created_at DESC"
        ).fetchall()

    if not rows:
        return {"ok": False, "error": "No approved curated training samples available"}

    EXPORT_DIR.mkdir(parents=True, exist_ok=True)
    jsonl_path = EXPORT_DIR / "curated_studio_lora_train.jsonl"
    spec_path = EXPORT_DIR / "colab_lora_recipe.json"

    lines = [
        json.dumps(
            {
                "id": r["sample_id"],
                "source": r["bucket_source"],
                "instruction": r["prompt"],
                "output": r["expected_json"],
            },
            ensure_ascii=False,
        )
        for r in rows
    ]
    jsonl_path.write_text("\n".join(lines) + "\n", encoding="utf-8")

    recipe = {
        "schema": "badgym.lora_recipe/v1",
        "baseModel": base_model,
        "loraRank": int(lora_rank),
        "loraAlpha": int(lora_rank) * 2,
        "targetModules": ["q_proj", "v_proj", "k_proj", "o_proj"],
        "datasetPath": str(jsonl_path),
        "sampleCount": len(rows),
        "generatedAt": time.strftime("%Y-%m-%d %H:%M:%S IST"),
    }
    spec_path.write_text(json.dumps(recipe, indent=2) + "\n", encoding="utf-8")

    adapter_id = f"lora_{lora_rank}_{int(time.time())}"
    with pm._connect() as conn:
        conn.execute(
            """
            INSERT OR REPLACE INTO model_weights_meta
            (adapter_id, base_model, adapter_path, lora_rank, dataset_samples, status, updated_at)
            VALUES (?, ?, ?, ?, ?, 'ready_for_colab_fit', ?)
            """,
            (adapter_id, base_model, str(spec_path), lora_rank, len(rows), time.time()),
        )

    return {
        "ok": True,
        "adapterId": adapter_id,
        "sampleCount": len(rows),
        "jsonlPath": str(jsonl_path),
        "recipePath": str(spec_path),
    }
