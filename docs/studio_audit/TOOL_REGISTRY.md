# Studio tool registry

Updated: 2026-12-24 · source build: `1.0.5+242` · phone design snapshot: 2026-12-22

## Toolbar controls

| Control | Source / handler | Behavior coverage | Audit state |
|---|---|---|---|
| Studio toggle | `studio_widgets.dart` · `toggleEnabled` | `layout_debug_inspector_test.dart`: toggle, bounds, tuner, no overflow | Automated pass |
| Edit / Tap | `toggleEditMode` | selection and prototype navigation tests | Automated pass |
| Grid / bounds / tags | `toggleGrid`, `toggleBounds`, `toggleShowAllTags` | toolbar visibility and measured-tag assertions | Automated pass |
| Zoom / viewport | `toggleCanvasZoom`, `cyclePreviewWidth` | live toolbar widget test taps Zoom on/off and viewport Auto → 320 → 360; controller cycle test also covers full cycle | Automated pass; physical gesture feel device pending |
| Layers | `toggleLayersPanel` | hierarchy, pack/unpack, layer-stack tests | Automated pass |
| Assets / Gallery / PhotoLab | `toggleAssetsTray`, `openGalleryInAssetsTray`, `_openQuickPhotoLab` | assign/remove, gallery vault, asset folder and editor tests | Automated pass; phone picker device pending |
| Shapes | `toggleShapesPanel` | create, duplicate, reorder, delete, vector-path tests | Automated pass |
| Multi-select | `setMultiMode` | multi-select, distribute/delete and lasso assertions | Automated pass |
| Pages | `togglePagesPanel` | page snapshot/import/export coverage in inspector tests | Automated pass |
| Features / Pro / Code | drawer toggles and `StudioCodeDrawerPanel` | Features drawer content test; Pro tools coverage; Code drawer tested through Flutter/Compose/XML switching | Automated pass for covered drawer paths; device pending |
| Hub | `ExternalEcosystemHubSheet` | toolbar launch and Hub tabs/actions have widget tests; external destinations are not opened in device QA | Automated pass for in-app Hub; external links device pending |
| AI / Voice | `toggleAiPanel`, `StudioAiCopilotEngine` | AI drawer/model/scoped command widget tests; voice needs microphone permission and real speech/device QA | Automated pass for in-app drawer; voice device pending |
| Team | `toggleTeamPanel` / `StudioCollabEngine` | collaboration state and panel widget tests; no two-device session here | Automated pass for local UI; sync device pending |
| HUD / HideBar / Pro mode | state toggles in `LayoutDebugController` | hide/show toolbar and dual-mode transitions have widget tests; HUD state visibility covered | Automated pass for tested state paths |
| Undo / Redo | `undo`, `redo` | design state and image-editor history coverage | Automated pass; manual interaction pending |
| Floating toolbar / panel drag and resize | `moveToolBarBy`, panel geometry handlers | panel grip drag/resize widget test | Automated pass; phone hit target pending |
| Mobile toolbar rail / contextual inspector | `DebugInspectorOverlay` horizontal rail; selected `Properties` panel docks right at ≤480dp | b235 regression asserts horizontal scroll direction, non-zero scroll range, and right-edge alignment on 390dp; panel controls retain full phone width | Automated pass after CI; touch feel device pending |

## Image and asset editing

| Tool | Source | Audit state |
|---|---|---|
| Pack browse and count | `_AssetDrawerPanel`; bundled + uploaded assets | b213 widget test verifies vertical grid and horizontal row axis, non-zero scroll extent, and finger-drag scroll offset; count is derived at runtime |
| Search and folders | `_AssetDrawerPanel`, asset folder controller | automated folder/filter coverage; inspect device with user's full 56+ assets |
| Select / replace / BG / add layer | asset tile tap, `applyImageToElement`, `applyBgImageToElement`, `addImageLayer` | automated replace/remove routing; device hit testing pending |
| Remove image | tray `Remove`, image-slot removal and empty-source sentinel | automated regression coverage exists |
| Crop / cutout / color / background-shadow | `StudioImageCutoutAndEditSheet` | source-wired, undo/redo and bitmap core have unit coverage; full phone gesture/pixel QA pending |
| Selected image slot drag / pinch / resize | controller gesture target + image-slot transforms | b207 focused unit test passed in CI for independent layer drag, pinch scaling and resize handle; physical touch feel pending |
| Pinch, crop frame, pan | image canvas `onScale*` / crop gesture logic | source-wired; high confidence requires physical touch check |
| Local upload / gallery | Android `bad_gym/asset_picker` channel | device pending because no ADB/Shizuku session is connected |

## Confirmed selection bug and repair

Before b205, `_resolveChain` combined exact element bounds with the expanded overflow hit areas for scaled `:Art` images. If a neighboring art box overlapped the expansion, the later-painted neighbor could win even while the finger was inside the intended image's own bounds. b206 resolves exact measured hits first and only consults expanded overflow bounds when no exact bounds contain the point. A regression test covers this overlap case. See `test/layout_debug_inspector_test.dart` (`overlapping overflow hit areas do not steal an exact image tap`).

## Current release evidence

### 2026-12-24 source session

- b240 (`520e3fb`) passed GitHub Actions run `51631251374`.
- b241 installer repair (`3d2e401`) passed GitHub Actions run `51635283592`.
  It stages through `/data/local/tmp`, attempts in-place update first, and does
  not remove an app after a user/policy rejection.
- b242 (`a2f14d2`) adds the Training Floor Graphite default design and a
  focused palette/serialization assertion. GitHub run `51637072970` passed
  analysis and widget tests, then was cancelled during the ARM64 build by a
  later source push; it is not a successful release run.
- b244 locally changes the dashboard workspace so matte themes skip the large
  backdrop blur while glass themes retain it. A focused widget test asserts
  both branches. GitHub Actions run `51641606824` passed format, analysis, full
  widget tests, optimized ARM64 APK build and signature verification. APK
  SHA-256: `32235cfbc0fe804e68aa4a8888b748615997021e8a8b59a4ecd826e6ddd37a0c`.
  Physical install/touch QA is still pending because the device bridge was
  unavailable; Firebase Test Lab was skipped because credentials were absent.
- b239 install attempt returned `INSTALL_FAILED_USER_RESTRICTED`. This session's
  ADB list is empty and `rish` reports Shizuku is not running. Do not claim the
  user's current app state, touch behavior or new theme rendering is device
  verified until the bridge is available.
- Latest APK staging/install metadata must be refreshed after the next approved
  install attempt; old b213 notes below are historical evidence only.

- b213 (`0f67886`, `1.0.5+213`) passed GitHub Actions run `51337782116`: Flutter format/analyze, full widget tests and coverage (including zoom/viewport and both asset scroll modes), optimized ARM64 build, APK signature checks, artifact upload and GitHub release publish.
- The release APK manifest reports package `com.badgym.bad_gym_member_intelligence`, versionName `1.0.5`, versionCode `213`; SHA-256 `30f776df7620811dcc2c79fd9e00b8af0dbf95ecf0a083ba5b62accac57cb73a`.
- The APK and matching `.sha256` are in `/sdcard/Download/BADGYM_APP/`; the folder has only b213 plus `BUILD_INFO.txt`. No ADB device or Shizuku bridge was attached, so install-time `dumpsys package`, physical touch feel, system picker permissions, gallery rendering and motion frame-rate remain device-pending.
- The phone snapshot records 24 edited element overrides. Asset paths in it are app-private paths on that phone; they are not available from GitHub or a clean install unless the matching asset files are imported.

Automated pass means the specific behavior has a focused automated assertion and passed CI. It does not imply physical-device interaction QA. Source wired means only that a handler exists; keep it unverified until tests or device evidence cover it.


## Mobile layout repair in b235

The Studio toolbar now keeps its controls in one horizontal swipe rail on phone widths instead of wrapping them into several rows. Selecting a dashboard element opens its properties inspector docked to the right edge, with the panel extending above the compact toolbar. The inspector can still be dragged/resized through its existing chrome. The b230 focused widget test checks rail direction and the inspector right edge at 390dp; finger accuracy, drag continuity and actual Android frame pacing still need a physical device.
