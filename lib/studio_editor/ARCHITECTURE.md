# BAD GYM Visual Studio IDE — Developer & Open-Source Architecture

`lib/studio_editor/` is a standalone, modular **mobile & tablet visual IDE** built cleanly inside Flutter (`3.x`). Any Android/Flutter team can drop `lib/studio_editor/` plus the `bad_gym/asset_picker` `MethodChannel` inside `MainActivity.kt` into another app to enable real-time WYSIWYG layout editing, Scroll-3D storytelling, live Dart/Compose codegen, and AI agent bridging.

## Module Architecture

- **`studio_models.dart`**: Immutable `DESIGN_IR` schema (`ElementOverride`, `StudioShape`, `StudioDesignTheme`, `StudioTokenSet`) covering geometry (`dx`, `dy`, `scale`, `widthScale`, `heightScale`, constraints & per-side padding `T/R/B/L`), multi-stop `Linear/Radial/Sweep` gradients, 3D (`tiltX/Y`, `depthZ`, `matcapPreset`, `lightAzimuthDeg`, `extrudeDepth`), and Scroll-3D Storytelling (`scrollStartPx..scrollEndPx`, `scrollPauseStart..End`, `scrollEndDx/Dy/RotateY/Scale`).
- **`studio_controller.dart`**: Single source of truth (`LayoutDebugController` `ChangeNotifier`) managing measured widget bounds, 30-step Undo/Redo snapshots, named Pages/Checkpoints (`savePage`, `loadPage`, `duplicatePage`, `diffPageSummary`), XD Repeat Grid & Batch Binding (`bindRepeatGridBatchData`), Stitch Multi-Section Composition (`applyStitchMultiSection`), and Portable Spec Export/Import (`exportFullCodeSpecJson`, `importSpecJson`, `exportAssetsBackup`, `importWorkspaceBackup`).
- **`studio_widgets.dart`**: Interactive floating IDE overlay (`DebugInspectorOverlay`), crystal-glass resizable `Drag Bar` (`_StudioToolbar`), `DebugBoundsTag` inspector wrapper, Contextual Docks (`Text`, `Box/BG`, `Img/Anim`, `Icon`, `Move/Size`), Searchable/Filterable `Layers` tree, `Assets` & `Gallery` drawer, and `Pro Studio` suite (`Figma`, `Framer`, `Spline 3D`, `Adobe XD`, `Google Stitch`).
- **`studio_glass_chrome.dart`**: Unified translucent glass tokens (`StudioGlassSpec`: `Frost`, `Prism`, `Smoke`) and `StudioTelemetryHudRibbon` showing live `dp`, `sp`, and hex color telemetry.
- **`studio_image_fx.dart` & `image_studio_editor.dart`**: Non-destructive photo cutout & grading studio (Tap Wand, Circle Lasso, Keep/Erase Brush, Auto Subject, Color-Match, Auto-Trim PNG export) plus runtime wrappers (`StudioScrollStoryWrapper`, `StudioLookAt3DWrapper`, `StudioSpringDragWrapper`).
- **`pro_studio_engines.dart`**: `StudioRedlineGuidesPainter`, `StudioSpringCurveGraph`, `Studio3DMeshPreview`, and `StudioSquircleBorder`.
- **`studio_codegen.dart`**: Live bidirectional code generator (`StudioCodeDrawerPanel` & `StudioCodegenEngine`) emitting `Flutter Dart` widgets, `Jetpack Compose` `@Composable` Kotlin functions, `Android XML` resources, and `AI Bridge` telemetry JSON.
- **`studio_bridge_lint.dart`**:
  - `StudioLintEngine.audit(ctrl)`: Real-time WCAG 2.1 contrast (`< 4.5:1 AA`), `48×48dp` hit-target, and viewport edge-clip checker with `autoFixAllWcagContrast()`.
  - `StudioBridgeEngine`: Open-source JSON-RPC / MCP-compatible bridge (`getDeviceTelemetry`, `getLayoutTree`, `exportScopedElementContext`, `applyPatch`, `buildLocalHeuristicPatch`, `exportBridgePayloadJson`) allowing external or in-app coding agents to inspect compact scoped bounds and mutate `DESIGN_IR` safely (`~80-95%` fewer tokens than whole-repo scans).
- **`studio_ai_copilot.dart` + `studio_collab.dart` + `tool/studio_bridge_server.py`**:
  - `StudioAiCopilotEngine`: Toolbar + home quick-pill AI Copilot (`Gemini Flash/Pro`, `Claude`, `GPT-4o`, `Custom OpenAI Endpoint`, `Termux Bridge :8765`) with Android `SpeechRecognizer` Voice Input (`🎙️`), Reference UI comparison, and live Floating Progress Pill.
  - `StudioCollabEngine`: Live animated AI Hand/Mouse Cursor with Canvas Lock/Unlock (`executeAnimatedCursorOps`, `unlockCanvas`), Canva-style Team Collaboration Change Audit & Final Decisions (`approveChange`, `rejectAndRevertChange`, Before/After diff preview), and multi-phone RFC 6455 WebSocket Room Sync (`/collab`).

## Android Native Channel (`bad_gym/asset_picker`)

Implemented in `MainActivity.kt` cleanly without extra binary SDK bloat:
- `pickImage`, `listUploadedImages`, `listGalleryAlbums`, `loadGalleryPhotos`, `saveProcessedImage` (mirrors into `Pictures/BADGYM_Studio/` & `Download/BADGYM_ASSETS_INBOX/shared_vault/`).
- `saveOverrides` / `loadOverrides` / `saveSpecToDownloads`.
- `exportAssetsZip` / `importWorkspaceZip`: Packages/restores `badgym_workspace_backup.zip` (`DESIGN_IR.json` + all uploaded/edited PNGs).

## Verification Gate (CI)

Every release commit runs clean static analysis, full widget & unit tests, and ARM64 release packaging:
1. `dart format --output=none --set-exit-if-changed lib test`
2. `flutter analyze` → `No issues found!`
3. `flutter test` → all regression suites passing (`test/layout_debug_inspector_test.dart`, `test/widget_test.dart`, `test/neon_iron_store_test.dart`, `test/activity_center_test.dart`)
4. `flutter build apk --release --target-platform android-arm64`
