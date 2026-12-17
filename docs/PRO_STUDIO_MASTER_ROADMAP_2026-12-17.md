# BAD GYM Studio — Clean-Room UI/UX & 3D Pro Toolset Master Blueprint

Updated: 2026-12-17  
Branch: `grok/purple-neon-member-dashboard`  
Principle: Pure native Flutter clean-room engineering of industry-standard vector layout, interactive motion physics, 3D camera/material, and design-system workflows—zero third-party copyright assets or proprietary cloning, structured so any beginner can design visually while running deterministically across Mobile, Tablet, and Laptop/Desktop.

---

## 1. Master Tool List (Clean-Room Pro Suite)

### A. Vector & Layout Engine (Figma-Class)
- **Smart Selection & Multi-Layer Hit Resolver**: Frontmost `zLayer` priority, `At tap` stacked layer switcher, `Portrait:Art` vs `Portrait:Plate` independent targeting, `🔓 Unlock` banner, Lock/Hide/Front/Back/Reset.
- **Transform & Geometry**: Direct canvas drag (`dx`/`dy`), 8-point corner/edge resize, Aspect Lock, `8dp` Grid Snap, `6`-Anchor Canvas Alignment (`←L`, `↔C`, `R→`, `↑T`, `↕M`, `B↓`).
- **Stage 1 (`b150` ✅)**: Per-Corner Radius (`rTL`, `rTR`, `rBR`, `rBL` presets `Leaf 24/4`, `Top Pill`, `Uniform R`), Hardware `BlendMode` Compositor (`Normal`, `Multiply`, `Screen`, `Overlay`, `SoftLight`, `Darken`), and Live Inner `Padding` (`0..24dp`).
- **Primitives & Repeat Grid**: Vector Shapes (`Rect`, `Ellipse`, `Triangle`, `Line`, `Arrow`, `Star`, `Polygon`, `Pen`, `Text`) + `Repeat 3×2`.

### B. Interactive Motion & Micro-States (Framer-Class)
- **Motion Library**: `14` real-time presets (`Spring Pop`, `Float 3D`, `Breathe`, `Glow Pulse`, `Shimmer`, `Wave`, `Swing`, `RotateSlow`, etc.) + continuous `animSpeed` (`0.25x..3.0x`).
- **Stage 2 (`b151` ✅)**: Spring & Easing Curves (`Ease`, `Linear`, `Bouncy`, `Snappy`, `Elastic`), Interactive Hover/Tap Lift (`hoverLift` `0..12dp` + `pressScale` micro-bounce on mobile touch & desktop cursor), and Staggered Entrance Delays (`animDelayMs`: `0`, `120`, `240`, `400ms`).
- **Prototype Flows**: Interactive `tapModule` navigation routes tested live in Preview/Tap mode.

### C. 3D Camera, Materials & Glass (Spline 3D-Class)
- **Camera & Perspective**: Live `tiltXDeg` Pitch, `tiltYDeg` Yaw, `perspectiveDepth`, and 1-tap isometric presets (`Flat`, `3D Card`, `Iso Left`, `Iso Right`, `Hero Depth`).
- **Stage 3 (`b152` 📋)**: 2D Touch Gimbal Trackpad (circular orbital drag), Z-Axis Depth (`depthZ`) + Z-Roll (`rotationZ`) + Dynamic Light Sheen, and Variable `BackdropFilter` Frost (`frostBlur`).

### D. Design Systems, Typography & Governance (Adobe XD / Tokens-Class)
- **Theme Engine (`Feature-as-Themes`)**: `Porcelain Minimal`, `Obsidian Fitness Dark`, `Spline 3D Bento`, `Framer Motion Glass`, plus custom JSON Export/Import & `Pages` snapshots (`60`-step Undo/Redo).
- **Stage 4 (`b153` 📋)**: 1-Tap Master Component Sync (`Sync to KPIs` / `Sync to Top Strip`), Live WCAG Contrast Guard (`AA / Low Contrast` warning badge), and Visual Prototype Flow Graph Inspector.

---

## 2. Core Engineering Concepts & Architecture
1. **Non-Destructive Override Graph**: Base dashboard widgets remain clean; every customization lives inside `ElementOverride` (`toJson`/`fromJson`, `specVersion: 2`), allowing atomic Undo/Redo, Reset Element, and Clean Cache Recovery.
2. **Unified Image FX Pipeline (`applyStudioImageFx`)**: One composable shader/clip/transform pipeline powers Front Art, Card BG Images, `Portrait:Plate`/`Portrait:Art`, and stacked `StudioImageLayer` overlays identically.
3. **Reduced-Motion & Accessibility Safety**: Motion wrappers inspect `MediaQuery.maybeDisableAnimationsOf(context)`, clamping overshoot curves (`elasticOut`, `easeOutBack`) cleanly so zero `Opacity` or `BoxShadow` runtime assertions can occur.

---

## 3. Multi-Device Execution (Mobile · Tablet · Laptop/Desktop)
Running on the same Flutter codebase across form factors:
- **Mobile (`320–420dp`)**: Single-column dashboard + collapsible bottom pill bar (`Drag Bar`, `HideBar`) + docked drawers anchored at `146dp` (`46dp` when toolbar hidden) above the pill bar so controls never overlap.
- **Tablet (`600–1024dp` Split Studio)**: Responsive `LayoutBuilder` splits into a `390dp` live device canvas on the left and a persistent side Property Inspector / Asset Tray on the right—no drawer occluding the canvas.
- **Laptop / Desktop (`1280dp+` 3-Pane IDE)**:
  - Left dock (`240dp`): Live Hierarchical Layer Tree + Asset Pack Vault.
  - Center stage: Multi-device viewport frame switcher (`320` / `360` / `390` / `Tablet`) with zoom/pan, `MouseRegion` hover states (`hoverLift` active on cursor hover!), and scroll-wheel canvas zoom.
  - Right dock (`300dp`): Persistent Inspector + Pro Suite tabs + Keyboard Shortcuts (`Ctrl+Z` Undo, `Ctrl+Y` Redo, `Delete`, Arrow nudge `1dp`/`8dp`).

---

## 4. Multi-Role Senior Engineering Review Matrix
| Role | Architectural Responsibility & Guardrails |
| :--- | :--- |
| **Senior Flutter Architect** | Keep `ElementOverride` pure immutable value objects, avoid global rebuild churn via `ListenableBuilder` scoping, and ensure zero `Timer` leaks on widget `dispose`. |
| **Android UI/UX Designer** | Maintain `360dp` crisp hierarchy (`CheckIn`/`Freeze`, `Portrait`, `Payment`, `Membership`, `4 KPI Tiles`), `>=48dp` interactive targets, smooth spring micro-interactions, and non-overlapping floating toolbars. |
| **Backend / Schema Engineer** | Versioned JSON persistence (`specVersion: 2`), deterministic round-trip serialization (`toJson`/`fromJson`), backwards-compatible clamping defaults so older backups never crash new builds. |
| **QA / Test Engineer** | Automated widget regression suite (`60+` tests on `360×780`, layout overflow assertions, `ensureVisible` hit-testing, JSON serialization, zero uncaught exceptions). |
| **Security Engineer** | Strict file-path sanitization on local asset/ZIP imports (block `..` traversal / ZIP-slip), `http`/`https`-only URL import validation, no hardcoded secrets/credentials, and SHA-256 verified release APKs. |

---

## 5. Staged Release Progress
- **Stage 1 (`b150` ✅ Verified on CI `50112484020`, `60/60` tests)**: Per-corner radius (`rTL..rBL`), hardware `BlendMode` compositor, live inner padding (`0..24dp`), and toolbar-safe drawer docking (`146dp`/`46dp`). *(Smart Canvas Center Guides planned as Stage 1 polish or bundled with Stage 3 Canvas HUD.)*
- **Stage 2 (`b151` 🚧 Active)**: Motion Curve Selector (`Ease`, `Linear`, `Bouncy`, `Snappy`, `Elastic`), Hover/Tap Elevation Lift (`hoverLift` on both mobile touch & desktop `MouseRegion`), and Staggered Entrance Delays (`animDelayMs`: `0..600ms`) with safe overshoot clamping & reduced-motion support.
- **Stage 3 (`b152` 📋 Next)**: 2D Touch Gimbal Trackpad, Z-Axis `depthZ` + `rotationZ` + Dynamic Light Sheen, `BackdropFilter` Variable Glass Frost (`frostBlur`), plus Smart Canvas Center Hairlines.
- **Stage 4 (`b153` 📋 Final)**: 1-Tap Master Component Peer Sync, Live WCAG `4.5:1` Contrast Guard, Visual Prototype Flow Inspector, and Tablet/Desktop Responsive Split-Pane Studio Preview.
