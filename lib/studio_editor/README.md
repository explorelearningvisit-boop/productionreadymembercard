# Visual Studio Editor — portable module

A Figma-style on-device editor for any Flutter app: tap any component to
select it (tap again to drill into its inner layers), drag to move,
drag corners to resize, pinch to scale, then edit text, colours, border,
shadow, rotation, icons, images and animation presets from the inspector.
Free-form Rect / Triangle / Ellipse / Line / Text shapes can be added,
duplicated and restacked. Everything persists as JSON overrides, with
undo/redo and a full spec export.

## Lift this into another project (5 minutes)

1. Copy this whole folder to the target project: `lib/studio_editor/`.
2. Add the overlay once, above your screen content in a `Stack`:

   ```dart
   import 'package:<your_app>/studio_editor/studio_editor.dart';

   Stack(children: [
     YourScreen(),
     const Positioned.fill(child: SafeArea(child: DebugInspectorOverlay())),
   ])
   ```

3. Wrap each widget you want selectable/editable:

   ```dart
   DebugBoundsTag(
     label: 'PlayButton',          // unique, stable id
     radius: 12,
     child: ElevatedButton(...),
   )
   ```

   Text that should be editable gets its own nested tag, e.g.
   `label: 'PlayButton:Val'` around the `Text` — the inspector's Text tab
   routes container → `:Val` / `:Label` / `:Title` / `:Text` automatically.
   Images can use `ctrl.effectiveImage(id, fallback)` /
   `ctrl.buildResolvedImage(...)` from `LayoutDebugController.instance`
   so asset swaps render everywhere the id is used.
4. (Optional, for uploads + persistence) in the target's `MainActivity.kt`
   add a `MethodChannel` named `bad_gym/asset_picker` implementing:
   `pickImage`, `listUploadedImages`, `deleteUploadedImage`,
   `saveOverrides`, `loadOverrides`, `saveSpecToDownloads`.
   Copy the handler from the BAD GYM `MainActivity.kt` and rename the
   channel + the spec filename (`BADGYM_STUDIO_SPEC.json`) if you like.
   Without the channel the editor still works — picks/persistence simply
   no-op and edits live in memory for the session.

## Rules that keep it working in a new app

- One unique `label` per editable element; keep ids stable across builds
  (persisted overrides key on them).
- Edit mode is owned by the overlay barrier: while `Edit` is on, taps
  select instead of navigating. `Tap` mode hands pointers back to the app.
- `Zoom` mode swaps editing for canvas pan/pinch inspection.
- Shapes are studio-only canvas primitives (`Shape:rect1`, …) persisted
  inside the same JSON; they never affect the clean app UI.
- Feature parity plan (Figma/Framer/XD → this module): see
  `docs/STUDIO_FEATURE_ROADMAP.md` in the BAD GYM repo.
