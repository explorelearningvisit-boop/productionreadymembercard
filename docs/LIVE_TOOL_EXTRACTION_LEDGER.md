# BAD GYM · Live Tool Extraction & Ecosystem Knowledge Ledger

> Multi-AI Handoff & Context Ledger (`2026-12-26`). Updated directly from verified Browser MCP inspections, multi-agent codebase audits, and Cloud CI logs so every AI tool (`Antigravity`, `Codex`, `Claude`, `OpenCode`) continues cleanly without losing state across quota switches.

---

## 1. Current Verified Build State (`b261` -> `b262`)
- **Latest Verified Release (`b261`, `1.0.5+261`)**:
  - **Studio** (`grok/purple-neon-member-dashboard`, commit `378e9c1`, Run `51979094574`): `No issues found!`, `127/127` tests passed, APK `96f8d16d9abe1851b3de7b122a6b8162c9a6a58708019ca07a95463f2f538662` (`292M`) staged at `/sdcard/Download/BADGYM_APP/bad-gym-latest.apk`.
  - **User** (`user-member-app`, commit `402c769`, Run `51979107259`): `No issues found!`, `34/34` tests passed, APK `fccde09768a081e4648fd682ac01aa340b5761e66f792c74565549dee506d828` (`68M`) staged at `/sdcard/Download/BADGYM_APP/bad-gym-user-latest.apk`.
- **Completed Architecture in `b261`**:
  - Dedicated `MethodChannel('bad_gym/live_sync')` in `MainActivity.kt` + `studio_controller.dart` (prevents `AiAlertService` from clobbering live sync events).
  - Launcher branding `BAD GYM Studio` vs `BAD GYM User`, visible `app-edition-badge` (`STUDIO • STU-XXXX` / `USER • USR-XXXX`).
  - `lib/services/fleet_sync_service.dart`: Gzip + multi-chunk global `ntfy.sh` SSE push + LAN `:8766` relay + persistent Device ID/IP Fleet Roster.
  - Canva 8 Text FX (`None`, `Shadow`, `Lift`, `Hollow`, `Splice`, `Echo`, `Glitch`, `Neon`) via `textFxStyle` in `ElementOverride` + `resolveElementTextStyle`.

---

## 2. Live Signed-In Browser Extractions (`2026-12-26`)
1. **Figma (`BAD GYM — Emerald Member Dashboard`)**:
   - Extracted toolbar & panels: `Variables`, `Styles`, `Pages`, `Layers`, `Assets`, `Tools`, `Move`, `Frame`, `Rectangle`, `Shape tools`, `Pen`, `Pencil`, `Brush`, `Text`, `Dev Mode`, `Prototype`, `Present`, `Share`, `Export`, `Copy colors`, `Comment`.
2. **Canva (`https://www.canva.com/design/DAHe2Zo29o0/.../edit`)**:
   - Lazy-load font discovery via `document.fonts` (`554` registered faces) + network thumbnail sprite loader (`font-public.canva.com/<uuid>/thumbnail*.png`) + contextual bar (`Font`, `Decrease/Increase size`, `Color`, `Bold`, `Italics`, `List`, `Advanced settings`, `Transparency`, `Effects`, `Animate`, `Position`, `Copy style`, `Dynamic text`, `Magic Write`, `Brand Kit`).
   - Extracted families: `DM Sans`, `Inter`, `Arimo`, `Montserrat`, `Open Sans`, `Poppins`, `League Spartan`, `Anton`, `Archivo Black`, `Roboto`, `Bricolage Grotesque`, `Glacial Indifference`, `Garet`, `Alice`, `Lora`, `Open Sauce`, `Brittany`, `Gagalin`.
3. **Framer (`Funny Brand`)**:
   - Extracted controls: `Breakpoint (Desktop 1200)`, `Agent`, `Style`, `Typography (Base PX)`, `Pages`, `Layers`, `Assets`, `Canvas`, `Insert`, `Layout`, `Text`, `Vector`, `Theme`, `Preview`, `Publish`; fonts `Input Mono`, `Inter Variable UI`.
4. **Spline 3D (`3D Starter File` & Docs)**:
   - Extracted sections & fonts: `Spline Sans`, `Spline Sans Mono`, `Physics & Collisions`, `States & Events`, `Cloner / Instancer`, `MatCap`, `Fog`, `Ambient Shadows`, `God Rays`, `Material Assets`.
5. **Pinterest (`in.pinterest.com/search/pins/?q=futuristic+glassmorphism+fitness+mobile+dashboard+ui+ux`)**:
   - Indexed `50` live futuristic dark obsidian glass + pearl bento mobile fitness UI pins (`i.pinimg.com/736x/...`).

---

## 3. Codebase Bug Audit & `b262` Implementation Queue
- **`clean_install_apk.sh` overwrite bug**: Passing User APK overwrote Studio `bad-gym-latest.apk`; add `--user` mode targeting `bad-gym-user-latest.apk` + `.user` package ID.
- **Unwired Text Elements** (must migrate to `dbg.resolveElementTextStyle` + `dbg.wrapElementTextBg`):
  - `member_pass_widgets.dart`: `CheckIn:Time`, `Freeze:Days`, `Info:Badge`, `Info:Age`, `Info:Gender`, `_DynamicPill` (`StatusPill`/`PlanPill`), `Pay+Promo:Label/Val/OfferVal/OfferSub/CTA`, `Progress:Days/Left/Pct`, `PerfAd:Brand/Title/Features`.
  - `dashboard_primitives.dart`: `$tagId:Due`.
  - `sponsored_campaign.dart`: `CampaignFooterLabel` (`$tagId:Offer` KPI buttons `'Get Fit More'`, `'Boost Workout'`, `'Pay Now'`, `'Track Progress'` — normalize baseline font size too).
  - `member_dashboard_screen.dart`: `Rail:${items[i].label}`.
- **4-Edge Clip/Overflow Bugs**:
  - `payment-creatine-row` (`member_pass_widgets.dart:4704`) hardcoded `Clip.antiAlias`.
  - `Progress` (`member_pass_widgets.dart:5877`) & `Rail` (`member_dashboard_screen.dart:1282`) hardcoded `ClipRRect` even when selective edges have clip OFF.
  - `DashboardMetricTile` (`dashboard_primitives.dart`) ignored `hasPerEdgeClip`.
- **Pro Ecosystem Next (`b262`–`b265`)**:
  1. `ReferenceUiDecoder` (`lib/studio_editor/reference_ui_decoder.dart`): `360dp / 420dp` Adaptive DP Normalizer, RGBA palette/lum extractor, Pinterest themes, Canva Magic Resize presets (`b262`).
  2. True Figma Boolean `Path.combine`, Variables & Modes collection engine, Framer Breakpoint cascade + CMS JSON collection binder, Spline Physics/Event node graph & Cloner effectors, Adobe XD Linked Repeat Grid + Auto-Animate transitions (`b263+`).

- **Full-Screen 6-Workbench Pro IDE (`b264`, `lib/studio_editor/studio_pro_ide_workspace.dart`)**:
  - Added full-screen translucent `Dialog` IDE launched from Drag Bar `IDE` pill (`toolbar-full-ide-btn`) & `_ProToolsDrawerPanel` `Full IDE` header button (`pro-tools-expand-ide-btn`).
  - Integrated real GLSL fragment shader (`shaders/spline_3d_matcap.frag`) raymarched 3D Sphere/Torus/Cube viewport (Clay/Chrome/Obsidian/Emerald/Holo MatCap, Fresnel, Volumetric Fog) with automatic headless CustomPainter fallback.
  - Integrated `google_fonts: ^8.0.2` dynamic `gf:<Family>` runtime resolver in `LayoutDebugController.resolveElementTextStyle` (guarded cleanly in `flutter test` via `GoogleFonts.config.allowRuntimeFetching = false` + `GoogleFonts.asMap()` check).
  - Embedded interactive `SpringSimulation` snapback card + `StudioSpringCurveGraph`, live editable CMS records (`addCustomCmsItem`), Skia `Path.combine` boolean previewer, Adobe XD flow/repeat-grid inspector, live `fl_chart`, AI stitch architect & GitHub OSS directory.

- **Canvas Veil/Curves, KPI Outer Stage, Sharp Corner Clip, Mini Toolbars & Live Cross-App Asset Sync (`b265`)**:
  - Added Android `LiveSyncAssetProvider` + `LiveSyncReceiver` ([LiveSyncComponents.kt](file:///data/user/0/ai.antigem/files/home/projects/bad-gym/android/app/src/main/kotlin/com/badgym/bad_gym_member_intelligence/LiveSyncComponents.kt)) with `${applicationId}.livesync` manifest authority so `BAD GYM User` receives specs + private Studio uploaded photos seamlessly without Scoped Storage errors or GitHub rebuilds.
  - Added base64 `embeddedAssets` + LAN `/asset` transfer for remote phones + Drag Bar `Push All` pill (`toolbar-push-all-btn`) + 550ms auto-push.
  - Removed forced whitish veil over custom `DashboardBg` images (`backdropVeilOpacity` defaults to `0.0` with photo) + added editable `backdropWavesVisible` / `backdropWaveOpacity` / `convertBackdropWavesToEditableLayers()`.
  - Made `KPIStats:StageBg` outer tray selectable/deletable/multi-layer + wrapped `DashboardMetricTile` background waves inside rounded `ClipRRect` to eliminate bottom-corner spikes under `Boost Workout` / `Pay Now`.
  - Wired `surfaceAlphaFor` across `PassFrame`, `CheckIn`, `Freeze`, `Progress`, and KPI cards + `gf:*` Google Fonts resolution globally + compact `104×46` / `136×84` resize limits + `LongPressDraggable` in Menu Studio + `AlwaysScrollableScrollPhysics` across pill bars.

- **Canva Deep Reverse-Engineering, Multi-Format Renderer & Low-Token Meta-Tools (`b266`)**:
  - Live `canva.com` DOM extraction across `Edit image -> Select / Adjust / Filters / Shadows`, `Position -> Arrange & Layers / Overlapping / Context Actions`, `Animate`, `Elements` & `Share -> Download` (`PNG`, `JPG`, `WebP`, `GIF`, `MP4`).
  - Added GPU 4x5 `buildCanvaColorMatrix(...)` (18 Canva `Natural`/`Warm`/`Cool`/`Vivid`/`Vintage`/`Mono`/`Colour Pop`/`Duotone` presets + `Temp`/`Bright`/`Contrast`/`Satur`/`Vignette`/`Invert`) wired into `ElementOverride`, `StudioImageLayer`, `applyStudioImageFx`, and `_StudioInspectorPanel` (`ImgFX & Anim`).
  - Added `StudioVideoLoopOverlay` (`neon_pulse`, `liquid_glass`, `gym_sparks`, `holo_matrix`, `ember_flow`, `aurora_drift` + per-layer `Clip:IN` vs `Overflow:ON`) rendered across both Dashboard Canvas & individual widget layers.
  - Added `Overlapping` filter (`layers-filter-5`) + Canva quick actions (`Copy Style`, `Paste Style`, `To Front`, `To Back`, `Dup Shape`) in `_LayersDrawerPanel`.
  - Built zero-bloat native Android SDK multi-format canvas exporter (`CanvasMediaExporter.kt`: `PNG`, `JPG`, `WebP` transparent alpha, 256-palette LZW `GIF89a`, hardware `MediaCodec` H.264 `MP4`) + `StudioCanvaExportSheet` accessible from Drag Bar `Export` & Pro IDE.
  - Built local zero-token agent optimization tools: `tool/ai_symbol_index.py` (`docs/AI_CODE_INDEX.md`), `tool/ai_context_compactor.py` (`docs/archive/AI_WORK_LOG_ARCHIVE.md`), and `docs/LOW_TOKEN_AGENT_PLAYBOOK.md`.

- **Parent-Card Clipping, Backdrop Wave Selection, Unobstructed Drag/Resize Chrome & True Real-Time Sync (`b267`)**:
  - Removed tight `77x55` sub-box `ClipRRect` wraps on `Attend:Art`/`Workout:Art`/`PayKPI:Art`/`Body:Art` (`dashboard_primitives.dart`) and `:Art` `isGraphic` slots in `_applyElementTransforms` (`studio_widgets.dart`) so zoomed artwork fills its **Parent Card** cleanly while outer card edges clip overflow.
  - Always registered `KPIStats:StageBg` across all themes (`member_dashboard_screen.dart`), enabled interactive `Shape:*` backdrop layers across Tap+Edit modes, and added direct `Waves:ON`/`Waves → Editable Layers` controls on `DashboardBg` + `Parent` jump pill + `layer-del-*` delete buttons inside `_buildComponentLayerTree`.
  - Switched `dockInspectorRight` to `left:`-anchored positioning (fixing bottom-right resize inversion), enforced `baseBottom` clearance above `AI / Mic / Show Tools` & Drag Bar, enlarged resize handles (`42x42` / `38x38`), unified full-header drag listeners on `_PanelChromeTopBar` & `_ToolBarGripHandle`, clamped drag offsets to live viewport bounds, and removed redundant header Undo/Redo & `W-/H-` clutter from Inspector.
  - Upgraded `FleetSyncService` with coalesced queued pushes, automatic `embeddedAssets` enrichment on every push button (IDE, Canva, Fleet Console, Drag Bar), LAN `/sync` peer polling + resume `pollNow()`, live footer pairing UI (`footer-live-sync-status`), and secret-free runtime GitHub Contents API push (`pushDesignToGitHub`).
