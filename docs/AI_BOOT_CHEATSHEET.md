# BAD GYM · Ultra-Fast AI Boot Cheatsheet (<2 KB)

> **MANDATORY FIRST READ** for Antigravity, OpenCode, OpenRouter, Codex, Claude & DSH.
> Read this + [`SKILLS_INTENT_MAP.md`](SKILLS_INTENT_MAP.md) first. Need full deep reference? Open [`AI_MASTER_OPERATING_SYSTEM.md`](AI_MASTER_OPERATING_SYSTEM.md).

## 0. Strict Scope & Zero-Waste Payload Rule
- **Do ONLY what the user asked**: Never run unrequested repo audits, extra data analysis, web crawls, or unrelated background work.
- **No Cloud Media/History Waste**: Do NOT send, commit, or push unrequested images or old multi-MB chat DBs to Cloud/GitHub (`live_session_sync.py` defaults to `<=48 MB` & 3 latest chats; `github_continuity_sync.py` skips vault images unless `--with-vault`).

## 1. 10-Second Boot Commands (0 LLM Tokens)
```bash
python3 tool/ai_context_sync.py --brief 2>/dev/null || python3 tool/ai_context_sync.py
python3 tool/provider_quota_guard.py --ping
python3 tool/quota_handoff_daemon.py --load
```

## 2. Zero-Failure Tool Rule
- Never leave a failed tool call unresolved. Wrap fragile CLI runs (`flutter`, `opencode`, `chromium-browser`, `git`) with:
  `python3 tool/resilient_tool_runner.py --cmd <command...>`
- **Anti-`Stopped` Rule (`>8s` commands)**: NEVER run long installs/tests inline in chat `run_command` (AntiGem cancels backgrounded `task-*` on turn transitions). Submit >8s commands to the persistent Codespace `:8787` / `tmux` daemon (finishes in `<1s`, survives disconnects):
  `python3 tool/resilient_tool_runner.py --detach --cmd <command...>`
- Every failure + auto-recovery is saved in `.antigem/repo_knowledge.db` (`tool_execution_history`).
- **Phone CPU rule**: NEVER run full `flutter test` suites or release Gradle APK builds on phone CPU; use fast `dart format` + `flutter analyze --no-pub <changed>` locally and offload full builds/tests to GitHub Actions (`bash tool/ci_watch_and_stage.sh <run_id>`).

## 3. Best-Model Routing (`MODEL_ROUTING_POLICY.json`)
- **Deep Thinking / Planning**: Antigravity `Gemini Hydrogen/Helium` -> Claude `Opus` -> Codex `gpt-6-luna` -> OpenCode `openai/gpt-6.3-astra`
- **Coding / Refactor**: Codex `gpt-6-luna` -> Antigravity `Gemini Hydrogen` -> OpenCode `openai/gpt-6.2-astra` / `openrouter/qwen/qwen3-coder-next:tee` / `opencode/deepseek-v4.1-flash-free`
- **Vision / Uploaded Images (VISION-ONLY)**: Antigravity `Gemini Hydrogen/Helium` -> Codex `gpt-6-luna` -> OpenCode `openrouter/nvidia/nemotron-3.5-super-vl:free` / `openrouter/qwen/qwen3-vl-30b-a3b-instruct:tee` -> `screen_vision_engine.py`
- **Web Research / Fast Free**: `opencode/mimo-v2.6-flash-free` -> `openrouter/nvidia/nemotron-3.5-lightning:free` -> `openrouter/openrouter/free`

## 4. 30% Quota Handoff & Cloud Anti-Burn Guard
- **Why quota burns fast on Codespace**: Faster cloud tool loops + `Thinking · High` re-send the entire `transcript.jsonl`, images, and `<skills>` every single turn. Follow these 3 rules:
  1. **Keep routine turns cheap**: Use **Flash** / `opencode/hy4-flash-free` / **0-token Python** scripts for checks, git, monitoring, and builds; reserve `Gemini Hydrogen (High)` for architecture & complex debugging.
  2. **Rotate bloated threads (`>= 450 KB` or `>= 8` images)**: Save `LIVE_HANDOFF.json` and open a fresh chat so old multi-MB transcripts + images are not re-billed every turn (`python3 tool/quota_handoff_daemon.py --check-bloat`).
  3. **Switch at `<= 30%` quota (`<= 20%` force)**:
     - Save state: `python3 tool/quota_handoff_daemon.py --save --goal "<goal>" --completed "<done>" --next "<next>"`
     - Delegate next step to healthy `codex` / `opencode` / `openrouter` (never bypass Google OAuth).
     - Watch quota/account swap: `python3 tool/quota_handoff_daemon.py --watch` (notifies when `>= 50%`).
- Compact logs via `python3 tool/ai_context_compactor.py --compact --keep 25` & search SQLite via `python3 tool/ai_repo_db.py --query <term>`.
- **Codespace 5-10m Auto-Stop**: Whenever Codespace is active, verify Cloud guard via `python3 tool/codespace_watchdog.py --verify-cloud-guard` (and keep `python3 tool/codespace_watchdog.py --watch` in Termux so Codespace strictly stops & verifies `ShuttingDown`/`Shutdown` 8m after Antigravity stops).
