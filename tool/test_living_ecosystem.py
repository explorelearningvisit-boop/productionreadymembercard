#!/usr/bin/env python3
"""Acceptance Scenario Tests (#1-#15) for Living AI Ecosystem (Parts 2-9)."""
from __future__ import annotations

import json
import sys
import tempfile
import unittest
from pathlib import Path

TOOL_DIR = Path(__file__).resolve().parent
if str(TOOL_DIR) not in sys.path:
    sys.path.insert(0, str(TOOL_DIR))

import browser_observer as bo  # noqa: E402
import curiosity_engine as ce  # noqa: E402
import dataset_exporter as de  # noqa: E402
import design_researcher as dr  # noqa: E402
import local_rag_engine as lre  # noqa: E402
import preference_memory as pm  # noqa: E402
import reference_reconstruct as rr  # noqa: E402


class LivingEcosystemAcceptanceTests(unittest.TestCase):
    def test_privacy_guards_and_curated_dataset_gate(self) -> None:
        # Private browsing never stored in memory
        priv = pm.store_preference(
            category="visual",
            pref_key="priv_test",
            value_summary="secret",
            evidence_ref="priv",
            source="browser",
            is_private_browsing=True,
        )
        self.assertFalse(priv["ok"])

        # Raw browsing history NEVER enters training dataset
        raw_ds = de.submit_curated_sample(
            sample_id="raw_1",
            bucket_source="browser",
            prompt="test",
            expected_json="{}",
            approved_by_owner=False,
            is_raw_browsing=True,
        )
        self.assertFalse(raw_ds["ok"])

        # Disallowed domain research blocked cleanly
        bad_res = dr.run_design_research(
            feature_name="test_bad_site",
            domain="unauthorized-scrape.example",
            reference_title="Blocked",
            summary="Blocked",
        )
        self.assertFalse(bad_res["ok"])

    def test_end_to_end_15_step_acceptance_scenario(self) -> None:
        # Steps 1-3: Opt-in Pinterest observation distinguishes accidental vs repeated
        acc = bo.observe_event(
            opt_in=True,
            domain="pinterest.com",
            item_title="Misclick",
            dwell_ms=500,
            style_tags=["random_spam"],
        )
        self.assertEqual(acc["classification"], "accidental_click")

        bo.observe_event(
            opt_in=True,
            domain="pinterest.com",
            item_title="Liquid Emerald Card A",
            dwell_ms=6000,
            style_tags=["liquid_emerald"],
        )
        rep = bo.observe_event(
            opt_in=True,
            domain="pinterest.com",
            item_title="Liquid Emerald Card B",
            dwell_ms=7000,
            approved=True,
            style_tags=["liquid_emerald"],
        )
        self.assertEqual(rep["classification"], "explicitly_approved")

        # Steps 4-7: Curiosity Engine asks question -> owner replies by voice -> memory stored
        cands = ce.generate_curiosity_candidates(min_score=0.62)
        target_key = next((c["dedupeKey"] for c in cands if "liquid_emerald" in c["dedupeKey"]), "cur_tag_liquid_emerald")
        ans = ce.answer_curiosity_question(
            target_key,
            reply="Yes use rounded liquid emerald borders",
            by_voice=True,
        )
        self.assertTrue(ans["ok"])
        self.assertTrue(any(p["pref_key"] == "liquid_emerald" for p in pm.list_preferences()))

        # Steps 8-12: Quantitative reference-to-design comparison
        if rr.HAS_PIL:
            from PIL import Image  # type: ignore

            with tempfile.TemporaryDirectory() as td:
                p_ref = Path(td) / "ref.png"
                p_des = Path(td) / "des.png"
                Image.new("RGB", (360, 720), (16, 185, 129)).save(p_ref)
                Image.new("RGB", (360, 720), (18, 182, 126)).save(p_des)
                ver = rr.compare_reference_to_design(p_ref, p_des, expected_w=360, expected_h=720)
                self.assertTrue(ver["passed"])
                self.assertGreater(ver["metrics"]["structuralSimilarity"], 0.90)

        # Steps 13-15: Authorized research + FTS5 recall + curated dataset export
        res = dr.run_design_research(
            feature_name="liquid_emerald_frame",
            domain="flutter.dev",
            reference_title="Frosted Card Guide",
            summary="Reusable rounded liquid emerald card shell",
            license_id="MIT",
        )
        self.assertTrue(res["ok"])
        self.assertEqual(res["status"], "AWAITING_OWNER_APPROVAL")
        self.assertIn("reverseFeatureMap", res)
        self.assertGreaterEqual(len(pm.search_engineering_fts("liquid emerald")), 1)
        rag = lre.retrieve_rag_context("liquid emerald")
        self.assertTrue(rag["ok"])
        self.assertGreaterEqual(rag["ftsDocsCount"], 1)

        cur_ok = de.submit_curated_sample(
            sample_id="cur_liquid_emerald_1",
            bucket_source="approved_reference_skill",
            prompt="Style PassFrame like approved liquid emerald pin",
            expected_json=json.dumps({"op": "setStyle", "borderRadius": 20}),
            approved_by_owner=True,
        )
        self.assertTrue(cur_ok["ok"])
        exp = de.export_curated_lora_dataset(allow_training_export=True)
        self.assertTrue(exp["ok"])
        self.assertTrue(Path(exp["jsonlPath"]).exists())
        self.assertTrue(Path(exp["recipePath"]).exists())


if __name__ == "__main__":
    unittest.main()
