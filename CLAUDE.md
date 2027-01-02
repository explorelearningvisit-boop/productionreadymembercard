# CLAUDE.md — BAD GYM Repository Entry Point

Before editing code or answering architecture questions, follow `AGENTS.md` and boot in strict Tier order:
0. **Fast Boot, Skills & Master OS First**: Read [`docs/AI_BOOT_CHEATSHEET.md`](docs/AI_BOOT_CHEATSHEET.md) + [`docs/SKILLS_INTENT_MAP.md`](docs/SKILLS_INTENT_MAP.md) FIRST, and consult [`docs/AI_MASTER_OPERATING_SYSTEM.md`](docs/AI_MASTER_OPERATING_SYSTEM.md) for 5-agent swarm roles, `<=10%` quota handoff, `MODEL_ROUTING_POLICY.json`, and self-healing `tool/resilient_tool_runner.py`.
1. Run `python3 tool/ai_context_sync.py` to synchronize branch, HEAD, build version, staged APK, worklog tail, and redesign stages.
2. Read **Tier 1** first: `docs/AI_LIVING_CONTEXT.md`, `docs/AI_WORK_LOG.md` (tail), `DESIGN.md` (top 2026-12-24 section), `docs/ECOSYSTEM_REDESIGN_PLAN.md`, `docs/studio_audit/TOOL_REGISTRY.md`.
3. Read **Tier 2** if broader invariants/root causes are needed: `docs/AI_DISTILLED_KNOWLEDGE.md`.
4. Only open **Tier 3** archives (`docs/IMPLEMENTATION_PROGRESS.md`, `docs/CHAT_HANDOFF.md`, pre-2026-12-24 specs) if Tier 1 + Tier 2 do not cover a specific historical detail.
5. Wait for CI with zero-token `bash tool/ci_watch_and_stage.sh <run_id>`, log progress via `python3 tool/ai_worklog.py`, and distill durable findings into `docs/AI_DISTILLED_KNOWLEDGE.md`.
