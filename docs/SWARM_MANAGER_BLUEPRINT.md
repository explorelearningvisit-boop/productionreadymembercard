# BAD GYM Ultra-Swarm: Dormant Bot Army, Manager Orchestrator & Multi-Account Failover Blueprint

> **Status**: Planning blueprint (`Phase 1` ready on owner approval). Respects `docs/ZERO_WASTE_TOKEN_PROTOCOL.md`, Zero-Bill GitHub Free Lock, and `AGENTS.md` safety rules.

## 1. Reality-First Core Architecture (Zero Idle Cost)
An Android phone cannot run 1,000 active LLM processes simultaneously. True enterprise-grade swarm engineering achieves the **power of 1,000+ bots at near-zero RAM/CPU/token cost** using a **3-Tier Dormant Lifecycle**:

```mermaid
flowchart TD
    User["Ashwani (Voice / Tap / Pinterest)"] --> Mgr["Manager Bot (Orchestrator & Governor)"]
    Mgr --> Budget["Resource & Credit Guard (RAM / Disk / Battery / Provider Quota)"]
    Budget --> Tier1["Tier 1: Dormant Blueprint Registry (SQLite, 1000+ templates, 0 RAM / 0 Token)"]
    Tier1 -->|Wake on Demand| Tier2["Tier 2: Local Zero-Token Micro-Crawlers (Dart/Python, 5-50ms, 100s in parallel)"]
    Tier1 -->|Wake Strictly Bounded 1-4| Tier3["Tier 3: Multi-Provider LLM Workers (3x AntiGem/AGY, OpenCode, OpenRouter)"]
    Tier2 --> Verifier["Verifier & Approval Gate (Self-Test / Screenshot / Diff)"]
    Tier3 --> Verifier
    Verifier -->|PASS -> Sleep| Tier1
    Verifier -->|Quota Low / 429 / Timeout| Failover["Handoff Checkpoint -> Next Healthy Provider Slot"]
    Failover --> Tier3
    Verifier --> UI["Studio Live Drawer & Proactive Companion Card"]
```

- **State Machine per Bot**: `DORMANT` (stored as compact JSON/SQLite row) -> `QUEUED` -> `ACTIVE` -> `VERIFYING` -> `HANDOFF` (if quota/error) -> `DORMANT` (state checkpoint saved, memory freed immediately).
- **No Uncontrolled Loops**: Every spawned bot has strict `max_steps`, `max_tokens`, `timeout_sec`, and `ttl_sec` (auto-sleep if idle or stalled).

## 2. Bot Hierarchy & Specialized Roles
| Layer | Role / Bot Family | Cost Tier | Exact Responsibility |
|---|---|---|---|
| **Command** | `ManagerBot` | Local + optional LLM | Breaks owner goal into DAG subtasks, wakes only needed bots, monitors progress, approves/retries once, summarizes in Hindi. |
| **Governor** | `ResourceGuardBot` | Local (`0` token) | Watches phone RAM, free disk (`>= 1.2 GB` floor), battery/thermals, and per-provider API quota; pauses/throttles heavy spawns. |
| **Governor** | `CreditFailoverBot` | Local (`0` token) | Tracks health, `429` cooldowns, estimated remaining credit/daily quota across all provider slots; checkpoints & hands off tasks seamlessly. |
| **Studio QA** | `LayoutCrawler` / `OverlapBot` / `ViewportBot` | Local Dart (`:8766`) | Scans live `dp` rects across `320/360/390dp`, flags `ZERO_SIZE`, clipping, rail collisions, overflow. |
| **Visuals** | `AssetCrawler` / `AlphaHaloBot` / `ContrastBot` | Local Dart/Python | Checks image loads, alpha margins, WCAG contrast ratios, missing cutouts, duplicate SHA hashes in `PulseVault`. |
| **Tooling** | `ToolProbeCrawler` / `SliderAuditBot` | Local Dart (`:8766`) | Non-destructive self-test of Canva rail tabs, `Glass·FX`, `TextFX`, `Undo/Redo`, shapes, zoom, and `slider_audit` (`0` unwired). |
| **Design AI** | `PinterestCompanionBot` | Local + LLM (opt-in) | Watches authorized pin inbox (`/sdcard/Pictures/Pinterest`, Gallery, URL), learns Ashwani's taste from `owner_memory_timeline`, proactively asks concise Hindi action choices (*Extract PNG? Transparent? Upscale? Build Same UI/UX?*). |
| **Design AI** | `SubjectExtractorBot` + `UpscaleBot` | ML Kit / Termux PIL | Multi-subject transparent PNG cutouts, tight bbox crop, aspect-ratio preserve, optional 2x Lanczos upscale & color/border DNA extraction. |
| **Research** | `SkillScoutBot` | Web/Docs (bounded) | Searches official docs & **license-verified open-source** Flutter/Dart UI, motion, shader, and UX references; records attribution & converts patterns into **native Flutter blueprints** (never copies proprietary/paid source or violates access controls). |
| **Toolmaker** | `BlueprintForgeBot` | LLM + Local CI | Turns approved repeatable workflows into modular `lib/studio_editor/features/<feature>/` widgets or `tool/` scripts + focused widget tests + SQLite index entries. |
| **Safety** | `MemoryDistillerBot` | Local Python | Compresses completed runs into `docs/AI_WORK_LOG.md`, `owner_memory_timeline`, and `docs/AI_HARNESS_PROFILE.json` (`[skip ci]`). |

## 3. Multi-Account Provider Slots & Safe Failover Ledger
Stored locally (gitignored `.antigem/provider_pool.json` — **NEVER commit raw API keys/tokens to GitHub**; keys stay inside AntiGem Settings / CLI auth stores / env vars):

| Slot ID | Provider / CLI | Primary Strengths | Failover Trigger |
|---|---|---|---|
| `antigem_slot_1` | AntiGem / Antigravity Account #1 | Complex architecture, Vision, Orchestration | `quota_low` / `429` / `timeout` -> handoff to `slot_2` |
| `antigem_slot_2` | AntiGem / Antigravity Account #2 | Overflow UI / Refactor / Multi-file coding | `quota_low` / `429` / `timeout` -> handoff to `slot_3` |
| `antigem_slot_3` | AntiGem / Antigravity Account #3 | Reserve complex tasks & verification | `quota_low` / `429` / `timeout` -> handoff to `opencode` |
| `opencode_pool` | OpenCode CLI (DeepSeek / Muse Ember / free tier) | Fast code patches, drafts, summarization | Error/limit -> `openrouter_pool` |
| `openrouter_pool` | OpenRouter Gateway | Fallback specialist models (budget-capped) | Budget cap hit -> `local_zero_token` |
| `local_zero_token` | On-device Dart `:8766` + Python/PIL/SQLite + ML Kit | Infinite free crawlers, audits, cutouts, indexing | Always available (`$0.00`) |

### Seamless Handoff Contract (Survives Account Exhaustion)
When a bot detects `remaining_pct <= 10%` or HTTP `429` / quota error:
1. Write compact checkpoint JSON (`task_id`, `goal`, `completed_steps`, `next_step`, `touched_files`, `last_error`) into `.antigem/swarm_checkpoints/<task_id>.json`.
2. Mark slot `COOLDOWN` with retry-after timestamp inside `provider_quota_ledger`.
3. `ManagerBot` selects next healthy slot matching required capability (`vision`, `code`, `fast_text`, `local`).
4. Notify owner gently via Hindi toast/AI Alert (`"Account 1 quota कम था -> काम Account 2 / OpenCode को हैंडओवर किया गया"`).

## 4. Proactive Pinterest Companion ("Ashwani Mindset" Loop)
- Uses **authorized** inbox sources only (`/sdcard/Pictures/Pinterest`, Gallery picker, pasted URL, or owner-approved Browser MCP tab).
- Scores visual traits against `owner_memory_timeline` (Liquid Glass, Canva clean dock, high-contrast emerald/cyan/violet accents, 3D product cutouts with zero text collision).
- Pops a **compact, non-blocking floating Liquid Glass bubble** offering 1-tap actions:
  1. `Extract PNG Cutouts` (ML Kit multi-subject -> `shared_vault/`)
  2. `Crop & 2x Upscale`
  3. `Match Colors & Glass` (preview overlay + split-wipe compare)
  4. `Generate Variations` (Exact / Liquid Glass / High-Contrast Glow)
  5. `Skip` (learns avoided pattern into `owner_memory_timeline`!)

## 5. High-Value Extra Advancements (Senior Engineer Upgrades)
1. **Per-Bot ROI & Token Scorecard**: Logs `tokens_used`, `wall_ms`, `defects_found`, and `owner_accepted` in SQLite — auto-demotes noisy bots and prioritizes high-signal ones.
2. **Dead-Letter Queue & Deterministic Replay**: Failed bot jobs save exact inputs so a bug can be replayed offline without burning tokens again.
3. **Human Approval Gate**: Any bot wanting to push code, delete assets, install packages, spend credits, or adopt a new external skill MUST pause for owner approval (`Approve / Reject`).
4. **Blueprints Over Raw Cloning**: Instead of scraping/cloning copyrighted Adobe/XD/Premiere proprietary code, `SkillScoutBot` extracts **open-source UX interaction specs & CSS/motion principles** (license-checked MIT/Apache/BSD) and synthesizes original native Flutter components.
5. **Dual-Side Bridge**: Runs cleanly on **Phone Termux + Studio `:8766`**, with optional dispatch to Free Public **GitHub Actions CI** for full tests/ARM64 APK builds (Codespaces stays `Shutdown` by default for `$0.00`).
6. **Zero-Waste Nightly/On-Demand Hygiene Bot**: Flags bloated logs, unused duplicate assets (SHA hash), stale `$TMPDIR` files, and `slider_audit` regressions.

## 6. Phased Implementation & Verification Plan
- **Phase 1 — Dormant Registry + Manager Engine + Quota/Failover Ledger (Local Zero-Token)**
  - Build `tool/swarm_manager.py` + SQLite tables (`bot_registry`, `provider_slots`, `swarm_jobs`, `swarm_checkpoints`, `bot_scorecard`) with 50+ pre-seeded dormant micro-bot blueprints (extensible to 1,000+ with 0 idle RAM).
  - Real failover simulation unit tests (`account_1` low credit -> checkpoint -> `account_2` -> `opencode` -> `local_zero_token`).
- **Phase 2 — Live Studio `:8766` Integration & Visual Manager Console**
  - Add `Dormant/Active/Handoff` Manager Console + Provider Health strip inside `lib/studio_editor/features/agent_runtime/` (clean Liquid Glass card, no monolith edits).
  - Wire `GET /agent/swarm/status` & `POST /agent/swarm/dispatch`.
- **Phase 3 — Live Multi-CLI Adapter (Authorized Accounts)**
  - Connect `antigem_slot_1..3`, `opencode`, and `openrouter` slots via documented local CLI/auth configs (owner configures logins/keys privately — zero secrets in repo).
- **Phase 4 — Proactive Pinterest Companion Bubble**
  - Watch `Pictures/Pinterest` / `BADGYM_ASSETS_INBOX` when Studio is open, score against `owner_memory_timeline`, pop compact Hindi choice chip, and record `Accepted / Skipped` feedback automatically.
- **Phase 5 — Safe SkillScout & Blueprint Forge**
  - License-checked OSS/docs pattern discovery -> draft Flutter feature blueprint -> human approval -> `lib/studio_editor/features/<name>/` + focused test + CI verify.

## 7. Security & Honesty Boundaries
- Never commit API keys, OAuth tokens, or session cookies (`.antigem/provider_pool.json` is gitignored).
- Never bypass provider rate limits, CAPTCHAs, paywalls, or anti-bot walls.
- Never copy proprietary copyrighted source code from paid tools or unlicensed repos; preserve attribution for OSS code.
- Always report live phone vs CI vs simulated test status honestly.
