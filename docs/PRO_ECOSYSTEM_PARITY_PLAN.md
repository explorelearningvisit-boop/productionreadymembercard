# BAD GYM · Pro Design Ecosystem Parity & Zero-Rebuild Architecture Plan

> Created: 2026-12-26 · Audited Live Tools via Browser MCP: **Framer (`Funny Brand`)**, **Spline (`3D Starter File`)**, **Canva (`Design Editor`)**, **Motion.dev (`Framer Motion`)**, plus **Figma** & **Adobe XD** specs.

---

## 1. Live Audited Tool Taxonomy -> BAD GYM Studio Parity Map

| Platform | Real Audited Workspace Tools & Properties | BAD GYM Flutter Implementation Target | Status |
|---|---|---|---|
| **Figma** | Properties Inspector, Auto-Layout padding/gap, Constraints pins (`L/R/T/B/Scale`), Blend Modes (`Normal..Difference`), Per-corner radius, Layer Stack (`Forward/Back/Lock`), Pen Bezier vectors | `_ProToolsDrawerPanel` Tab `0 (Figma)` + `_StudioInspectorPanel` (`Clip/4-Edge T/R/B/L`, `Layers`, `Shapes`, `Multi + Sync→N`, `CornerTL..BL`, `Blend`) | Active (`b257`–`b260`) |
| **Framer & Motion.dev** | Breakpoint frames (`Phone 360 / Tablet 768 / Desktop 1200`), Spring Physics (`Stiffness`, `Damping`, `Mass`), Gestures (`WhileHover`, `WhileTap`, `WhileDrag`, `ScrollTimeline`), `AnimatePresence`, FX Blur/Depth | `_ProToolsDrawerPanel` Tab `1 (Framer)` + `_MotionStudioDrawerPanel` (`34 Animations`, `Spring`, `HoverLift`, `PressScale`, `Device Profile`) | Active (`b256`–`b260`) |
| **Spline 3D** | `Frame`, `Auto Zoom`, `Light` rig, `Ambient Shadows`, `Global Illumination`, `Effects` (`Fog`, `Sky`, `God Rays`), `MatCap` (`Silver/Chrome`, `Black/Obsidian`, `Clay`, `Holo`), `Glass Noise`, `Orbit Tilt X/Y`, `Extrude Depth Z` | `_ProToolsDrawerPanel` Tab `2 (Spline 3D)` + `Studio3DMeshPreview` (`Tilt X/Y`, `Depth Z`, `Z-Roll`, `Glass Frost`, `Light Sheen`, `MatCap`) | Active (`b250`–`b260`) |
| **Canva** | Left Side Panel (`Templates`, `Elements`, `Text`, `Uploads`, `Tools`, `Projects`, `Apps`), `Magic Layers`, `1-Tap AI Background Remover`, Font Pairings, Zoom slider | `_ProToolsDrawerPanel` Tab `5 (Canva & Sync)` + `PhotoLab` (`ML Kit Subject Segmentation` + `StudioBitmapEngine` Cutout) + `_MenuRailStudioDrawerPanel` + `_AssetDrawerPanel` | Adding `b260` |
| **Adobe XD** | Repeat Grid / `Sync → All Siblings`, Responsive Resize, Component States, Artboard Prototype Wiring (`On Tap -> Module`) | `syncStyleToSiblings` (`b257`) + `_ProToolsDrawerPanel` Tab `3 (Adobe XD)` | Active (`b257`+) |

---

## 2. Architecture: Zero-Rebuild Instant Studio → User Live Sync (`b260`)

- **Problem**: Previously, Studio (`com.badgym.bad_gym_member_intelligence`) saved edits only to its private `filesDir/debug_studio_overrides.json`, while `BAD GYM User` (`com.badgym.bad_gym_member_intelligence.user`) read its own isolated `filesDir`, forcing a GitHub commit + CI rebuild to see edits in the User app.
- **Solution (Instant Android Sync — <100ms, Zero GitHub Push)**:
  1. Studio writes every saved state change to shared Scoped Storage `BADGYM_ASSETS_INBOX/AI_DESIGN_MEMORY/BADGYM_LIVE_SYNC.json` (wrapped with monotonic epoch timestamp `ts`) AND dispatches an explicit Android Broadcast `com.badgym.LIVE_DESIGN_SYNC` directly to `com.badgym.bad_gym_member_intelligence.user` (`<queries>` visibility declared in `AndroidManifest.xml`).
  2. `BAD GYM User` listens via a registered `BroadcastReceiver` AND checks `MediaStore` `BADGYM_LIVE_SYNC.json` inside `MainActivity.onResume()` + Flutter `AppLifecycleState.resumed`, pushing `onLiveSyncSpec` directly into `LayoutDebugController.importSpecJson(...)` live without restarting or rebuilding.

---

## 3. Architecture: Unified Protected Phone Asset Vault (Stop 300 MB APK Bloat)

- **Root Cause**: Bundling `assets/material_pack/inbox/PulseVault/` (`166 MB`) inside the APK duplicated assets already preserved in `/sdcard/Download/BADGYM_ASSETS_INBOX/`.
- **Solution (`b260`+)**:
  1. `MainActivity.syncSharedPhoneVaultIntoLocal()` queries BOTH legacy directories AND Android 11+ **Scoped Storage `MediaStore.Downloads` (`%BADGYM_ASSETS_INBOX%`) + `MediaStore.Images.Media` (`%BADGYM_Studio%`)**, so both **Studio** and **BAD GYM User** fetch shared assets reliably from one protected mobile folder.
  2. `buildStudioRawImage()` automatically checks `/sdcard/Download/BADGYM_ASSETS_INBOX/shared_vault/<basename>`, `AI_DESIGN_MEMORY/assets/<basename>`, `from_chat/<basename>`, and `/sdcard/Pictures/BADGYM_Studio/<basename>` whenever an asset path is not bundled in the APK.
  3. Assets stay safely on phone storage and only upload to GitHub when explicitly synced via `bash tool/sync_shared_vault.sh`.

---

## 4. Responsive Workspace Targets (Mobile · Tablet · Laptop · Desktop)

- **Mobile (`< 600dp`)**: Single horizontal swipe Toolbar (`Menus`, `Motion`, `Shapes`, `Assets`, `Pro`, `Themes`, `AI`) + compact contextual Inspector.
- **Tablet (`600dp – 959dp`)**: Wide side-docked Inspector & Pro Studio Drawer alongside live dashboard preview.
- **Laptop / Desktop (`>= 960dp`)**: Centered live preview frame (`320 / 360 / 390 / 768 / 1200dp`) framed cleanly inside full Pro Studio workspace chrome.
