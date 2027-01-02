# Copilot Instructions — BAD GYM

Follow `AGENTS.md` for all repository rules and active `2026-12-24 Training Floor Graphite` precedence.
Boot sequence for every task:
0. **Skills & Intent Map FIRST**: Read `docs/SKILLS_INTENT_MAP.md`, map the prompt to matching `.agents/skills/<skill>/SKILL.md` files, read them before planning, and reuse them throughout execution.
1. Sync state: `python3 tool/ai_context_sync.py`
2. Tier 1 (latest compact docs): `docs/AI_LIVING_CONTEXT.md`, `docs/AI_WORK_LOG.md` (tail), `DESIGN.md` (top 2026-12-24), `docs/ECOSYSTEM_REDESIGN_PLAN.md`, `docs/studio_audit/TOOL_REGISTRY.md`.
3. Tier 2 (distilled invariants/history): `docs/AI_DISTILLED_KNOWLEDGE.md`.
4. Tier 3 (fallback archive only): `docs/IMPLEMENTATION_PROGRESS.md`, `docs/CHAT_HANDOFF.md`, legacy specs.
5. Use `bash tool/ci_watch_and_stage.sh <run_id>` for zero-token CI watching + SHA-256 APK staging, and record meaningful outcomes with `python3 tool/ai_worklog.py`.
