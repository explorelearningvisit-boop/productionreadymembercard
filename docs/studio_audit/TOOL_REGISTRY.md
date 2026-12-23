# Studio tool registry

Updated: 2026-12-23 · source build: `1.0.5+207` · phone design snapshot: 2026-12-22

## Toolbar controls

| Control | Source / handler | Behavior coverage | Audit state |
|---|---|---|---|
| Studio toggle | `studio_widgets.dart` · `toggleEnabled` | `layout_debug_inspector_test.dart`: toggle, bounds, tuner, no overflow | Automated pass |
| Edit / Tap | `toggleEditMode` | selection and prototype navigation tests | Automated pass |
| Grid / bounds / tags | `toggleGrid`, `toggleBounds`, `toggleShowAllTags` | toolbar visibility and measured-tag assertions | Automated pass |
| Zoom / viewport | `toggleCanvasZoom`, `cyclePreviewWidth` | source-wired; no dedicated gesture/viewport assertions located | Device pending |
| Layers | `toggleLayersPanel` | hierarchy, pack/unpack, layer-stack tests | Automated pass |
| Assets / Gallery / PhotoLab | `toggleAssetsTray`, `openGalleryInAssetsTray`, `_openQuickPhotoLab` | assign/remove, gallery vault, asset folder and editor tests | Automated pass; phone picker device pending |
| Shapes | `toggleShapesPanel` | create, duplicate, reorder, delete, vector-path tests | Automated pass |
| Multi-select | `setMultiMode` | multi-select, distribute/delete and lasso assertions | Automated pass |
| Pages | `togglePagesPanel` | page snapshot/import/export coverage in inspector tests | Automated pass |
| Features / Pro / Code | drawer toggles and `StudioCodeDrawerPanel` | source-wired; broad panels have no single end-to-end assertion | Source wired |
| Hub | `ExternalEcosystemHubSheet` | opens external ecosystem dialog | Source wired; external links need device check |
| AI / Voice | `toggleAiPanel`, voice command engine | source-wired, requires model/mic/device permissions | Device pending |
| Team | `toggleTeamPanel` / `StudioCollabEngine` | collaboration state tests exist; no two-device session here | Device pending |
| HUD / HideBar / Pro mode | state toggles in `LayoutDebugController` | visibility and mode tests | Source wired |
| Undo / Redo | `undo`, `redo` | design state and image-editor history coverage | Automated pass; manual interaction pending |
| Floating toolbar / panel drag and resize | `moveToolBarBy`, panel geometry handlers | panel grip drag/resize widget test | Automated pass; phone hit target pending |

## Image and asset editing

| Tool | Source | Audit state |
|---|---|---|
| Pack browse and count | `_AssetDrawerPanel`; bundled + uploaded assets | Four-column vertical grid and one-row horizontal mode are implemented; phone count is derived at runtime |
| Search and folders | `_AssetDrawerPanel`, asset folder controller | automated folder/filter coverage; inspect device with user's full 56+ assets |
| Select / replace / BG / add layer | asset tile tap, `applyImageToElement`, `applyBgImageToElement`, `addImageLayer` | automated replace/remove routing; device hit testing pending |
| Remove image | tray `Remove`, image-slot removal and empty-source sentinel | automated regression coverage exists |
| Crop / cutout / color / background-shadow | `StudioImageCutoutAndEditSheet` | source-wired, undo/redo and bitmap core have unit coverage; full phone gesture/pixel QA pending |
| Selected image slot drag / pinch / resize | controller gesture target + image-slot transforms | b207 focused unit test added; awaiting CI; physical touch feel pending |
| Pinch, crop frame, pan | image canvas `onScale*` / crop gesture logic | source-wired; high confidence requires physical touch check |
| Local upload / gallery | Android `bad_gym/asset_picker` channel | device pending because no ADB/Shizuku session is connected |

## Confirmed selection bug and repair

Before b205, `_resolveChain` combined exact element bounds with the expanded overflow hit areas for scaled `:Art` images. If a neighboring art box overlapped the expansion, the later-painted neighbor could win even while the finger was inside the intended image's own bounds. b206 resolves exact measured hits first and only consults expanded overflow bounds when no exact bounds contain the point. A regression test covers this overlap case. See `test/layout_debug_inspector_test.dart` (`overlapping overflow hit areas do not steal an exact image tap`).

## Release verification

Do not mark b205 verified until GitHub Actions has passed the full Flutter test/analyze/format/build workflow and the APK versionCode is confirmed. Physical Android install and `dumpsys package` were not possible in this environment because no device bridge was attached. APK size and install behavior must be recorded from the CI artifact/device, not inferred from source.
