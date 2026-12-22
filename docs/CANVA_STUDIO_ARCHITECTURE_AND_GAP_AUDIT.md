# BAD GYM Unified Creative & UI/UX Studio — Architecture & Gap Audit

Mapping the full Canva + Figma + Framer Visual Suite breakdown against the current **BAD GYM Member Intelligence Flutter (`3.50.1`)** codebase (`b202`, branch `grok/purple-neon-member-dashboard`), separating **Implemented Offline Modules** from **Planned Next Stages** with zero false claims.

---

## 1. Current Live Studio Architecture (Verified in `b202`)

| Module | Implementation in `lib/studio_editor/` & Android | Status |
|---|---|---|
| **Photo & Cutout Studio** | [image_studio_editor.dart](file:///data/user/0/ai.antigem/files/home/projects/bad-gym/lib/studio_editor/image_studio_editor.dart), [mlkit_subject_segmenter.dart](file:///data/user/0/ai.antigem/files/home/projects/bad-gym/lib/studio_editor/mlkit_subject_segmenter.dart), [pro_photo_editor_bridge.dart](file:///data/user/0/ai.antigem/files/home/projects/bad-gym/lib/studio_editor/pro_photo_editor_bridge.dart) (`pro_image_editor 14.36.0`), [MainActivity.kt](file:///data/user/0/ai.antigem/files/home/projects/bad-gym/android/app/src/main/kotlin/com/badgym/bad_gym_member_intelligence/MainActivity.kt) | Live offline: ML Kit Subject Segmentation, Multi-subject isolation, Erase/Restore/Wand brushes, Feather/Defringe, Checkerboard Dark/Light/White, Pro FX filters/crop/rotate/flip |
| **Visible-Only Trim & Export** | [studio_format_exporter.dart](file:///data/user/0/ai.antigem/files/home/projects/bad-gym/lib/studio_editor/studio_format_exporter.dart), `Trim Visible ✂` in [studio_widgets.dart](file:///data/user/0/ai.antigem/files/home/projects/bad-gym/lib/studio_editor/studio_widgets.dart) | Live offline: crops oversized BG/FG graphics to card's visible sub-rect as `.webp`, exports PNG / WebP / JPG |
| **Layers, Shapes & Vector Studio** | [studio_controller.dart](file:///data/user/0/ai.antigem/files/home/projects/bad-gym/lib/studio_editor/studio_controller.dart), [poster_theme_painters.dart](file:///data/user/0/ai.antigem/files/home/projects/bad-gym/lib/studio_editor/poster_theme_painters.dart), [studio_svg_lottie_hub.dart](file:///data/user/0/ai.antigem/files/home/projects/bad-gym/lib/studio_editor/studio_svg_lottie_hub.dart) (`flutter_svg 2.6.0`) | Live offline: Multi-layer z-ordering, clip/overflow toggle, Lock/Hide, Undo/Redo, 0.05x–100x zoom, `Curve H` / `Swing` / `Rim Glow` / `Dot Grid` / `Gloss` parametric Bezier vectors, 10 built-in SVGs |
| **Effects, Glass, Neumorph & Skeuomorphism** | [studio_models.dart](file:///data/user/0/ai.antigem/files/home/projects/bad-gym/lib/studio_editor/studio_models.dart), [dashboard_primitives.dart](file:///data/user/0/ai.antigem/files/home/projects/bad-gym/lib/widgets/dashboard_primitives.dart), [studio_motion_mesh_panel.dart](file:///data/user/0/ai.antigem/files/home/projects/bad-gym/lib/studio_editor/studio_motion_mesh_panel.dart) (`mesh_gradient 1.3.8`) | Live offline: Global `Box` (`glass/neumorph/skeuoMatte/glossPlate`), `Rim` (`glassRim/neumorphBevel/dualUnderGlow/gradient`), `TextFx` (`neumorphEmboss/metallic/neonGlow`), GPU Mesh palettes, 5 reference flagship themes |
| **Motion & Icons** | [studio_motion_mesh_panel.dart](file:///data/user/0/ai.antigem/files/home/projects/bad-gym/lib/studio_editor/studio_motion_mesh_panel.dart) (`flutter_animate 4.5.2`), [studio_svg_lottie_hub.dart](file:///data/user/0/ai.antigem/files/home/projects/bad-gym/lib/studio_editor/studio_svg_lottie_hub.dart) (`lottie 3.5.1`), [studio_open_directory.dart](file:///data/user/0/ai.antigem/files/home/projects/bad-gym/lib/studio_editor/studio_open_directory.dart) (`lucide_icons_flutter 4.0.5`) | Live offline: 6 Framer-style presets, 3 offline Lottie JSON animations, 32 Lucide stroke icons, element-level entrance/loop motion |
| **AI Design Memory (Uninstall-Safe)** | `AI_DESIGN_MEMORY/` in `/sdcard/Download/BADGYM_ASSETS_INBOX/` (`DESIGN_CHANGELOG.txt`, `LATEST_DESIGN_SPEC.json`, `assets/`) | Live offline (`b202`): auto-saves portable asset copies & human+AI precision changelog and restores on fresh install |

---

## 2. Prioritized Roadmap for Next Stages (Pure Dart / Android Native — Zero API Keys)

1. **Stage `b203` — Canva Phase 1/2 Quick Wins (~1.5 MB total, 100% offline)**:
   - **Brand Kit Manager**: store multiple Brand Profiles (Brand Name, Logo, Primary/Secondary/Accent colors, Heading/Body Font) and apply in 1 tap across the dashboard or templates.
   - **Custom QR Code Generator** (`qr_flutter` pure Dart) for instant gym check-in, UPI due payment, or promo card QR stickers directly addable to any layer.
   - **PDF Standard / High-Res (`1x/2x/3x/4x`) Export** (`pdf` pure Dart package, zero native bloat) + **Canvas Multi-Scale PNG/WebP/JPG Snapshot Export**.
2. **Stage `b204` — Vector Pen / Path Builder & Typography Studio**:
   - Interactive on-canvas quadratic/cubic Bezier anchor editor + custom SVG import/placement directly onto any dashboard card/layer.
   - Hindi Devanagari font tuning + curved/warped text painter + Bulk Text / Price CSV batch card preview.
3. **Stage `b205` — Video / Multi-Frame GIF Studio & Server-Optional GenAI Hooks**:
   - Native Android `MediaMuxer` / `MediaCodec` (zero retired-FFmpegKit bloat!) OR frame-by-frame animated GIF export (`image` package pure Dart) for turning dashboard promos into shareable animated reels/GIFs.
   - Optional user-supplied endpoint support for heavy generative AI (Inpaint / Upscale / Text-to-Image) without ever hardcoding keys in the APK.
