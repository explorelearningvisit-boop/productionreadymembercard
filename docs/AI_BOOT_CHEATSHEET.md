# BAD GYM · Ultra-Fast AI Boot Cheatsheet (<2 KB)

> **MANDATORY FIRST READ** for Antigravity, OpenCode, OpenRouter, Codex, Claude & DSH.
> Read this + [`SKILLS_INTENT_MAP.md`](SKILLS_INTENT_MAP.md) first. Need full deep reference? Open [`AI_MASTER_OPERATING_SYSTEM.md`](AI_MASTER_OPERATING_SYSTEM.md).

## 1. 10-Second Boot Commands (0 LLM Tokens)
```bash
python3 tool/ai_context_sync.py --brief 2>/dev/null || python3 tool/ai_context_sync.py
python3 tool/provider_quota_guard.py --ping
python3 tool/quota_handoff_daemon.py --load
```

## 2. Zero-Failure Tool Rule
- Never leave a failed tool call unresolved. Wrap fragile CLI runs (`flutter`, `opencode`, `chromium-browser`, `git`) with:
  `python3 tool/resilient_tool_runner.py --cmd <command...>`
- Every failure + auto-recovery is saved in `.antigem/repo_knowledge.db` (`tool_execution_history`).
- **Phone CPU rule**: NEVER run full `flutter test` suites or release Gradle APK builds on phone CPU; use fast `dart format` + `flutter analyze --no-pub <changed>` locally and offload full builds/tests to GitHub Actions (`bash tool/ci_watch_and_stage.sh <run_id>`).

## 3. Best-Model Routing (`MODEL_ROUTING_POLICY.json`)
- **Deep Thinking / Planning**: Antigravity `Gemini Hydrogen/Helium` -> Claude `Opus` -> Codex `gpt-6-luna` -> OpenCode `openai/gpt-6.3-astra`
- **Coding / Refactor**: Codex `gpt-6-luna` -> Antigravity `Gemini Hydrogen` -> OpenCode `openai/gpt-6.2-astra` / `openrouter/qwen/qwen3-coder-next:tee` / `opencode/deepseek-v4.1-flash-free`
- **Vision / Uploaded Images (VISION-ONLY)**: Antigravity `Gemini Hydrogen/Helium` -> Codex `gpt-6-luna` -> OpenCode `openrouter/nvidia/nemotron-3.5-super-vl:free` / `openrouter/qwen/qwen3-vl-30b-a3b-instruct:tee` -> `screen_vision_engine.py`
- **Web Research / Fast Free**: `opencode/mimo-v2.6-flash-free` -> `openrouter/nvidia/nemotron-3.5-lightning:free` -> `openrouter/openrouter/free`

## 4. 30% Quota Handoff & Context Guard
- Whenever active Antigravity quota <= **30%** (force switch <= **20%**):
  1. Save state: `python3 tool/quota_handoff_daemon.py --save --goal "<goal>" --completed "<done>" --next "<next>"`
  2. Delegate next step to healthy `codex` / `opencode` / `openrouter` via `jarvis_task_start` (never bypass Google OAuth).
  3. Watch quota/account swap in Termux: `python3 tool/quota_handoff_daemon.py --watch` (notifies when >= 50%).
- Keep context light: compact logs via `python3 tool/ai_context_compactor.py --compact --keep 25` & search SQLite via `python3 tool/ai_repo_db.py --query <term>`.
