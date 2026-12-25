# Studio Editor — Figma / Adobe XD parity roadmap + reuse guide

Owner direction (b67): study Figma (mobile) + Adobe XD feature sets,
cover them layer-wise in our editor, and keep the whole studio as a
**separate, reusable module** (`lib/studio_editor/`) so any future
Android project can integrate it copy-paste style.

## Reuse in another project (5 steps)

1. Copy `lib/studio_editor/` (`studio_controller.dart`,
   `studio_widgets.dart`, `studio_models.dart`, `README.md`).
2. Add the `MethodChannel` methods from
   `android/.../MainActivity.kt` (search `saveProcessedImage`):
   `pickImage`, `listUploadedImages`, `listAssetFolders`,
   `createAssetFolder`, `moveUploadedImage`, `deleteUploadedImage`,
   `saveProcessedImage`, `saveOverrides`, `loadOverrides`,
   `saveSpecToDownloads`.
3. Add `<uses-permission android:name="android.permission.INTERNET"/>`
   (URL image import).
4. Wrap elements with `DebugBoundsTag(label: '...')`; text layers read
   `dbg.effectiveText('<id>', fallback)` + `overrideFor('<id>')` style
   fields so the Text tab works everywhere.
5. Mount `DebugInspectorOverlay()` + `StudioZoomCanvas` in the host
   screen's Stack. Done — selection, panels, assets, undo, persistence
   and spec export come along.

## Feature parity (Figma / XD → our studio)

| Feature | Figma/XD | BAD GYM studio | Status |
|---|---|---|---|
| Tap-to-select + drill into nested layers | ✓ | ✓ (tap text glyphs selects the text layer directly) | done |
| Properties panel (position/size/rotation) | ✓ | ✓ Move/Size tab | done |
| Scale / width / height | ✓ | ✓ (Height clips, never squashes) | done |
| Fill colour / gradient | ✓ | ✓ BG Tint + BG2 gradient pair, per component | done |
| Background image fill | ✓ | ✓ Set BG Img (gallery or URL import) | done |
| Image crop (scale + offset) | ✓ | ✓ Img/Anim Crop ×/X/Y + Clip Inside toggle | done |
| Opacity / blur / shadow | ✓ | ✓ Box/BG sliders | done |
| Corner radius / border | ✓ | ✓ | done |
| Layer order (front/back) | ✓ | ✓ Layer chips + hit priority | done |
| Hide / lock layer | ✓ | ✓ | done |
| Multi-select + apply once | ✓ | ✓ long-press adds rings; every panel change applies to all | done |
| Align / distribute | ✓ | ✓ (centre align, equal-gap spacing) | done |
| Lasso select | ✓ | ✓ Multi mode | done |
| Undo / redo | ✓ | ✓ (transaction snapshots) | done |
| Copy / paste style | ✓ | ✓ | done |
| Components / reusable styles | ✓ | partial — named token palettes + pages | partial |
| Auto-layout | ✓ | ✗ (absolute positioning model) | skipped by design |
| Vector pen / path editing | ✓ | ✗ (shapes library instead) | skipped |
| Comments / collaboration | ✓ | ✗ needs backend | future |
| Version history | ✓ | partial — saved pages + Design File export | partial |
| Plugins / dev-mode inspect | ✓ | ✓ Design File doubles as the spec handoff | done |
| AI image generation | ✓ (Figma AI) | ✗ needs API key/backend — URL import instead | future (key required) |
| Background removal | ✓ | ✗ needs ML model/backend | future |
| Stock library search | ✓ | partial — bundled PulseVault pack + URL import | partial |

## Rules that keep the module reusable

- Everything studio-specific lives in `lib/studio_editor/`; host code
  only gains `DebugBoundsTag` wrappers + `effectiveText` reads.
- New text in host widgets MUST follow the tag rules in
  `lib/studio_editor/README.md` (probe-suffix ordering trap).
- Never hardcode studio behaviour into dashboard widgets beyond the
  `dbg.` read pattern — predictability beats cleverness (see b67
  art-frame revert: one crop mechanism, not three).
