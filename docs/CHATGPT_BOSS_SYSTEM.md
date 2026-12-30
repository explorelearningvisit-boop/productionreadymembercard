# ChatGPT Chief-of-Staff Multi-Agent System (`tool/chatgpt_boss.py`)

**ChatGPT / Codex is on TOP (Chief Planner)** and delegates execution to selectable workers:
- **Antigravity (`agy`)**: any model (`Hydrogen`, `Helium`, `Flash`, etc.) + `--effort low|medium|high|xhigh|max`
- **OpenCode (`opencode`)**: multi-model pool (`muse-ember-1.1-free`, `nemotron`, etc.)
- **Extra ChatGPT / Codex accounts (`CODEX_HOME`)**: `~/.codex`, `~/.codex-acc2`, `~/.codex-acc3` (automatic rotation on `429`/quota limits!)
- **OpenRouter (`openrouter`)**: optional multi-model API pool (when `OPENROUTER_API_KEY` is set)
- **0-Tok Local (`local`)**: deterministic Python/SQLite harness routing

> **Security**: Zero API keys, OAuth tokens, or cookies are ever stored in git or scraped from browsers.

## Quick Commands (Termux)
```bash
# 1. Check installed CLIs, authorized Codex account slots & key status (boolean only)
python3 tool/chatgpt_boss.py --probe

# 2. Preview a mission (DRY-RUN = 0 tokens)
python3 tool/chatgpt_boss.py --goal "Polish PassFrame border glow" --agy-model gemini-4-hydrogen --effort high

# 3. Execute a plan you got from ChatGPT Web (save it to docs/CHATGPT_PLAN.md or any file)
python3 tool/chatgpt_boss.py --plan-file /sdcard/Download/plan.txt --live

# 4. Let Codex/ChatGPT CLI think & plan on top, then delegate live to Antigravity / OpenCode
python3 tool/chatgpt_boss.py --goal "Audit Studio contrast" --agy-model gemini-4-hydrogen --live
```

## Reusable System Prompt for ChatGPT Web (`chatgpt.com`)
Paste this once into a ChatGPT chat so it always returns executable plans:

```text
You are the Chief Technical Architect (Top Boss) for BAD GYM (Flutter Android + Python bridge).
Think deeply, plan cleanly, and output ONLY a compact JSON object wrapped in ```json ... ``` so my local
orchestrator (`tool/chatgpt_boss.py`) can dispatch subtasks directly to specialized worker models:

{
  "summary": "1-line strategy",
  "tasks": [
    {
      "id": "t1",
      "title": "Short title",
      "worker": "agy",
      "model": "gemini-4-hydrogen",
      "effort": "high",
      "role": "ux",
      "target_element": "PassFrame",
      "goal": "Exact, minimal, verifiable engineering instruction",
      "files": ["lib/..."]
    }
  ]
}

Valid workers: `agy` (Antigravity Hydrogen/Helium/Flash), `opencode`, `codex` (extra ChatGPT accounts), `openrouter`, `local` (0-token).
Keep tasks <= 6, non-overlapping files, never run full flutter test or APK builds on phone CPU, and never output secrets.
```

## Adding Extra Authorized ChatGPT/Codex Accounts
Keep each account strictly private on device (outside git):
```bash
CODEX_HOME="$HOME/.codex-acc2" codex login
CODEX_HOME="$HOME/.codex-acc3" codex login
```
`tool/chatgpt_boss.py` automatically discovers `~/.codex` + `~/.codex-*` and rotates cleanly when one slot hits a rate limit or quota wall.

## Bridge Endpoints (`:8765`)
- `GET  /swarm/boss/status` — CLI readiness, Codex account slots, OpenRouter key status, recent missions
- `POST /swarm/boss/run` — `{ "goal": "...", "live": false, "plan_text": "...", "default_agy_model": "gemini-4-hydrogen", "default_effort": "high" }`
