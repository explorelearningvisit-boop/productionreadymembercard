# BAD GYM & AntiGem — Master AI Operating System (Complete Blueprint)

> **Purpose**: Complete, self-contained operational guide stored in GitHub (`docs/`) and referenced by phone memory so ANY AI agent (Antigravity, OpenCode, OpenRouter, Codex, Claude Code, DSH) immediately understands the exact tools, model selection, failure self-healing, multi-agent swarm crew, quota handoff, and SQLite database workflow.
>
> For fast low-token startup, read [`AI_BOOT_CHEATSHEET.md`](AI_BOOT_CHEATSHEET.md) + [`SKILLS_INTENT_MAP.md`](SKILLS_INTENT_MAP.md) first, then consult sections below as needed.

---

## 1. Multi-Agent Swarm Crew (5 Specialized Roles)

Never force one expensive thinking model to do everything sequentially. Split work across 5 coordinated roles:

| Crew Role | Best Models / Engines | Core Responsibility | Storage / Output |
|---|---|---|---|
| **1. Chief Architect & Thinker** | Antigravity `Gemini Hydrogen (High/XHigh)`, `Gemini Helium`, Claude `Opus`, Codex `gpt-6-luna`, OpenCode `openai/gpt-6.3-astra` | Architecture decisions, complex root-cause debugging, final verification | `docs/AI_LIVING_CONTEXT.md`, `jarvis_mission_set` |
| **2. Live Web & Docs Researcher** | `research` subagent, `search_web`, `opencode/mimo-v2.6-flash-free`, `openrouter/nvidia/nemotron-3.5-lightning:free`, `tool/design_researcher.py` | Continuously fetch fresh API docs, Flutter patterns, OSS solutions from internet in background | `.antigem/repo_knowledge.db`, `docs/AI_DISTILLED_KNOWLEDGE.md` |
| **3. Code & Tool Executor** | Codex `gpt-6-luna`, OpenCode `openai/gpt-6.2-astra`, `qwen/qwen3-coder-next:tee`, `deepseek-v4.1-flash-free`, `opencode/hy4-flash-free` + `tool/resilient_tool_runner.py` | Modular code edits (`lib/studio_editor/features/<name>/`), targeted `flutter analyze`, self-healing tool retries | Git tree + `tool_execution_history` table |
| **4. Vision & UI Auditor** | **Vision-only**: Antigravity `Gemini Hydrogen/Helium`, Codex `gpt-6-luna`, OpenRouter `nvidia/nemotron-3.5-super-vl:free`, `qwen/qwen3-vl-30b-a3b-instruct:tee` + 0-token `tool/screen_vision_engine.py` | Inspect uploaded screenshots, layout contrast, dp bounds (`:8766/agent/spatial-map` & `/agent/pixel-audit`) | `docs/swarm_reports/`, `LIVE_UI_TEST_DEFECT_LEDGER.md` |
| **5. Quota, Context & DB Guard** | **0-token Termux Python**: `provider_quota_guard.py`, `quota_handoff_daemon.py`, `ai_context_compactor.py`, `ai_repo_db.py` | Track quota <= 30% (switch <= 20%), save checkpoints before context fills, compact logs, keep SQLite maps fresh | `docs/provider_quotas.db`, `LIVE_HANDOFF.json`, `repo_knowledge.db` |

---

## 2. Model-to-Task Selection Matrix (`docs/MODEL_ROUTING_POLICY.json`)

Use `python3 tool/provider_quota_guard.py --task <kind>` before launching work:

- `deep_thinking`: Antigravity `Gemini Hydrogen (High)` -> `Gemini Helium (High)` -> Claude `Opus` -> Codex `gpt-6-luna` -> OpenCode `openai/gpt-6.3-astra` -> `openrouter/nvidia/nemotron-3-ultra-550b-a55b:free`
- `code_fix`: Codex `gpt-6-luna` -> Antigravity `Gemini Hydrogen (High)` -> OpenCode `openai/gpt-6.2-astra` -> `openrouter/qwen/qwen3-coder-next:tee` -> `opencode/deepseek-v4.1-flash-free` -> `opencode/hy4-flash-free`
- `vision_inspect` (**Never send images to text-only models**): Antigravity `Gemini Hydrogen/Helium` -> Codex `gpt-6-luna` -> `openrouter/nvidia/nemotron-3.5-super-vl:free` -> `openrouter/qwen/qwen3-vl-30b-a3b-instruct:tee` -> local `screen_vision_engine.py`
- `web_research`: `opencode/mimo-v2.6-flash-free` -> `openrouter/nvidia/nemotron-3.5-lightning:free` -> `Gemini Helium (Medium)` -> `openrouter/openrouter/free`
- `fast_free`: `openrouter/openrouter/free` -> `opencode/hy4-flash-free` -> `openrouter/google/gemma-4-26b-a4b-it:free` -> `dsh` (`deepseek-flash`) -> `local_brain`
- `zero_token_local`: `ai_context_sync.py`, `ai_repo_db.py`, `ai_harness.py`, `tool_registry.py`, `screen_vision_engine.py`

---

## 3. Quota Guard & 3x Antigravity Account Continuity (<= 30% Handoff / <= 20% Switch)

### Sanctioned Boundary
- Agents track live 5-hour / 7-day quota via `jarvis_get_usage` and persist it via:
  ```bash
  python3 tool/provider_quota_guard.py \
    --antigem-5h <pct> --antigem-7d <pct> --antigem-account "<email>" \
    --codex-5h <pct> --codex-1d <pct> --ping
  ```
- **Honest Auth Rule**: Agents NEVER bypass Google OAuth or spoof credentials. Account switching across the 3 Antigravity accounts happens in AntiGem's UI; everything before and after the switch is automated.

### Automated Continuity Loop
1. **At <= 30% remaining quota (force switch <= 20%)** (or before context fills):
   - Save compact state immediately:
     ```bash
     python3 tool/quota_handoff_daemon.py --save \
       --goal "<current task>" \
       --completed "<what finished>" \
       --next "<exact next step>" \
       --account "<current account>"
     ```
   - Route continuation immediately to the healthiest backup agent (`codex`, `opencode`, `openrouter`, `claude`, `dsh`) via `jarvis_task_start`, passing the path `.antigem/swarm_checkpoints/LIVE_HANDOFF.json`.
2. **Termux Zero-Token Watchdog**:
   - Run `python3 tool/quota_handoff_daemon.py --watch --interval 60` in Termux.
   - It burns **0 LLM tokens** while watching `docs/PROVIDER_HEALTH_MATRIX.json`.
   - As soon as you switch to another Antigravity account with >= 50% quota (or your 5h window resets >= 50%), it sends a `termux-notification` so you/Jarvis resume seamlessly from `LIVE_HANDOFF.json`.
3. **When all 3 Antigravity accounts are exhausted**:
   - `provider_quota_guard.py` automatically selects `codex` (`gpt-6-luna`), then `opencode` / `openrouter` (`openai/gpt-6.3-astra`, `qwen3-coder-next:tee`, `nemotron-3.5-super-vl:free`, `openrouter/free`), and finally `local_brain` (`0` tokens) so work never stalls.

---

## 4. Self-Healing Tool Architecture (`tool/resilient_tool_runner.py`)

Why tools previously failed across OpenCode / OpenRouter / Termux and how each failure is permanently fixed:

| Failure Mode | Old Symptom | Permanent Auto-Fix (`resilient_tool_runner.py` / `provider_quota_guard.py`) |
|---|---|---|
| **Single OpenCode model 429 locks everything** | `opencode.db` hit `free-limit` on one model -> whole `opencode_free` locked 6h | Per-model cooldown key `opencode:<model_id>`; auto-swaps `-m` to next healthy model (`openrouter/free`, `mimo-v2.6-flash-free`, `deepseek-v4.1-flash-free`, `hy4-flash-free`) |
| **OpenRouter marked `unconfigured`** | Only checked `OPENROUTER_API_KEY` env var | Checks BOTH env vars + `~/.antigem/openrouter_keys.json` AND recognizes OpenCode's built-in `openrouter/*` model pool |
| **Wrong working directory** | `flutter` / `git` failed when launched from `projects/` instead of `bad-gym/` | `run_resilient()` locks `cwd` to `bad-gym` `REPO_ROOT` and retries on `cwd_mismatch` |
| **Missing `.dart_tool` / pub lock** | `Target of URI doesn't exist` / Flutter command lock | Auto-runs `flutter pub get --offline` and retries cleanly |
| **Termux Chromium root/sandbox crash** | `chromium-browser` failed without `--no-sandbox` | Auto-injects `--no-sandbox --headless --disable-gpu` and retries |
| **No failure memory** | Next chat repeated the exact same broken command | Every run (exit code, diagnosis, recovery action) is recorded in SQLite `.antigem/repo_knowledge.db` (`tool_execution_history`) |

---

## 5. SQLite Databases & Context Hygiene Rules

Keep all structured knowledge mapped inside SQLite + compact Markdown instead of stuffing raw files into chat context:
- `.antigem/repo_knowledge.db`:
  - `files`, `symbols`, `assets_detailed`, `routing_weights`, `skill_catalog`, `learned_guard_rules`, `owner_memory_timeline`
  - `tool_registry` (`python3 tool/tool_registry.py --sync`)
  - `model_quota_ledger` (`python3 tool/model_quota_prober.py`)
  - `tool_execution_history` (`python3 tool/resilient_tool_runner.py --history`)
- `docs/provider_quotas.db`: live provider/window percentages & reset countdowns (`docs/PROVIDER_HEALTH_MATRIX.json`)
- **Context Compaction**: Run `python3 tool/ai_context_compactor.py --compact --keep 25` whenever worklog grows so active boot docs stay lean.
- **Termux First / Cloud CI Heavy**: Keep phone operations fast (`dart format`, targeted `flutter analyze --no-pub`, Python SQLite tools). Run full `flutter test` suites & ARM64 release APK builds on GitHub Actions watched via zero-token `bash tool/ci_watch_and_stage.sh <run_id>`.
