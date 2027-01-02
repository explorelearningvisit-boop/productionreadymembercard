# BAD GYM — Distilled AI Knowledge & Archive Index (Tier 2)

> **Purpose**: Extracted, high-signal project memory consolidated from legacy specs, chat handoffs, and `docs/IMPLEMENTATION_PROGRESS.md` (132 KB). Read **Tier 1** files first; read this **Tier 2** file next; open **Tier 3 archive** files only if a specific historical commit (`b1`–`b240`) is needed.

---

## 1. Tiered Context Reading Order (All AI Tools)
Run `python3 tool/ai_context_sync.py` first for a live 1-second snapshot before opening docs.

1. **Tier 0 (Rules & Entry Points)**: `AGENTS.md` (mirrored by thin pointers in `CLAUDE.md`, `GEMINI.md`, `.github/copilot-instructions.md`).
2. **Tier 1 (Latest Compact State — Always Read First)**:
   - `docs/AI_LIVING_CONTEXT.md` — active architecture map, live endpoints, latest ledger pointer.
   - `docs/AI_WORK_LOG.md` (last ~30 lines) — append-only cross-agent log of recent edits, tests, CI, and phone status.
   - `DESIGN.md` (top 2026-12-24 section) + `docs/ECOSYSTEM_REDESIGN_PLAN.md` — active design direction & remaining `P0`–`P6` stages.
   - `docs/studio_audit/TOOL_REGISTRY.md` — verified vs partial/unverified Studio controls.
3. **Tier 2 (Distilled Invariants & History — Read This File)**:
   - `docs/AI_DISTILLED_KNOWLEDGE.md` — durable bug fixes, toolchain constraints, OSS packages, and archive map.
4. **Tier 3 (Deep Archive — Fallback ONLY if Tier 1 + Tier 2 lack what you need)**:
   - `docs/IMPLEMENTATION_PROGRESS.md` (exhaustive `b1`–`b240` chronological engineering log)
   - `docs/CHAT_HANDOFF.md` & `AI_HANDOFF.md` (earlier December 2026 session logs)
   - `docs/PRO_STUDIO_MASTER_ROADMAP_2026-12-17.md`, `docs/CANVA_STUDIO_ARCHITECTURE_AND_GAP_AUDIT.md`, `docs/STUDIO_FEATURE_ROADMAP.md`, `docs/STUDIO_FIGMA_XD_ROADMAP.md`
   - Superseded visual specs (`BADGYM_EMERALD_PEARL_*`, `BADGYM_PINK_PEARL_*`, `BADGYM_WINE_PEARL_*`, `PIXEL_PERFECT_*`)

When an AI finishes a major phase or uncovers a new permanent root cause/lesson, distill it here (short bullet) and log the event via `python3 tool/ai_worklog.py` so future AI tools never have to scan raw archives.

---

## 2. Zero-Token CI, Build & Phone Environment Rules
- **NEVER Run Full Test Suites on Phone CPU/proot (Owner Directive — 2026-12-26)**: Running full `flutter test` (`layout_debug_inspector_test.dart` + `widget_test.dart`, etc.) on the phone's proot ARM64 CPU takes **30 minutes to 4–5 hours** vs **~1m20s** on GitHub Cloud CI! **DO NOT run full `flutter test` suites locally on the phone.** Keep phone checks strictly to fast `dart format` (~5s) and/or `flutter analyze` (~30s) when needed, and immediately push to `grok/purple-neon-member-dashboard` + `user-member-app` so GitHub Actions Cloud Runners (or a 2-core Codespace burst) execute all widget tests and ARM64 builds cleanly in ~1–3 minutes.
- **No LLM CI Polling**: NEVER waste AI turns or tokens polling `gh run watch` interactively. Always launch `bash tool/ci_watch_and_stage.sh <run_id>` in Termux. It polls silently in pure Bash, verifies `latest-qa` SHA-256, runs `tool/clean_install_apk.sh`, updates `docs/AI_WORK_LOG.md`, and exits once so the AI wakes up a single time.
- **No Heavy Local Release Builds on Phone**: Android Gradle/NDK r28c/Platform 35 caches exhaust phone `/data` storage (learned during `b239`, ~8.8 GB tight budget). Rely on GitHub Actions (`android-build.yml`) or a 2-core Codespace for full `flutter test` and ARM64 release QA APKs.
- **Single APK Folder & Xiaomi Retry Rule (Confirmed 2026-12-17 & 2026-12-25)**: `/sdcard/Download/BADGYM_APP/bad-gym-latest.apk` (+ `.sha256` + `BUILD_INFO.txt`). Always run `bash tool/clean_install_apk.sh --clean-only` before downloading. On this Xiaomi MIUI device, the **1st `pm install` attempt** for both `com.badgym.bad_gym_member_intelligence` and `com.badgym.runner_hud` (`bad-gym-runner-hud.apk`) frequently fails with `"App not installed"` or transient `INSTALL_FAILED_USER_RESTRICTED` and **succeeds cleanly on the 2nd/3rd `pm install -r -d` retry** (`verified 2026-12-25: Runner HUD failed 1st try -> Success on retry`). Never uninstall an existing app before retry; retry in-place `pm install -r -d` up to 3 times cleanly, then open once via `termux-open` only if all retries still require manual confirmation.
- **Permanent Phone Asset Vault**: Never delete `/sdcard/Download/BADGYM_ASSETS_INBOX/` (`shared_vault/`, `gallery_selected/`, `drop_here/`, `from_chat/`, `from_github_assets/`, `AI_DESIGN_MEMORY/`) or `/sdcard/Pictures/BADGYM_Studio/`. Sync new user assets via `bash tool/sync_shared_vault.sh`.

---

## 3. Distilled Engineering Invariants (Never Regress These)
- **Visual Authority Precedence**: `2026-12-25` owner override (`Neon Leather Cyber` in `DESIGN.md` & `kBuiltinDesignThemes`) supersedes `Training Floor Graphite` (`2026-12-24`) and earlier defaults (`Emerald + Pearl`, `Neon Iron`, `Organic x ZERO`) as the default dashboard appearance, while **preserving** `Training Floor Graphite`, all selectable theme presets, owner-uploaded assets, `BADGYM_STUDIO_SPEC.json`, and data contracts.
- **No Overflow / Safe Scrolling**: Primary mobile target is `360dp` (support `320`, `360`, `390`, `393`, `412`, `430dp`, tablet split, desktop). Never shrink primary KPI/pass data to hide overflow.
- **Studio Hit-Testing & Clip Parity**:
  - `Crop X / Y / Zoom` must transform the inner `:Art` image slot (`applyStudioImageFx`), NOT the outer frame.
  - Switching Editing Mode ON/OFF and `Clip` vs `Overflow` must preserve identical layout geometry (`clipInside` parity fix from `b61`/`b101`).
  - Use `BoxFit.cover` (avoid `BoxFit.fill` distortion) on `Payment` and `CheckIn`/`Freeze` banners.
  - Floating Studio `Glass xx%` opacity slider (`10–92%`, `14%/34%/68%` presets from `b239`) syncs with the dashboard's Purely Glass KPI material and per-element `glassOpacity`.
- **Bridge Server & AI Copilot (`tool/studio_bridge_server.py` + `studio_ai_copilot.dart`)**:
  - Dart HTTP POSTs must set explicit `contentLength` so Python `BaseHTTPRequestHandler` avoids `HTTP 400` on chunked encoding (`b183`).
  - Keep a single persistent OpenCode session (`BAD GYM · AntiGem Live Copilot`) with rolling compressed context rather than spawning orphaned chats (`b183`).
  - Guard duplicate voice/prompt triggers (`2.5s` dedupe window) and run concurrent non-blocking jobs cleanly (`b184`).
- **Active Flutter & Native Studio Packages (`pubspec.yaml`)**:
  - Visual/Graphics/Motion: `pro_image_editor`, `native_cutout`, `flutter_onnxruntime`, `flutter_litert`, `flutter_shaders_ui` (`shaders/studio_photo_grade.frag`), `flutter_glass`, `flutter_neumorphic_plus`, `path_editor`, `full_svg_flutter`, `flutter_svg`, `rive`, `lottie`, `flutter_animate`, `mesh_gradient`, `fl_chart`, `lucide_icons_flutter`, `video_ultra_player`.
  - Pure Flutter / native Android only — **never** add React, Next.js, Tailwind, Vite, GSAP, or npm runtime dependencies.
- **CI/Test Truthfulness**: Never claim device visual QA without an actual screenshot or verified `dumpsys package` output after install. Record every failure, skip, or pending device check honestly in `docs/AI_WORK_LOG.md`.
- **GitHub Codespaces ~30 hrs/mo Quota**: Never leave any Codespace `Active` idle. Always pre-plan edits, use Codespaces in short ~5-minute bursts, and immediately stop it (`Stop codespace` at `https://github.com/codespaces`) after the task ends.

---

## 4. Resolved Technical Pitfalls & Debugging Playbook (Added 2026-12-26)
Documented so future AI tools solve these in seconds instead of debugging repeatedly:

1. **Test Isolation (`resetAll()` vs `_enabled`)**:
   - *Symptom*: Sequential widget tests fail to open `_StudioInspectorPanel` (`Found 0 widgets with key ...`) when an earlier test tapped `studio-toggle-button` (`ctrl.enabled = true`). Because `ctrl.resetAll()` preserves `_enabled`, a subsequent test blindly tapping `studio-toggle-button` toggles Studio **OFF**!
   - *Solution*: In any widget test enabling Studio, guard with `if (!ctrl.enabled) { await tester.tap(...); }` so tests stay order-independent.
2. **Inspector Tab Vertical Fold & Legacy Test Hit-Testing**:
   - *Symptom*: Adding tall sliders ABOVE primary buttons inside `SingleChildScrollView` tabs (`case 3: Icon` / `case 1: Text`) pushes top action chips (like `'Remove Icon'`) below the `300dp` inspector fold, failing legacy `tester.tap()` tests without scrolling.
   - *Solution*: Put frequent top actions (Remove/Swap Grid, `Layers`, `Clip`, `T/R/B/L`, `Z-/Z+`, `Rot/Blur`) ABOVE secondary sliders or inside expandable micro-strips (`_showQuickTransformStrip`) so both humans and existing tests hit-test immediately without scrolling.
3. **Image Slot Routing for Non-`:Art` IDs (`Store:HeroImg`, `:PickArt:`, `:WeekArt:`)**:
   - *Symptom*: Selecting a newly tagged image element (`Store:HeroImg`) opens Tab 2 (`Box/BG`) instead of Tab 4 (`Img/Anim`) or hides front-image controls.
   - *Solution*: Any custom image slot pattern MUST be registered in all 3 places: `targetKindFor(id)` (`'image'`), `resolveActiveImageSlot(id)` (`'__front__'`), and `hasFront` in `studio_widgets.dart` (`case 4`).
4. **Silent Blur Blocker on KPI Cards (`kpiProtectedRoots`)**:
   - *Symptom*: Adjusting Blur on `Attend`/`Workout`/`PayKPI`/`Body` silently did nothing because an old `kpiProtectedRoots` check skipped `ov.blur > 0`.
   - *Solution*: Removed the skip block in `b256`; `ov.blur` defaults to `0.0` safely and now renders `ImageFiltered` whenever explicitly set by the user.
5. **Offline Google & Disney-Style Fonts Without Asset Bloat or Network Hang**:
   - *Solution*: Download genuine OFL static `.ttf` files from `github.com/google/fonts` (`MouseMemoirs`, `BerkshireSwash`, `CinzelDecorative`, `Fredoka`, `Bangers`, `Righteous`, `Pacifico`, `Lobster`, `PermanentMarker`, `Satisfy`, `Creepster`) directly into `assets/fonts/` (~1.2 MB total), verify TTF/OTF magic bytes (`\x00\x01\x00\x00` / `OTTO`), and declare them in `pubspec.yaml`. `tool/sync_user_branch.py` automatically strips heavy fonts from `user-member-app` unless referenced.
6. **Widget-Test vs Release-APK Differences (`MediaQuery.disableAnimationsOf`)**:
   - *Solution*: Infinite motion loops (`_StudioMotionLoopLayer`, `StudioAnimWrapper`) must always check `MediaQuery.maybeDisableAnimationsOf(context)` and freeze on a static painted frame in reduced-motion / widget tests while running smoothly at 60fps on device.
7. **NVIDIA NOCA ARM64 on Termux (`SIGSYS`) & Multi-Modal CLI Probe Reality (`2026-12-31`)**:
   - *Symptom*: Official `noca_0.0.2_linux_arm64` Go binary crashes at startup with `SIGSYS: bad system call (faccessat2)` on Android seccomp; `opencode/nemotron-3.5-super-vl-free --file <png>` rejects images (`"I can't process image input"`).
   - *Solution*: Invoke `.noca/bin/noca` via `proot --kill-on-exit`, generate `.noca/agent.toml` pointing roles to `http://127.0.0.1:8765/v1` and `:8000/:8001/:8002`, pair `vision` with verified `gpt-6-luna` (Codex) or `nvidia-nim-vlm`, and route text/planning to `opencode/nemotron-3.5-lightning-free` / `nemotron-3.5-super-vl-free`.

---

## 5. Installed Creative, 3D & Parallax Skills Inventory (Added 2027-01-02)
Installed in both `~/.agents/skills/` (AntiGem global) and `.agents/skills/` (BAD GYM GitHub repo) from owner-selected references (`youtube.com/shorts/thmb_o36bi4` & `youtube.com/shorts/L9bPEv_N_Os`). Proactively consult these before open-ended creative, UI, motion, 3D asset, or visual decisions (always translating Flutter app features natively without adding web runtimes to `pubspec.yaml`):

| Skill | Upstream / License | Purpose & Decision Trigger | Local Runtime / Optional Deps |
|---|---|---|---|
| `antialgorithm` | `mankidev/antialgorithm` (MIT) | Break default AI clichés in UI, naming, color, posters (`scripts/seed.py`) | Python 3 stdlib works (`seed.py`, `moves.py`, `rough.py`); `check.py` needs `numpy` (`pkg install python-numpy`) |
| `scrolltide-ai-studio` | `scrolltide/ai-studio-skill` (MIT parts; `library/*.md` excluded) | Scroll-driven scenes, layered depth, self-drawing paths, checkpoint QA | Flutter native scroll/CustomPainter + `:8766`; optional web `scrollshot.mjs` needs `playwright` + `chromium` |
| `visualize` | `Aaryan1524/Visualize` (MIT) | Interactive 3D cutaway & step-through visual explainers | Node `v26.13.1` ready; optional HTML build needs `npm ci` (`esbuild`, `katex`, `three`, `puppeteer-core`, `chromium`) |
| `sprite-stacking` | `danielwh2/ply2d` (MIT) | 4-view pixel art -> rotatable 2.5D slice strips & VFX | `Pillow` installed; `views_to_slices.py`/`articulate.py`/`vfx.py` need `numpy` (`python-numpy`) |
| `nano-banana-parallax` | `google-gemini/demolab` (Apache-2.0) | 4K multi-plane transparent PNG 2.5D scroll parallax & contrast QA | Translate depth layers to Flutter `ExtraImageLayer`/scroll; optional web scripts need `@google/genai`, `playwright`, `sharp` |
| `research-visuals` | `google-gemini/demolab` (Apache-2.0) | Nano Banana 3 (`nb3.py`) transparent PNG, SVG, restyle, upscale | Zero external Python deps (`urllib` stdlib + `GEMINI_API_KEY`) |
| `cartoon-3d-short`, `captions`, `minecraft-shorts`, `minecraft-story` | `fahniazz/shorts-studio-skills` (MIT) | Vertical 3D Shorts, `#00FF00` word-synced captions, safe-zones, mix rules | `ffmpeg` + `python3` installed; full Remotion 3D render uses `three`/`remotion` outside Flutter |
