# BAD GYM · Living AI Context & Implementation Memory
> Read this **Tier 1** file first (<600 tokens). Run `python3 tool/ai_context_sync.py` for live state, then read `docs/MASTER_DEEP_ENGINEERING_PLAN.md` (full b312+ architecture, Local Brain SQLite trainer, Alpha/Beta security & future-change map), `docs/OWNER_MINDSET_AND_NOCA_PROMPT.md`, `docs/AI_WORK_LOG.md` (tail), `DESIGN.md` (2026-12-24), `docs/ECOSYSTEM_REDESIGN_PLAN.md`, and `docs/studio_audit/TOOL_REGISTRY.md`. Need deeper invariants? Read **Tier 2** `docs/AI_DISTILLED_KNOWLEDGE.md` before falling back to Tier 3 archives (`docs/IMPLEMENTATION_PROGRESS.md`, `docs/CHAT_HANDOFF.md`). Wait on CI only via zero-token `bash tool/ci_watch_and_stage.sh <run_id>`.

## 1. Product & Visual Rules
- **App**: BAD GYM Member Intelligence (`com.badgym.bad_gym_member_intelligence`), Flutter Android, branch `grok/purple-neon-member-dashboard`. Active default theme (`2026-12-25` owner override): `Neon Leather Cyber` (`PosterStyleKind.neonLeatherRibbon`), preserving `Training Floor Graphite` and all selectable presets.
- **Single APK Output Folder**: `/sdcard/Download/BADGYM_APP/bad-gym-latest.apk` + `bad-gym-latest.apk.sha256` + `BUILD_INFO.txt`.
- **Persistent Asset Vault**: `/sdcard/Download/BADGYM_ASSETS_INBOX/` (`shared_vault/`, `gallery_selected/`, `drop_here/`, `from_chat/`, `from_github_assets/`). Never delete during cleanup.

## 2. Architecture & Feature Map
- `lib/screens/member_dashboard_screen.dart`: Main dashboard (`CheckIn`, `Freeze`, `Profile`, `Hero:Art`, `Payment`, `Membership`, `Attendance`, `Workout`, `Body`, `Attend:Art`, `Workout:Art`, quick `[AI]` & `[🎙️]` overlay pills).
- `lib/studio_editor/studio_models.dart`: Immutable `DESIGN_IR` (`ElementOverride`, `ExtraImageLayer`, `StudioShape`, `StudioDesignTheme`, `kBundledStudioAssets`, per-corner radius, blend modes, gradient stops, Framer spring physics `springStiffness`/`springDamping`, Spline 3D tilt/depth/sheen, Figma pen `penSmooth`/`shadowBlur`).
- `lib/studio_editor/studio_controller.dart`: `LayoutDebugController` (`addPenPointAtCanvas`, `setPenDrawMode`, `setPenSmooth`, undo/redo, JSON export/import).
- `lib/studio_editor/studio_bridge_lint.dart`: `StudioLintEngine` + `StudioBridgeEngine` (`kElementSourceRegistry`, `autoCorrectCommand`, `exportScopedElementContext`, atomic `applyPatch` supporting `move`, `resize`, `setText`, `setClip`, `autoFixContrast`, `setStyle`, `setTypography`, `setImageFx`, `setBgImage`, `setImage`, `setMotion`, `setSpring`, `setTheme`, `addShape`).
- `lib/studio_editor/studio_ai_copilot.dart`: `StudioAiCopilotEngine` — Concurrent non-blocking multi-job runner, 2.5s duplicate-prompt guard, `chunked`-safe `contentLength` HTTP client, rated model catalog (`Gemini 4 Hydrogen ★9.9`, `Gemini Helium ★9.7`, `Codex GPT-6 Luna ★9.6`, `Gemini 3.8 Flash ★9.5`, `DeepSeek V4.1 Free ★9.4`, `GPT-6 Astra Turbo ★9.3`), capacity controls (`Low..Max/Ultra`, `Turbo`, `Full Access`).
- `lib/studio_editor/studio_collab.dart`: `StudioCollabEngine` — Visible animated AI Mouse Cursor (`executeAnimatedCursorOps`, target-guided movement, hover/drag feedback) + WebSocket `/collab` room sync + Canva-style Team Audit approve/revert.
- `lib/studio_editor/studio_widgets.dart`: Frosted high-contrast Studio Toolbar, Figma Bezier Pen vector painter & clipped vector image/asset layers, `_AiCopilotDrawerPanel` (`Send ➤` always enabled, Voice sync, Rated Models, HUD, AI Mouse toggle, Art Fine-Tune, Live Code+Push, Finalize+Build APK).
- `tool/studio_bridge_server.py`: Detached Termux Bridge (`http://0.0.0.0:8765`, `v6`) with persistent single OpenCode session (`BAD GYM · AntiGem Live Copilot`), rolling compressed history in `.antigem/studio_context_history/`, zero-token chat fast-path, `/models`, `/telemetry`, `/run`, `/code-task`, `/image-task`, `/build-apk`, and WebSocket `/collab`.
- `android/.../MainActivity.kt` & `AiAlertEngine.kt`: Native `SpeechRecognizer` (settled once per session) + custom synthesized notification tone/vibration.

## 3. Recent Live Milestones (Auto-Updated)
<!-- AI_WORKLOG_LATEST -->
- Last work-log update: 2027-01-01 21:10:47 IST
- Full append-only record: `docs/AI_WORK_LOG.md`
- Latest event: human_audit_fix_v317 — 317 BADGYM: Resolved all 10 live human-tap defects (DEF-01..DEF-10) via 4 parallel subagents: dark pass Pay+Promo contrast, docked Store View Plan pill, fixed Properties height & Wrap pills, DragBar/Telemetry HUD non-clipping, Glass Frost/Intensity labels, Layers 5 vs Omnibar clearance, compact/dismissible AI MANAGER HUD, healthy Gemini+Nemotron defaults & quota cooldowns, and Crawler/Live Vision labels.
- The chat runtime cannot expose other chats or every tool/model invocation automatically; agents append events with `python3 tool/ai_worklog.py ...` after each meaningful action and at handoff.
<!-- /AI_WORKLOG_LATEST -->
- **b179**: Linked AntiGem Termux CLI tools (`opencode`, `codex`, `claude`, `gh`, `git`), fixed frost-glass button contrast & `Gemini 3.8 Flash`.
- **b182**: Added AntiGem 400-model cockpit (`Gemini 4 Hydrogen`, `Gemini Helium`), Thinking/Turbo/Full-Access/Memory HUD, Art Re-Gen & Auto-APK pipeline.
- **b183**: Fixed chunked POST `HTTP 400` (`contentLength` + `_read_body`), pinned single persistent OpenCode session + rolling context compression, rated models (`★9.9`), clear `Send ➤`, `autoCorrectCommand`, Figma cubic Bezier Pen Tool.
- **b184**: Eliminated duplicate voice submission, expanded action detector (`graphics`/`asset`/`background`/`integrate`), added real `setBgImage`/`setImage`/`setSpring` ops + animated AI Mouse Pointer on active target cards, unlocked concurrent non-blocking `Send ➤`/Voice multi-job queue, detached `start_bridge.sh` session survival, and enforced APK folder + sound/vibration alerts.
<!-- AUTO_LIVE_LOG -->
- [2026-12-20 23:52] `Canvas`: kya tum dekh sakte ho mere asset pack se graphics background mein integrate karo -> AntiGem Applied 2 ops on Canvas (google/gemini-4-hydrogen) (2 ops)
- [2026-12-20 23:53] `CheckIn`: kya tum dekh sakte ho mere asset pack se graphics background mein integrate karo -> AntiGem Applied 2 ops on CheckIn (google/gemini-4-hydrogen) (2 ops)
- [2026-12-21 00:07] `Canvas`: take control my dashboard and fix all ui ux issue according to your observation live here  -> AntiGem Applied 1 ops on Canvas (google/gemini-4-hydrogen) (1 ops)
- [2026-12-21 00:07] `Canvas`: take control my dashboard and fix all ui ux issue according to your observation live here  -> AntiGem Applied 1 ops on Canvas (google/gemini-4-hydrogen) (1 ops)
- [2026-12-21 00:07] `Canvas`: take control my dashboard and fix all ui ux issue according to your observation live here  -> AntiGem Applied 1 ops on Canvas (google/gemini-4-hydrogen) (1 ops)
- [2026-12-30 22:12] `PassFrame`: Compare the attached owner-approved Studio reference with the live PassFrame state in Targ -> [opencode · opencode/muse-ember-1.1-free] Live PassFrame has no border override (borderWid (1 ops)
