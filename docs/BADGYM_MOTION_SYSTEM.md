# BAD GYM — Native Motion and 3D Interaction System

Platform: Flutter / Dart  
Visual system: Emerald + Pearl  
Primary target: 360dp phone; responsive checks at 320dp and 390dp  
Status: Implementation committed; CI and real-device performance validation are required.

## 3D treatment

This dashboard uses Flutter-native perspective transforms with bounded rotation, Z-depth and press feedback. It is a 3D-styled interface, not a WebGL or game-engine scene, and it does not replace the existing app with a Three.js runtime.

Interactive depth targets:
- four KPI cards;
- member identity, payment and whey offer surfaces;
- ad footer and sponsor banner surfaces;
- contextual navigation rail items;
- product cut-outs through the existing finite artwork entrance.

Desktop mouse movement provides hover tilt. Android touch drag provides direct, bounded tilt while pressed. Taps remain owned by the existing InkWell actions.

## Motion map

| Interaction | Presentation | Reduced-motion behavior |
|---|---|---|
| KPI hover/touch | shallow X/Y perspective, small Z lift, press compression | flat card; no spatial movement |
| Member/payment/offer cards | bounded perspective depth | flat card |
| Sponsor/ad surfaces | smaller perspective range than main cards | flat placement |
| Context rail | shallow perspective on each item; selected mint state retained | flat selected state |
| Context panel switch | fade, slight vertical translation, scale and shallow Y rotation | immediate transition |
| Product art | finite entrance and existing pointer feedback | static artwork |
| KPI auto cycle | existing 3-second progress/selection sequence | paused by existing reduced-motion and lifecycle logic |

No continuous spinning, perpetual shimmer, particle field, animated blur or full-screen shader is added. Motion explains interaction rather than competing with labels and member data.

## Motion tokens

- KPI tilt maximum: 0.055 rad (about 3.2 degrees).
- Panel tilt maximum: 0.042 rad (about 2.4 degrees).
- Sponsor tilt maximum: 0.026 rad (about 1.5 degrees).
- Navigation item tilt maximum: 0.035 rad (about 2 degrees).
- Perspective coefficient: 0.0014 for local card interactions; 0.0012 for contextual-page transition.
- Hover depth: 2–3 logical pixels.
- Press depth: 4–7 logical pixels.
- Press scale: 0.988.
- Press response: 120ms ease-out.
- Context switch keeps its 240ms host duration and ease-out/ease-in direction.

## Performance and accessibility gates

- Pointer calculations and rebuilds are local to the affected surface.
- Transform effects must remain bounded to the card's own hit target.
- No BackdropFilter or full-screen compositing added for decorative richness.
- 320/360/390dp layout and 560–800dp height cases must remain overflow-free.
- Reduced-motion behavior must retain selection, navigation and actions without relying on animation.
- Profile the release/profile build on representative physical devices before claiming frame-pacing or high-refresh readiness. Widget tests and GitHub CI do not establish physical-device raster performance.
- Preserve the original PulseVault art. No duplicated, recolored or fake-8K raster art was created for this pass.

## Skill references

The repository already contains Unslop, Animmaster Lib, Skiper UI and Vengeance UI guidance. This pass adds two targeted MIT skill sets from https://github.com/ariaramin/flutter-skills:
- Flutter Motion Engineering
- Flutter UI Performance Engineering

They are documentation only. No package or web runtime was added to pubspec.
