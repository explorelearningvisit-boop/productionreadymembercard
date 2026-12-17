# BAD GYM Studio — Clean-Room UI/UX & 3D Pro Toolset Roadmap

Created: 2026-12-17  
Branch: `grok/purple-neon-member-dashboard`  
Principle: Pure native Flutter clean-room engineering of industry-standard vector layout, interactive motion, 3D camera/material, and design-system workflows—with zero third-party copyright assets or proprietary cloning, organized so any beginner can design visually.

---

## Verified Foundation Already Built (`b131`–`b149`)
- Multi-layer `DebugBoundsTag` selection (`At tap`), frontmost `zLayer` priority, `Portrait:Art` vs `Portrait:Plate` independent targeting, and always-visible `🔓 Unlock` header banner.
- Canvas drag (`dx`/`dy`), corner/edge resize, aspect lock, `8dp` grid snap, `6`-anchor Canvas Alignment (`←L`, `↔C`, `R→`, `↑T`, `↕M`, `B↓`), and draggable/hideable bottom toolbar (`HideBar` / `Drag Bar`).
- Typography overrides (`Font`, `Size`, `Weight`, `Spacing`, `UPPER`, `Color`, `Highlight`, `Gradient`, `Glow`), Box fills (`Solid`, `2-Stop Gradient`, `Per-side Border`, `Shadow`, `Neumorph`, `Opacity`, `Blur`), and full `applyStudioImageFx` (`Zoom`, `Shift`, `Fade`, `EdgeFade`, `Blur`, `Rot`, `Crop T/B/L/R`, `Flip H/V`, `Tint`).
- Persistent Asset Drawer (`Pin Tray`, `Upload PNG/ZIP`, `URL Import`, `+Layer Above/Behind`), `14` Motion presets, `pressScale`, `tapModule` link, Vector Shapes (`Rect`, `Ellipse`, `Triangle`, `Line`, `Arrow`, `Star`, `Polygon`, `Pen`, `Text`), `Repeat 3×2`, `Pages` snapshots, `Undo/Redo` (60 steps), and `Pro Studio` (`Figma · Framer · Spline 3D · Adobe XD` tabs).

---

## Staged Master Plan

### Stage 1 (`b150`) — Precision Layout, Per-Corner Geometry, Blend Compositor & Smart Guides
- **Per-Corner Border Radius (`rTL`, `rTR`, `rBR`, `rBL`)**: Asymmetric pill/cut-corner shaping (`e.g., 24/4/24/4` leaf corners) rendered on any container or card.
- **Layer & Image Blend Modes (`blendModeIndex`)**: Clean `Normal`, `Multiply`, `Screen`, `Overlay`, `SoftLight`, `Darken` compositing for textures, overlays, and artwork.
- **Live Inner Padding (`paddingDelta`)**: Per-component inner spacing adjustment (`-4..+20dp`) directly from `Box/BG` & `Pro → Figma`.
- **Smart Canvas Center Guides**: Crisp cyan alignment hairlines rendered dynamically during drag whenever an element aligns to viewport horizontal/vertical centers.

### Stage 2 (`b151`) — Interactive Motion Physics, Dual States & Stagger
- **Spring Curve Selector (`linear`, `easeInOut`, `bouncySpring`, `snappySpring`, `elasticOut`)** driving live element & tap transitions.
- **Interactive Hover/Press Component States**: Independent active-press fill tint + elevation lift on tap in Preview mode.
- **Staggered Entrance Delays (`animDelayMs`)**: Sequence ripples across 4 KPI tiles or rail navigation items.

### Stage 3 (`b152`) — Real-Time 3D Camera Gimbal, Specular Lighting & Frosted Glass Material
- **2D Touch Gimbal Trackpad**: Drag directly on a circular 3D gimbal pad in `Pro → Spline 3D` to orbit `tiltXDeg` / `tiltYDeg` visually.
- **Z-Axis Translation (`depthZ`) & Z-Roll (`rotationZ`) + Dynamic Light Sheen**: Directional specular reflection shifting live with 3D pitch/yaw.
- **Variable Backdrop Glass Blur (`frostBlur`)**: Adjustable `BackdropFilter` frost intensity per panel.

### Stage 4 (`b153`) — Design Systems, Component Peer Sync & WCAG Contrast Guard
- **1-Tap Master Component Sync (`Sync to KPIs` / `Sync to Top Strip`)**: Propagate font, radius, 3D tilt, fill, and border across peer components identically.
- **Live WCAG Contrast Guard**: Automatic `AA / Low Contrast` warning badge in Text & Color pickers whenever text and background contrast falls below `4.5:1`.
- **Visual Prototype Flow Inspector**: Overview sheet showing all interactive `tapModule` routes with 1-tap test jump.
