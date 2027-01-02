# GEMINI.md — BAD GYM Repository Entry Point

Before making edits or starting design work, read `AGENTS.md` and execute the layered boot sequence:
0. **Fast Boot, Skills & Master OS First**: Read [`docs/AI_BOOT_CHEATSHEET.md`](docs/AI_BOOT_CHEATSHEET.md) + [`docs/SKILLS_INTENT_MAP.md`](docs/SKILLS_INTENT_MAP.md) FIRST (<2 KB fast boot), and consult [`docs/AI_MASTER_OPERATING_SYSTEM.md`](docs/AI_MASTER_OPERATING_SYSTEM.md) for 5-agent swarm roles, `<=10%` quota handoff, `MODEL_ROUTING_POLICY.json`, and self-healing `tool/resilient_tool_runner.py`.
1. Run `python3 tool/ai_context_sync.py` for an instant verified snapshot (HEAD, `pubspec.yaml`, staged APK, recent ledger, `P0`–`P6` stages).
2. Read **Tier 1**: `docs/AI_LIVING_CONTEXT.md`, `docs/CANVA_ORCHESTRATOR_SWARM_PLAN.md`, tail of `docs/AI_WORK_LOG.md`, `DESIGN.md` (2026-12-24 Training Floor Graphite override), `docs/ECOSYSTEM_REDESIGN_PLAN.md`, `docs/studio_audit/TOOL_REGISTRY.md`.
3. Read **Tier 2**: `docs/AI_DISTILLED_KNOWLEDGE.md` for extracted past bug fixes, device storage limits, and OSS package inventory.
4. Read **Tier 3** deep archives (`docs/IMPLEMENTATION_PROGRESS.md`, `docs/CHAT_HANDOFF.md`, pre-2026-12-24 specs) only when Tier 1 + Tier 2 are insufficient.
5. **AI-Native Feature Index & Zero-Waste Token Protocol**: Read `docs/ZERO_WASTE_TOKEN_PROTOCOL.md` & `docs/AI_FEATURE_ARCHITECTURE.md`, route tasks with `python3 tool/ai_harness.py --route "<task>" --memory`, query symbols/impact/assets with `python3 tool/ai_repo_db.py --query <sym> --impact <file> --asset <name>`, read only targeted line ranges, and place new Studio code under `lib/studio_editor/features/<feature>/` (never append to legacy monoliths).
6. Zero-token CI watching: run `bash tool/ci_watch_and_stage.sh <run_id>` instead of interactive polling. Append worklog events via `python3 tool/ai_worklog.py` and keep `docs/AI_DISTILLED_KNOWLEDGE.md` current.
