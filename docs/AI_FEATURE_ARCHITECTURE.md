# BAD GYM · AI Feature-Folder Architecture & Multi-Agent Engineering Guide

> **Purpose**: Standard operating architecture for all AI coding agents (`Codex`, `Claude`, `Gemini`, `AntiGem`, `Cursor`, `OpenCode`) working on **BAD GYM Member Intelligence** (`com.badgym.bad_gym_member_intelligence`). Follow this guide to locate exact files in seconds, avoid reading multi-thousand-line monoliths, prevent merge/edit collisions across parallel agents, and verify changes safely on Cloud CI + Android device.

---

## 1. Why BAD GYM Moved From Monoliths to a Feature-Folder Hierarchy

Historically, `lib/studio_editor/` accumulated large, tightly coupled files (`92,360` lines across `37` Dart files), led by:
- `lib/studio_editor/studio_widgets.dart` (**28,478 lines** — toolbar, overlay, inspector docks, layers, assets, AI copilot drawer)
- `lib/studio_editor/studio_controller.dart` (**11,802 lines** — `LayoutDebugController` state, undo/redo, pages, repeat grids, batch ops)
- `lib/studio_editor/ref_51_catalog.dart` (**7,242 lines**) & `lib/studio_editor/studio_models.dart` (**5,492 lines**)
- `lib/studio_editor/image_studio_editor.dart` (**5,509 lines**)

Loading even one of those monoliths wastes tens of thousands of context tokens, increases edit-conflict risk when multiple agents work concurrently, and obscures cross-file blast radius (such as breaking `ValueKey` assertions or `SingleTickerProviderStateMixin` lifecycles in `test/layout_debug_inspector_test.dart` or `test/canva_studio_bar_test.dart`).

### Core Architectural Rule
1. **Never dump new UI panels, docks, or feature controllers into `studio_widgets.dart` or other monoliths.**
2. **Place new modular Studio features in `lib/studio_editor/features/<feature>/`** and keep each widget/service/state helper small, focused, and testable in isolation.
3. **Organize visual/media resources cleanly under `assets/material_pack/`** (for example `assets/material_pack/emerald_pearl_asset_pack/`, `assets/material_pack/inbox/PulseVault/`, and `assets/material_pack/inbox/PulseVault/shared_vault/`) plus `assets/design_system/`, `assets/member_card/`, and `assets/studio_reference_themes/`—preserving `/sdcard/Download/BADGYM_ASSETS_INBOX/` and `/sdcard/Pictures/BADGYM_Studio/` on device.
4. **Extract monolith blocks incrementally** into their matching `lib/studio_editor/features/<feature>/` folder whenever a feature is touched substantially, keeping legacy public symbols/exports and `ValueKey`s intact.

---

## 2. Exact Feature Directory Map

Every Studio capability maps to one of eight categorized feature folders under `lib/studio_editor/features/<feature>/` (paired with existing extracted modules and test suites):

| Feature Folder | Responsibility & Scope | Current / Companion Files in `lib/studio_editor/` | Primary Tests & Asset Areas |
| :--- | :--- | :--- | :--- |
| `canva_shell` | Canva-style top workspace bar (`#00C4CC -> #7D2AE8`), contextual action bar, right vertical tool rail, zoomable mobile/tablet/desktop artboard frame, resize/device presets | `canva_studio_bar.dart` (`CanvaTopWorkspaceBar`), `studio_canva_export_sheet.dart`, `studio_glass_chrome.dart`, `studio_widgets.dart` (`DebugInspectorOverlay`) | `test/canva_studio_bar_test.dart` |
| `uploads_assets` | Media uploads, upload progress bar, gallery albums, shared asset vault, asset inbox sync, bundled studio asset pickers | `owner_asset_library.dart`, `external_workspace_sheet.dart`, `studio_open_directory.dart` | `assets/material_pack/` (`emerald_pearl_asset_pack/`, `inbox/PulseVault/`), `test/layout_debug_inspector_test.dart`, `test/canva_studio_bar_test.dart` |
| `layers_position` | Searchable/filterable layer tree, z-order (`forward`/`back`), align/distribute, position/size nudges, bounding box & redline guides | `studio_controller.dart` (`LayoutDebugController`), `pro_studio_engines.dart` (`StudioRedlineGuidesPainter`), `studio_widgets.dart` | `test/canva_studio_bar_test.dart`, `test/layout_debug_inspector_test.dart` |
| `image_editing` | Non-destructive photo cutout/BG remover, Tap Wand, Lasso, Keep/Erase brush, ML Kit subject segmentation, ONNX/shader filters, crop/flip/adjust | `image_studio_editor.dart`, `studio_image_fx.dart`, `mlkit_subject_segmenter.dart`, `pro_photo_editor_bridge.dart`, `studio_onnx_ai_engine.dart`, `studio_live_fx_renderer.dart` | `shaders/studio_photo_grade.frag`, `test/layout_debug_inspector_test.dart` |
| `text_typography` | Text editor dock, font pairing, Google Fonts/local fonts, Canva text effects (`Shadow`, `Lift`, `Hollow`, `Splice`, `Echo`, `Glitch`, `Neon`), spacing & WCAG contrast checks | `canva_studio_bar.dart` (`kCanvaTextFxNames`), `studio_bridge_lint.dart` (`StudioLintEngine`), `penpot_token_bridge.dart`, `studio_widgets.dart` | `assets/fonts/`, `assets/design_system/`, `test/canva_studio_bar_test.dart` |
| `elements_shapes` | Vector shapes, Figma cubic Bezier pen tool, SVG/Lottie hub, squircle borders, theme/surface painters, shade & reference kit catalogs | `studio_vector_path_studio.dart`, `studio_svg_lottie_hub.dart`, `poster_theme_painters.dart`, `studio_surface_fx_painters.dart`, `shade_catalog.dart`, `ref_51_catalog.dart`, `studio_ref_kits_panel.dart` | `assets/studio_reference_themes/`, `assets/member_card/` |
| `motion_3d` | Framer spring physics (`springStiffness`/`springDamping`), Spline 3D tilt/depth/mesh, Scroll-3D storytelling wrappers, video timeline & menu presets | `studio_motion_mesh_panel.dart`, `studio_video_timeline_panel.dart`, `studio_runtime_renderer.dart`, `studio_menu_presets.dart`, `pro_studio_engines.dart`, `pro_ecosystem_engines.dart` | `test/layout_debug_inspector_test.dart` |
| `ai_stitch` | AntiGem AI Copilot drawer, voice input, animated AI mouse cursor, WebSocket `/collab`, JSON-RPC/MCP Bridge (`:8765`), Google Stitch design/MCP workflows, self-optimizing harness | `studio_ai_copilot.dart`, `studio_collab.dart`, `studio_bridge_lint.dart` (`StudioBridgeEngine`), `reference_ui_decoder.dart`, `tool/studio_bridge_server.py` | `.stitch/`, `docs/GOOGLE_STITCH_INTEGRATION.md`, `test/layout_debug_inspector_test.dart` |

> **Note**: Shared immutable `DESIGN_IR` schemas remain in `lib/studio_editor/studio_models.dart`, and bidirectional Flutter/Compose/XML export stays in `studio_codegen.dart` and `studio_format_exporter.dart`. Feature folders import only the minimal contracts they need.

---

## 3. SQLite Knowledge & Impact Graph DB (`tool/ai_repo_db.py`)

**Mandatory pre-edit step**: Never blindly open `studio_widgets.dart` (`28,478` lines) or scan the repository with raw directory reads. Query the SQLite index (`.antigem/repo_knowledge.db`, mirrored to `docs/AI_SYMBOL_MAP.json`) so you read **only 2–4 focused files** with exact line numbers.

### Indexed Scope
`tool/ai_repo_db.py` indexes `.dart`, `.kt`, `.py`, `.sh`, `.yaml`, `.yml`, `.md` across `lib/`, `test/`, `tool/`, `android/app/src/`, `runner_hud_android/app/src/`, plus binary/graphic assets in `assets/`, recording:
- `files` (`path`, `feature_area`, `ext`, `line_count`, `byte_size`)
- `symbols` (`name`, `kind`, `file_path`, `line_no`, `signature`)
- `impact_edges` (`source_file`, `target_file`, `relation`, `line_no`)
- `value_keys` (`key_name`, `file_path`, `line_no` — critical for preserving widget test keys)
- `assets` (`path`, `category`, `filename`, `size_kb`)

### Commands

```bash
# 1. Rebuild the SQLite DB (.antigem/repo_knowledge.db) and docs/AI_SYMBOL_MAP.json
python3 tool/ai_repo_db.py --build

# 2. Search matching files (sorted smallest-first), symbols, and ValueKeys
python3 tool/ai_repo_db.py --query <term>
# Examples:
python3 tool/ai_repo_db.py --query canva-top-workspace-bar
python3 tool/ai_repo_db.py --query StudioBridgeEngine

# 3. Inspect outgoing imports & incoming callers (blast radius) BEFORE editing a file
python3 tool/ai_repo_db.py --impact <file_or_fragment>
# Example:
python3 tool/ai_repo_db.py --impact canva_studio_bar.dart

# 4. Search categorized assets (cutout_png, background, shared_vault, vector_svg, rive_anim, lottie_or_spec)
python3 tool/ai_repo_db.py --asset <term>
# Example:
python3 tool/ai_repo_db.py --asset cutout
```

**Workflow rule**: Run `--build` after adding/moving files, use `--query` to jump straight to exact `file:line` slices (`read_file` with `StartLine`/`EndLine`), and run `--impact` before modifying shared models, keys, or controller methods.

---

## 4. Self-Optimizing AI Engineering Harness (`tool/ai_harness.py`)

`tool/ai_harness.py` maintains persistent routing weights, owner preferences, visual benchmarks, and learned regression invariants inside `docs/AI_HARNESS_PROFILE.json`, combining keyword feature routing with `.antigem/repo_knowledge.db` lookups.

### Routing a Task Before Reading Code
Run `--route` with the user's request to receive the exact feature area, primary files/folders, related test files, DB quick hits, and non-negotiable invariants:

```bash
python3 tool/ai_harness.py --route "<task>"
# Example:
python3 tool/ai_harness.py --route "Add Canva upload progress bar and layer forward/back controls"
```

Initialize or refresh `docs/AI_HARNESS_PROFILE.json` if missing:
```bash
python3 tool/ai_harness.py --init
```

### Reinforcing Learned Preferences & Bug Invariants
Whenever the owner states a durable preference or an agent resolves a subtle test/rendering pitfall, record it immediately so every future AI session inherits the rule automatically:

```bash
# Record a durable bug/test invariant (appended to learned_invariants + reinforcement_log)
python3 tool/ai_harness.py --reinforce-kind invariant --reinforce-note "Always wrap Positioned children in SizedBox.expand() inside test Scaffolds"

# Record an owner/workflow preference (default kind is "preference")
python3 tool/ai_harness.py --reinforce-note "Prefer Canva top gradient #00C4CC->#7D2AE8 with #8B3DFF selection handles"
```

---

## 5. Multi-Agent Workflow & Google Stitch MCP Setup

### A. Multi-Agent Execution Pipeline
Split non-trivial Studio/dashboard work across three clean stages with **strictly disjoint file ownership**:

1. **Planner (Main Agent / Lead Architect)**
   - Boot context: `python3 tool/ai_context_sync.py` + Tier 1 docs (`docs/AI_LIVING_CONTEXT.md`, tail of `docs/AI_WORK_LOG.md`, `DESIGN.md`, `docs/ECOSYSTEM_REDESIGN_PLAN.md`).
   - Route & scope: `python3 tool/ai_harness.py --route "<task>"` and `python3 tool/ai_repo_db.py --query / --impact / --asset`.
   - Partition the change into non-overlapping feature folders (`lib/studio_editor/features/<feature>/`) and assign one clear contract per builder.
2. **Parallel Feature Builders (Subagents)**
   - Each builder owns a **disjoint folder/file set** (e.g., Agent A in `features/canva_shell/` + `test/canva_studio_bar_test.dart`; Agent B in `features/uploads_assets/`; Agent C in `features/layers_position/`).
   - Builders only read the 2–4 scoped files identified by `ai_repo_db.py`, implement small single-purpose widgets/helpers, preserve existing `ValueKey`s and text labels, and never edit another builder's feature folder.
3. **Verifier + Cloud CI + ADB/Shizuku Visual Screenshot QA**
   - **Phone CPU rule (mandatory)**: NEVER run full `flutter test` suites or heavy ARM64 release APK builds locally on the phone (`4–5 hours` on phone CPU vs `1–3 min` on Cloud CI).
   - **Local fast gate only**:
     ```bash
     dart format --output=none --set-exit-if-changed lib test
     flutter analyze
     ```
   - **Cloud CI & Zero-Token Watch**: Commit/push to `grok/purple-neon-member-dashboard`, then run:
     ```bash
     bash tool/ci_watch_and_stage.sh <run_id>
     ```
     This polls silently in Bash, verifies the `latest-qa` SHA-256, runs `bash tool/clean_install_apk.sh` (staging cleanly in `/sdcard/Download/BADGYM_APP/bad-gym-latest.apk`), and logs to `docs/AI_WORK_LOG.md`.
   - **ADB / Shizuku Device QA**: Install via Shizuku (`rish`) or `adb` (`pm install -r -d` from `/data/local/tmp`, retrying up to 3x on transient MIUI restrictions), verify `versionCode` via `dumpsys package com.badgym.bad_gym_member_intelligence`, capture a real device screenshot (`adb exec-out screencap -p` or `android screen`), and audit UI spacing, hit areas, and contrast before marking visual QA complete.
   - **Log handoff**: Append verified outcome via `python3 tool/ai_worklog.py ...` and reinforce any newly discovered invariant via `python3 tool/ai_harness.py --reinforce-kind invariant --reinforce-note "..."`.

### B. Google Stitch MCP Setup
BAD GYM includes vendored Stitch workflows (`stitch-design`, `stitch-utilities`) via `.agents/plugins/marketplace.json`, `.stitch/DESIGN.md`, and `docs/GOOGLE_STITCH_INTEGRATION.md`.

1. **Generate an API Key**: Open `https://stitch.withgoogle.com/settings` in your browser and create/copy a Google Stitch API key (also see `https://stitch.withgoogle.com/docs/mcp/setup/`).
2. **Configure Stitch MCP**: Register the Stitch MCP server in your AI client/IDE MCP configuration passing the header:
   - Header name: `X-Goog-Api-Key`
   - Header value: `<YOUR_STITCH_API_KEY>` (stored **only** in the IDE's local/secure MCP config or secret store — **never** commit API keys to Git or paste them into source files).
3. **Verify & Respect Flutter Scope**:
   - Confirm connectivity by listing Stitch projects before uploading references.
   - **Native Flutter boundary**: Use Stitch (`stitch-design`, `.stitch/DESIGN.md`) solely for design synthesis, reference comparison, and design-system tokens. Translate approved layouts into native Flutter widgets under `lib/studio_editor/features/<feature>/` — **never** import React/HTML/Tailwind or run the `stitch-loop` web runtime inside BAD GYM.
