# BAD GYM — Master Deep Engineering Blueprint & Autonomous Studio Roadmap

> **Authority:** Living Technical Architecture Plan committed directly inside the repository (`docs/MASTER_DEEP_ENGINEERING_PLAN.md`), synthesized from full codebase analysis (`lib/`, `tool/`, `shaders/`, `test/`), all 8 owner diagnostic & MotionSites screenshots, ChatGPT Codex (`gpt-6-luna`), `Muse Ember`, and cutting-edge 2025–2026 open-source systems (`A2UI`, `AG-UI`, `OmniParser`/`MobileUse`, Impeller GLSL Liquid Glass, `Yjs` CRDT leases, `MotionSites AI` MIT skills).

---

## 1. Product Vision & What Every AI Tool Must Understand First

BAD GYM is TWO tightly coupled products in one single Flutter codebase:
1. **Consumer App (`user-member-app`, `kIsUserEdition = true`):**
   - A fast, secure, accessible (`320dp`–`430dp`+ tablet), Awwwards-tier gym member intelligence dashboard (`Check-In`, `Freeze`, `Member Pass` + `Gold Plan`, `Payment + Promo`, `Membership Progress`, and `4 KPI Cards`: `Attendance`, `Workout`, `Payment`, `Body`).
   - All debug HTTP servers (`:8766`), Studio drawers, and bridge tools are **compiled out** (`tree-shaken`) for global Alpha/Beta public distribution.
2. **Autonomous Multi-Agent Studio (`grok/purple-neon-member-dashboard`, `kIsUserEdition = false`):**
   - A Google Stitch + Canva + Framer-style live design workbench running directly on the phone & synced with Termux/Cloud AI models (`Muse Ember`, `Codex gpt-6-luna`, `OpenRouter`, `DeepSeek`, `Nemotron`, `AntiGem`).
   - A user speaks, types plain intent, or uploads a reference image/video -> the local SQLite Brain retrieves exact element/asset mappings in `<5ms` (`0` cloud tokens) -> real Vision-AI models inspect clean screens (`?clean=1`) -> 1–3 sleek cursors acquire per-element locks, edit properties (`widthScale`, `heightScale`, `dx`, `dy`, `border`, `frost`, `shaders`, `MotionSites` themes), immediately **critique their own change** (`pixel-audit`), **micro-correct** if flawed (Google Stitch live behavior), and retract cleanly when finished.

---

## 2. Deep Gap Audit Across the Current Codebase (Observed Fact Ledger)

1. **Background Fade / Dimming Bug (`multi_cursor_stage_overlay.dart`):**
   - Stacking `ownershipRects` with `h.color.withValues(alpha: 0.14)` fill painted dark semi-transparent sheets over `PassFrame`, `TopWorkspaceBar`, and `CanvaRightVerticalRail` whenever multiple cursors targeted `PassFrame`.
   - **Fix:** Inside fill of target highlight rects is ALWAYS `Colors.transparent`; only crisp animated **outer glowing borders** highlight active targets.
2. **Fake / Static-Looking Loop Noise (`alwaysOn` + Multi-Pill Stack):**
   - Background supervisor emitted static labels (`"Aligning geometry"`, `"Tuning border/radius"`) repeatedly even when no real UI delta occurred, piling 6 dark pills across center screen.
   - **Fix:** Cursors appear ONLY during genuine Vision-AI / local-trainer transactions; idle cursors stay compact or parked cleanly off-center; **per-element CRDT/CAS lease locks** prevent multiple cursors from piling on `PassFrame`.
3. **Toolbar Obstruction Across `CheckIn`, `Freeze`, & `Body`:**
   - Expanded `TopBar`, `ContextualBar`, `RightRail`, and `DragBar` cover ~38% of a `360dp` phone viewport.
   - **Fix:** `Clean Capture (?clean=1)` hides Studio chrome cleanly for AI sight, PLUS **Edge-Retractable Smart Chrome** minimizes top/right bars into slim edge handles automatically when not actively editing (`44dp` tap target, respects `SafeArea` & `320dp`).
4. **LAN Wi-Fi & Alpha/Beta Security Gaps:**
   - `tool/studio_bridge_server.py` previously bound `--host 0.0.0.0` without Bearer auth, and `applyDpEditJson` lacked explicit bounds clamping against malformed/injected JSON payloads.
   - **Fix:** Loopback-only default (`127.0.0.1`), ephemeral session Bearer token with `hmac.compare_digest` for any remote calls, strict **A2UI numeric `SafeBoundsGuard`** + prompt-injection sanitizer, and `kIsUserEdition` compile-time gate on `:8766`.
5. **Missing Native Flutter MotionSites / Awwwards Runtime (`hWrcDc21Vdo`):**
   - Video skills (`craft.md`, `surfaces-and-buttons.md`, `type-and-text-motion.md`, `gym-flythrough.md`, Image 8 clickable 5-layer cards) were only in markdown docs.
   - **Fix (`312 BADGYM`):** Native `shaders/liquid_glass_rim.frag` Impeller shader, single-return fix in `shaders/studio_photo_grade.frag`, `DebugAnimType.blurRise`, **4 Built-In Awwwards `StudioDesignTheme`s**, and **Image 8 Clickable 5-Layer Explorer (`layer_explorer_overlay.dart`)**.

---

## 3. Continuous On-Device Local Brain & Daily Incremental Training (`tool/local_brain_trainer.py`)

To eliminate redundant scanning and minimize AI compute/token spend permanently:

### A. Unified SQLite Index Schema (`knowledge.db`)
- `file_map(path PK, feature_area, role, line_count, sha256, updated_at)`
- `element_map(element_id PK, kind, control_tab, target_file, rect_hint, allowed_ops, properties_json)`
- `asset_index(asset_id PK, name, path, kind, width, height, aspect_ratio, has_alpha, dominant_hex, tags, sha256)`
- `intent_examples(id PK, prompt_norm, target_element, action_op, params_json, reward, model_id, ts)`
- `intent_weights(token_hash PK, label, weight, updates, updated_at)` — ultra-lightweight hashed n-gram + contextual bandit weights (`<2 MB` RAM/disk, `0` GPU needed).
- `cache_miss_log(id PK, query, kind, resolved_path, healed_at)`

### B. Lookup + Cache-Miss Self-Healing Flow
```
Cursor / AI needs asset, copy, file, or slider
   └─> Query Local Brain (`GET :8765/brain/query?q=...`) [<5ms, 0 tokens]
         ├─ HIT  ─> Returns exact disk path, file lines, aspect ratio, best historical params
         └─ MISS ─> Logs to `cache_miss_log` -> Bounded disk/repo scan
                    (app-owned roots only, max_files & size budget, skip symlinks, SHA check)
                    -> Single-transaction SQLite UPSERT -> Returns verified hit cleanly
```

### C. Daily Continuous Learning Loop (`train_from_event`)
1. Every user request, interactive layer click, Vision-AI action (`dp_edit`, `apply_theme`), pixel-audit outcome (`contrastBefore/After`, `overlapBefore/After`), and rollback writes a structured outcome row into `intent_examples`.
2. Positive outcomes (`contrast >= 4.5` & `overlaps <= before` & not undone) reinforce n-gram feature weights (`+delta` capped, L2 decay, rollback snapshot kept before batch weight updates); regressions apply negative reward (`-delta`) and strengthen `LearnedGuardRegistry` rules.
3. Exports clean deduplicated JSONL (`~/.antigem/datasets/badgym_sft_daily.jsonl`) for optional offline TFLite/ONNX/LoRA fine-tuning without ever bundling private keys/logs inside release APKs.

---

## 4. Google Stitch Real-Time Think → Edit → Critique → Micro-Correct Choreography

1. **Per-Element Lease Lock (`LayoutDebugController` + `/agent/element-lease`):**
   - Atomic lease `{elementId, ownerBotId, epoch, expiresAtMs}` prevents simultaneous fighting over `PassFrame`.
   - Critique bots read cleanly; mutating bots acquire lease, edit, and release immediately upon verification.
2. **Real Live Loop (`run_stitch_collab_session`):**
   - **Observe:** `?clean=1` full canvas + `/agent/inspect-at` crop/bounds + `LocalBrain` top matching assets/tokens.
   - **Act:** Cursor glides to `(cx, cy)` -> outer glowing rim activates (**ZERO background fade**) -> applies clamped `dp_edit` / `apply_theme` (`widthScale`, `dx`, `dy`, `border`, `frost`, `fontSizeDelta`).
   - **Critique & Doubt:** Immediately queries `/agent/pixel-audit`. If contrast drops `< 4.5:1` or `overlapCount` rises, helper bot steps in with a visible micro-dialogue (`"Contrast 2.4:1 — adding #D90F172A scrim"` or `"Overlap +1 — scaling width 0.94"`), refines OR rolls back cleanly.
   - **Finish:** Records verified outcome into `LocalBrain` (`train_from_event`), releases lease, clears preview cursors so user sees clean polished UI.

---

## 5. Multi-Device, Global Alpha/Beta & Future-Change Engineering Guide

### Alpha/Beta Pre-Release Checklist (Must Stay Green Before Public Build)
- **Flavor Separation (`user-member-app`):** `kIsUserEdition == true` compiles out `:8766` server, Studio trays, and test endpoints.
- **Responsive Viewports:** Verified at `320x568`, `360x760`, `390x844`, `430x932`, landscape/tablet split, dynamic `textScaler` (`0.85..1.35`), and `MediaQuery.disableAnimations`.
- **Accessibility:** Minimum `44x44dp` tap targets, explicit `Semantics` labels on custom painters/layer pills, contrast `>= 4.5:1` (`>= 3.0:1` large display).
- **120Hz Raster Budget:** Heavy Impeller `LiquidGlassRim` shaders limited to max 1–2 hero containers; repeated small chips use cached static gradient hairline borders (`No BackdropFilter` spam).

### Where Future Changes Go (Zero Waste File Map for Future AIs)
| Future Change You Want | Exact File(s) to Touch (Don't Scan Full Repo) |
|---|---|
| New Motion/Shader Effect | `shaders/*.frag` + `lib/studio_editor/studio_image_fx.dart` + `DebugAnimType` in `studio_models.dart` |
| New Built-In Dashboard Theme | `kBuiltinDesignThemes` in `lib/studio_editor/studio_models.dart` |
| Interactive Layer / Studio Shell Tool | `lib/studio_editor/features/awwwards_layers/` or `canva_shell/` (never bloat `studio_widgets.dart`) |
| Multi-Cursor Styling / Aura / Collision | `lib/studio_editor/features/multi_cursor_stage/` |
| Local Brain Training / Cache-Miss Rules | `tool/local_brain_trainer.py` |
| Multi-Model Routing / OpenRouter / Council | `tool/pluggable_vision_agent.py` + `tool/noca_continuous_supervisor.py` |
| Safe Device Commands / Leases | `lib/studio_editor/features/agent_runtime/agent_live_runtime.dart` + `studio_controller.dart` |

---

## 6. Phased Execution Log
- **`312 BADGYM` (Current Build):**
  1. `shaders/liquid_glass_rim.frag` + `studio_photo_grade.frag` single-return cleanup + `DebugAnimType.blurRise` + 4 Built-in MotionSites `StudioDesignTheme`s.
  2. Zero-fade glowing cursor stage (`multi_cursor_stage_overlay.dart`) + Clickable 5-Layer Explorer (`awwwards_layers/layer_explorer_overlay.dart`) + Auto-retracting edge toolbars.
  3. Per-element CAS leases + `SafeBoundsGuard` + `kIsUserEdition` `:8766` guard + `apply_theme` runtime op.
  4. `tool/local_brain_trainer.py` (SQLite self-healing cache-miss + online daily trainer) + `:8765` loopback & Bearer security + real Google Stitch `Think -> Critique -> Refine` NOCA loop.
  5. Focused Flutter & Python test gates -> Full GitHub CI (`184+` tests + ARM64 APK) -> Wireless ADB Phone Verification (`dumpsys` + clean & live screenshots).
