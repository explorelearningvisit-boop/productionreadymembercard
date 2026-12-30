# BAD GYM Master Orchestrator, Multi-Agent Swarm & Zero-Bill Architecture Plan

> **Permanent Boot Authority**: Every AI agent (Antigravity, AntiGem, Codex, Gemini, Claude, OpenCode) must sync this file alongside `AGENTS.md` and `tool/ai_repo_db.py` before proposing edits or spawning subagents.

## 1. Zero-Bill GitHub Free Lock Policy (Strict Cost Shield)
- **Repository Visibility**: Keep `explorelearningvisit-boop/productionreadymembercard` **Public** (`isPrivate: false`) so GitHub Actions CI minutes remain **unlimited and $0.00**.
- **Metered vs Included**: GitHub Free shows gross metered usage (e.g. `$26.97`) matched 1:1 by "Current included usage" (`$26.97`, `$0.00` due). Always configure Billing Budgets (`Actions = $0`, `Codespaces = $0`) to prevent accidental charges.
- **Codespaces Shutdown Rule**: Codespaces remain **Shutdown** by default; prefer phone Termux AntiGem + Wi-Fi Bridge (`127.0.0.1:8765`) + Free GitHub Actions CI.
- **CI Storage Hygiene**: Docs/planning/index commits use `[skip ci]` (and `paths-ignore: ['docs/**', '*.md']` in `.github/workflows/android-build.yml`), and transient CI artifacts keep tight `retention-days` (`1–3` days) within free storage quotas.

## 2. App Versioning & Naming Standard
- Launcher display name (`android/app/build.gradle.kts`): **`"${flutter.versionCode} BADGYM"`** (e.g. **`279 BADGYM`** — build number always FIRST so the installed APK version is immediately unmistakable on the home screen and badge).
- Never claim APK install without verifying `dumpsys package` or reporting `INSTALL_FAILED_USER_RESTRICTED` + `termux-open` staging honestly.

## 3. Canva-First × Translucent Liquid Glass Studio UX
- **Non-Blocking Canvas-First Workspace**:
  - Top global workspace bar (`CanvaTopWorkspaceBar`): Resize/Zoom (`Auto · 100%`), Edit/Tap, Undo/Redo, **Pin AI**, **AI**, Export, **Clean/Pro**, Done.
  - Element selection opens **CanvaContextualActionBar** (`Edit | R:0 | Glow/Fill | Blur/Opacity | TextFX | Position | Flip | Delete`) and focused single-tool Liquid Glass bottom trays (`canva-focused-tray`, `~115–145dp` height) — never obscuring the upper dashboard cards with 40-button modals unless the user explicitly enables legacy `Pro`.
  - Pinch-to-Zoom (`0.45x – 3.5x`) via `InteractiveViewer` lets users zoom out cleanly while editing lower cards.
- **Canva Liquid Glass Design Tokens** (`features/canva_shell/canva_theme.dart`):
  - Frosted `BackdropFilter(sigma: 16)` + luminous white rim (`0x99FFFFFF`) + `#00C4CC -> #7D2AE8` gradient CTAs + `#8B3DFF` violet selection ring & corner handles.

## 4. Pinterest → Multi-Subject PNG Asset Pack & AI Reconstructor
- (`features/pinterest_ai/pinterest_ai_extractor_sheet.dart` + `tool/studio_bridge_server.py`):
  - `Open Pinterest` launches logged-in browser/app; `Scan Pins` watches `/sdcard/Pictures/Pinterest`, `/sdcard/Pictures/BADGYM_Studio`, `/sdcard/Download`, and `/sdcard/Download/BADGYM_ASSETS_INBOX/`.
  - `Overlay: ON/OFF` + `0%..100%` opacity + `Split ✓` wipe super-imposes reference pins directly on top of the live dashboard canvas.
  - Multi-subject PNG extraction uses background Termux AntiGem Bridge (`POST /pinterest-extract` on `127.0.0.1:8765`, runs even with AntiGem minimized) OR on-device Google ML Kit `MlKitSubjectSegmenter.segmentMultipleSubjects` fallback, outputting transparent PNG layers + 3 theme/glass/border variations.

## 5. Embedded Live Agent Inside Studio (`127.0.0.1:8766`)
- (`features/agent_runtime/agent_live_runtime.dart` + `tool/agent_app_ctl.py`):
  - Loopback HTTP server inside Studio Edition (`!kIsUserEdition`, auto-skipped in headless `flutter_test`) providing:
    - `GET /agent/inspect` -> full live `dp` widget rects, theme, overrides, shapes, and `FlutterError` log without reading monolith source files.
    - `POST /agent/dp-edit` -> `<5ms` 1-1dp coordinate, border, radius, glass, color, and TextFX live mutations.
    - `POST /agent/ui-action` -> control bars, drawers, selection, zoom, undo/redo.
    - `POST /agent/self-test-all` -> autonomous non-destructive whole-app tool & slider stress test restoring user state cleanly afterward.

## 6. Multi-Agent Swarm & SQLite Self-Optimizing Context
- Assign parallel subagents strictly non-overlapping feature folders under `lib/studio_editor/features/<feature>/`.
- Keep `.antigem/repo_knowledge.db` (`tool/ai_repo_db.py`) updated with `assets_detailed` (which image belongs where and why), `slider_audit` (`0` unwired target), `git_history`, and `owner_memory_timeline` (normalizing rough voice-dictated commands into durable technical preferences via `tool/ai_harness.py`).
