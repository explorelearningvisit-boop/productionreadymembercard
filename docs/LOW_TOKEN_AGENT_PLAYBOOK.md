# Low-Token Multi-Agent & Context-Memory Architecture

To avoid context-window overflow and wasted model quota across Gemini, Codex,
Claude, OpenCode, and AntiGem sessions in `bad-gym`:

## 1. Zero-Token Local Scripts First (Never Read Whole Giant Files)
Before invoking subagents or reading `studio_widgets.dart` (24k+ lines), run:
1. `python3 tool/ai_context_sync.py` — git HEAD, version, staged APK, recent ledger.
2. `python3 tool/ai_symbol_index.py --find <ClassOrMethod>` — jumps to exact line ranges in <0.2s for 0 tokens.
3. `python3 tool/ai_context_compactor.py --compact --keep 25` — moves old worklog rows into `docs/archive/` so active Tier 1 boot files stay under ~8k tokens total.

## 2. Subagent Quota & Memory Handoff Protocol
- Use `Model: "flash"` or `"flash_lite"` for parallel read-only scanning or boilerplate tasks; reserve complex reasoning models for final integration.
- Subagents MUST NOT receive pasted code dumps in prompts. Pass only:
  1. Target question / task scope.
  2. File path + line range from `ai_symbol_index.py`.
  3. Where to append structured findings (`docs/LIVE_TOOL_EXTRACTION_LEDGER.md` or `docs/AI_DISTILLED_KNOWLEDGE.md`).
- Keep browser research efficient: use `browser_eval_js` DOM extraction + `browser_batch` (open -> scroll -> extract -> screenshot) rather than one-click-per-turn loops, and immediately call `browser_lock(locked=false)` when done.

## 3. Never Burn Phone CPU on Heavy Suites
- Run only fast `dart format lib test` (~6s) locally.
- Offload full `flutter analyze`, `flutter test`, and ARM64 APK builds to GitHub Cloud CI, polling zero-token with pure Bash loops (`bash tool/ci_watch_and_stage.sh`).
