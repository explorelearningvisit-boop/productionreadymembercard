# Cloud <-> Mobile AntiGem Continuity & Execution Affinity Protocol

This protocol guarantees that **Phone AntiGem** and **Codespace Cloud AntiGem** share full project & session context without mix-ups, lost progress, or wasted mobile internet data.

## 1. Execution Affinity (No Mix-Match)
- **Mobile AntiGem (Phone)**: Any command given here executes **on Phone** (unless the user explicitly says `"cloud"` / `"cloud par karo"`). Opening Mobile AntiGem **never** auto-pulls heavy DBs from Codespace over mobile data.
- **Cloud AntiGem Web / Cloud HUD (`:1270`)**: Any command given on Cloud Web executes **only on Codespace** (`glowing-funicular-6v4j7vvwgxq6fx54p`).
- **Offline / Auto-Stop Failover**:
  - If the Phone loses internet while Codespace is working, Codespace continues, finishes the job, writes the state to `docs/CLOUD_MOBILE_HANDOFF.json` + `docs/AI_WORK_LOG.md`, pushes `[skip ci]` to GitHub, and auto-stops cleanly (`monitoring/auto_stop_guard.py`).
  - If Codespace stops and the user continues on Phone (e.g., on Wi-Fi), the Phone agent pulls `git pull` + `docs/CLOUD_MOBILE_HANDOFF.json` and resumes from the exact `next_steps` without losing context.

## 2. Sync Commands (Explicit / Wi-Fi Safe)
- **Phone -> Cloud (Full Cache & Session Sync)**:
  `bash scripts/sync-phone-sessions.sh`
  Streams all Antigravity conversations (large `>=64MB` DBs individually so SSH never drops), `opencode.db` (`v2.4.3`), Codex SQLite/sessions, Claude sessions, `.user_uploaded` media, and all 97 skills to Codespace.
- **Cloud -> Phone (Lightweight Drawer & Summary Pull)**:
  `bash scripts/sync-cloud-to-phone.sh`
  Pulls updated `conversation_summaries.db`, small changed `.db`s (`<32MB`), `brain/` summaries, Codex index, and `.antigem/memory` from Codespace back to Phone when run manually or on Wi-Fi.

## 3. Mandatory Agent Boot Check
All AI tools (Gemini, Codex, OpenCode, Claude) check `docs/CLOUD_MOBILE_HANDOFF.json` + `docs/AI_LIVING_CONTEXT.md` + tail of `docs/AI_WORK_LOG.md` at startup, and update `tool/handoff_sync.py` at major handoff points.
