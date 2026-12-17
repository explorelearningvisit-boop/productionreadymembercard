# BAD GYM Studio — World-Class UI/UX, 3D & Motion Toolset Master Plan

Updated: 2026-12-17  
Branch: `grok/purple-neon-member-dashboard`  
Principle: Clean-room native Flutter re-engineering of every essential tool, workflow, and advanced configuration pattern found across **Figma, Framer, Spline 3D, Adobe XD, Sketch, Rive/Lottie, Penpot, and Webflow**—zero copyright cloning, zero external JS runtimes, deterministic JSON specs (`specVersion: 2`), and adaptive across Mobile, Tablet, and Laptop/Desktop.

---

## 1. Exhaustive World UI/UX Software Tool Matrix (Complete Checklist)

### A. Layout, Vector & Precision Geometry (Figma · Sketch · Penpot)
1. **Selection & Hit Engine**: Frontmost `zLayer` priority, `At tap` stacked layer switcher, `Lock / Unlock All`, `Hide / Isolate`, `Bring Front / Send Back`, `Portrait:Plate` vs `Portrait:Art` split selection, Multi-select Lasso + Batch Transform.
2. **Spatial Transform & Constraints**: Free `dx/dy` drag, 8-handle Resize (`widthScale`, `heightScale`), `widthAnchor` (`L`/`C`/`R`), `heightAnchorBottom`, Aspect Lock, `8dp` Grid Snap, `6`-Anchor Canvas Alignment (`←L`, `↔C`, `R→`, `↑T`, `↕M`, `B↓`).
3. **Asymmetric Geometry & Padding (`b150` ✅)**: Per-corner border radii (`rTL`, `rTR`, `rBR`, `rBL` presets `Leaf 24/4`, `Top Pill`, `Uniform R`) + Live Inner Padding (`paddingDelta` `0..24dp`).
4. **Hardware Blend Compositor (`b150` ✅)**: `Normal`, `Multiply`, `Screen`, `Overlay`, `SoftLight`, `Darken` color/texture blending.
5. **Vector Primitives & Repeat**: `Rect`, `Ellipse`, `Triangle`, `Line`, `Arrow`, `Star`, `Polygon`, `Pen` custom vector shapes, `Repeat 3×2` clone grid.
6. **Smart Canvas Guides (`b152` ✅)**: Live viewport horizontal/vertical center alignment cyan hairlines while dragging elements on canvas.

### B. Typography, Fills & FX (Figma · Affinity Designer · CSS/Webflow)
1. **Typography Inspector**: `Font` (`PlusJakartaSans`, `Roboto`, `serif`, `monospace`), `Size Δ`, `Weight` (`w400`..`w900`), `Letter Spacing`, `UPPERCASE`, Text Fill Color, Inline Pill Highlight, 2-Stop Text Gradient, Text Glow.
2. **Surface & Border Engine**: Solid Color, 2-Stop Vertical Gradient, Per-side Border Width (`Top`, `Right`, `Bottom`, `Left`), Soft Neumorphism (`Neumorph`), Elevation Shadow + Color, Opacity, Gaussian Layer Blur.
3. **Non-Destructive Image Pipeline (`applyStudioImageFx`)**: Independent Front Art, BG Image, Plate, and Multi-Layer Stack (`+Layer Above/Behind`), Zoom, Pan `X/Y`, Crop `T/B/L/R`, Flip `H/V`, Feather Edge Fade, Tint, `Fit` (`Auto`, `Cover`, `Contain`, `Stretch`), BG Wash.

### C. Motion Physics, Micro-Interactions & State Machines (Framer · Rive · After Effects)
1. **Loop & Reveal Motion Presets**: `14` smooth presets (`Spring Pop`, `Float 3D`, `Breathe`, `Glow Pulse`, `Shimmer`, `SlideUp`, `PopScale`, `Swing`, `RotateSlow`, etc.) + continuous `animSpeed` (`0.25x..3.0x`).
2. **Curves, Interactive States & Stagger (`b151` ✅)**:
   - **5 Curves**: `Ease`, `Linear`, `Bouncy`, `Snappy`, `Elastic` with overshoot-safe clamping (`Opacity` / `BoxShadow`) and `MediaQuery` reduced-motion compliance.
   - **Dual Touch + Cursor States**: `hoverLift` (`0..12dp`) + `pressScale` working identically on mobile touch press and laptop/tablet `MouseRegion` hover.
   - **Stagger Waves**: `animDelayMs` (`0`, `120`, `240`, `400ms`) with leak-free timer cleanup.
3. **Interactive Prototype Routing**: `tapModule` navigation bindings tested live in Preview/Tap mode.

### D. 3D Camera, Real-Time Gimbal & Frosted Materials (Spline 3D · Apple Glassmorphism)
1. **2D Touch Orbital Gimbal (`b152` ✅)**: Circular radar pad in `Pro → Spline 3D` for simultaneous touch/drag control of Pitch (`tiltXDeg`) and Yaw (`tiltYDeg`).
2. **3D Perspective Space (`b152` ✅)**: `tiltXDeg` (`-35°..+35°`), `tiltYDeg` (`-35°..+35°`), `depthZ` (`-120..+120` Z-axis scale & elevation), `rotationDeg` Z-Roll (`-180°..+180°`), `perspectiveDepth`, and `shadowBlur`.
3. **Real-Time Dynamic Specular Sheen & Glass Frost (`b152` ✅)**:
   - **Light Sheen (`specularSheen` `0..100%`)**: Specular catchlight whose angle orbits dynamically with Pitch/Yaw camera tilt.
   - **Variable Backdrop Glass (`frostBlur` `0..24dp`)**: Per-corner-clipped `BackdropFilter` frost with crisp glass rim edge.

### E. Design Systems, Tokens & Governance (Adobe XD · Zeroheight · Penpot)
1. **Theme-as-Preset Architecture (`Feature-as-Themes`)**: `Porcelain Minimal`, `Obsidian Fitness Dark`, `Spline 3D Bento`, `Framer Motion Glass`, plus custom user theme snapshots.
2. **Versioned State & Persistence**: `60`-step Undo/Redo history, `Pages` snapshots, deterministic JSON (`toJson`/`fromJson`, `specVersion: 2`), `Copy/Paste Style`, `Reset Element`, `Clean Cache`.
3. **Stage 4 Final Suite (`b153` 📋 Next)**:
   - **1-Tap Master Component Peer Sync**: `Sync to KPIs` / `Sync to Top Strip` to propagate typography, corner geometry, curves, 3D camera, and materials across sibling tiles identically.
   - **Live WCAG Contrast Guard**: Real-time `4.5:1 AA / Low Contrast` badge whenever text/background contrast fails accessibility guidelines.
   - **Visual Prototype Flow Inspector**: Interactive overview modal showing all active `tapModule` routes + 1-tap test jump + Responsive Viewport Preview (`320` / `360` / `390` / `Tablet Split`).

---

## 2. Adaptive Multi-Device Architecture (Mobile · Tablet · Laptop/Desktop)
- **Phone (`320–420dp`)**: Collapsible floating bottom pill bar + drawers anchored at `146dp` (`46dp` when `HideBar` active) so lower chips never obscure controls.
- **Tablet (`600–1024dp` Split Studio)**: `LayoutBuilder` places a live `390dp` device preview frame on the left and a docked Property Inspector on the right without blocking canvas interactions.
- **Desktop / Laptop (`1280dp+` 3-Pane IDE)**:
  - Left dock (`240dp`): Layer Hierarchy Tree + Asset Vault.
  - Center stage: Multi-device viewport canvas + `MouseRegion` cursor hover (`hoverLift`) + gimbal trackpad drag + scroll-wheel zoom.
  - Right dock (`300dp`): Inspector + Pro Studio suite + keyboard shortcuts (`Ctrl+Z`, `Ctrl+Y`, `Delete`, Arrow nudge `1dp`/`8dp`).

---

## 3. Staged Build Tracker
- **Stage 1 (`b150` ✅ CI `50112484020`, `60/60`)**: Per-corner radii (`rTL..rBL`), live inner `paddingDelta`, hardware `BlendMode`, toolbar-safe drawer docking (`146dp`/`46dp`).
- **Stage 2 (`b151` ✅ CI `50117264603`, `61/61`)**: 5 Spring/Easing Curves (`motionCurveIndex`), dual touch+cursor `hoverLift`, staggered `animDelayMs`.
- **Stage 3 (`b152` ✅ CI `50120162608`, `62/62`)**: `Spline 3D` 2D Orbital Gimbal Trackpad, Z-Axis `depthZ`, Z-Roll, Dynamic Specular Light Sheen (`specularSheen`), Variable `BackdropFilter` Glass Frost (`frostBlur`), and Live Smart Canvas Center Guides.
- **Stage 4 (`b153` ✅ Completed & Integrated)**: 1-Tap Master Component Peer Sync (`Sync Peers`), Live WCAG `4.5:1` Contrast Guard (`AA ✓` / `Auto Contrast`), Visual Prototype Flow Inspector (`Flow Map`), Multi-Device Viewport Switcher (`Auto` / `320` / `360` / `Tablet 680`), plus existing dashboard UI/UX fixes (4 flavor-cap KPI tiles in Purely Yogurt, crisp gradient-averaged Top Pill text contrast + shadows, radial aurora sky polish, and sculpted progress bar gloss).
