# Studio Feature Roadmap — Figma / Framer / Adobe XD parity plan

Researched 2026-12-09 from figma.com/features and framer.com (Adobe XD is
discontinued by Adobe; its feature set — repeat grid, components/states,
auto-animate, design specs — is listed because the owner asked for it, but
no new work targets XD itself). Everything below is translated to native
Flutter: no React/Framer/GSAP runtime is ever imported into the app
(AGENTS.md rule). Status: **Done** = live in the studio today,
**b38** = shipped in this batch, **Phase 2/3/4** = planned in order.

## Selection & canvas (the editor core)

| Figma / Framer / XD feature | Ours | Status |
|---|---|---|
| Click selects top-level frame/component; click again drills in | Barrier tap: 1st tap = whole component, repeats drill `card → label → value`, repeat at innermost cycles back out | Done (b31–b33), cycle-back **b38** |
| Front-most object wins (no selecting what's behind) | Measured-rect hit test sorted by paint order + zLayer band; Bring Front/Send Back chips in Move/Size + Img/Anim | Done (b31/b38), buttons everywhere **b40**. Note: dashboard paint order is widget-tree fixed, so zLayer there drives tap priority; shapes/bg reorder visually |
| Drag to move, corner drag to resize, pinch to scale | Unified barrier recognizer (1 finger move, corners resize, 2 fingers pinch-scale), target locked per gesture | Done (b31), unified **b38** |
| Smart guides / snapping to centre | Snap-to-canvas-centre while dragging (±6dp stick) over the grid cross lines | **b38** |
| Infinite canvas, pan & zoom | Zoom pill → InteractiveViewer pan/pinch (barrier yields while Zoom is on) | Done, barrier conflict fixed **b38** |
| Multi-select, align & distribute panels | Multi pill mode: tap toggles membership (ring on each), Centre H/V align to selection bbox, Distribute H/V (ends fixed), bulk Delete | Done (b45); freehand lasso drag-select (cyan trace, outermost centres inside polygon) **b57** |
| Layers panel, rename, hide/lock | Layers drawer, hide/lock per element | Done |
| Arrow-key nudge, keyboard shortcuts | On-screen nudge arrows with 1/5/10dp step chips scaling each tap (Move tab) | Done (b57) |
| Frames/artboards & pages | Named Pages (branches) saved/loaded/deleted from the Pages drawer, persisted in the spec JSON | Done (b46) |
| Branching & merging | Branch = named studio spec (folder package, see Phase 2) | **Phase 2** |

## Building blocks

| Feature | Ours | Status |
|---|---|---|
| Shapes: rectangle, line | Shapes drawer + fill/stroke/text editing | Done (b34) |
| Triangle, ellipse | Painted primitives, same select/drag/resize | Done (b34) / ellipse **b38** |
| Star, polygon, arrow, pen/vector edit | Star + Arrow + Polygon (sides 3-12 slider) painters with fill/stroke/text, duplicate, square, z-order | Done (b43/b45); pen/vector anchors **b57**: Pen shape kind with normalised points, P1..Pn chips + Pt X/Y sliders, Add/Remove point, Closed/Open path, persisted in spec JSON |
| Text tool, font, size, weight, colour | Text tab edits the visible text layer; font family chips (Default/Jakarta/Roboto/Serif/Mono) wired into KPI/Info/Progress/shape styles | Done (b47) |
| Duplicate (Cmd+D) | Shape duplicate (+16,+16) & select | **b38** |
| Repeat grid (XD) | Repeat 3×2 chip tiles copies (rows/cols clamp 1–6) | Done (b39) |
| Components & variants (same part, many states) | Per-element overrides act as variants today | Variant sets **Phase 3** |
| Auto layout / constraints (Figma) | dx/dy + width/height scale per element | Constraints-lite **Phase 3** |
| Breakpoints (Framer responsive preview) | W pill cycles Auto/320/360/390 preview widths on the canvas | Done (b46) |

## Look & feel per element

| Feature | Ours | Status |
|---|---|---|
| Fill, stroke, border width/radius, opacity, clip | Box/BG tab swatches + sliders | Done |
| Drop shadow (Figma effects) | Shadow blur + colour, rendered in the transform pipeline (also in clean app) | **b38** |
| Blur / glass / gradient fills | Layer-blur slider per element; shape gradient fills (Grad swatch, fill->second colour) | Blur b39, gradients b45; frosted glass **b57** (rect/ellipse: BackdropFilter blur + translucent gradient + light border) |
| Rotation | Rotate slider −180°…180°, hit rect follows true rotated bounds | **b38** |
| Z-order arrange (forward/back) | Layer Back/Normal/Front for every element; shape Forward/Backward stack moves | **b38** |
| Icon swap | Icon tab, curated catalog | Done |
| Image / background swap, upload PNG/ZIP | Assets tray, drag-drop onto elements | Done |
| Background remove (Canva) | Flood-fill Remove BG -> `edited` folder, from Img/Anim or asset long-press | Done (b40) |
| Crop / resize / ratio / transparency | Crop zoom+pan sliders (clipped), Width×/Height×, Square 1:1 (shapes), Opacity | Done (b40) |
| Delete component + add your own | Header Delete/Restore for every element; preset Button/Badge/Card/Image in Shapes drawer | Done (b40) |

## Motion & interaction (Framer/Figma prototyping)

| Feature | Ours | Status |
|---|---|---|
| Animation presets (pulse, float, slide, pop, fade) + speed | Img/Anim tab presets | Done |
| Hover state | Mobile equivalent = press feedback: element shrinks to Press % while finger is down (works in the clean app too) | **b38** |
| Tap transitions between screens/states (prototype links) | Per-element Link (tapModule) chips; Tap mode navigates on tap-down via host callback | Done (b46) |
| Scroll/appear animations, timeline motion (Figma Motion) | Presets only | **Phase 3** |
| Smart-animate / shared-element transitions | Hero exists in dashboard | Phase 3 |

## Projects, assets & handoff

| Feature | Ours | Status |
|---|---|---|
| Asset panel / library | Bundled PulseVault art + uploaded images + search | Done |
| Project folders & branches for assets | Real folders under `uploaded_assets/<folder>/`: recursive listing, folder chips with counts, New folder dialog, upload/ZIP lands in selected folder, long-press move with override rewiring | Done (b39) |
| Design tokens / variables (colour, spacing, type) | Named token sets drive every picker palette: 4 built-ins (Emerald Pearl, Neon Iron, Purple Neon, Gold Luxe) + custom sets (Save set snapshot, tap-slot colour cycling, Delete set), persisted in spec JSON; Copy/Paste Style retained | Done (b57) |
| Templates / variants gallery (Framer marketplace) | Preset components: Button/Badge/Card/Image/Banner/PriceTag/Avatar | Done (b40/b47) |
| Comments, multiplayer cursors, FigJam/Sites/Slides | Out of scope for an on-device standalone editor | — |
| Dev Mode / design specs / code export | Full JSON spec export + save to Downloads (`BADGYM_STUDIO_SPEC.json`) | Done |
| Version history | Undo/redo stacks (60 snapshots) | Named versions **Phase 4** |
| AI image generation / background removal in-canvas | Remove BG + Enhance (contrast/saturation) run in-app into the edited folder; generation itself stays external | Done (b40/b47); AI-gen hook future |
| Plugins | Out of scope | — |
| Publish/hosting (Framer) | Export spec + APK build is the publish path | — |

## Portable module (use in any project)

`lib/studio_editor/` is the whole editor (barrel: `studio_editor.dart`).
It imports only Flutter + its own files. To lift it into another Flutter
project: copy the folder, add the overlay + `DebugBoundsTag` wrappers —
full steps in `lib/studio_editor/README.md`. The optional Android
`bad_gym/asset_picker` channel only adds file picking/persistence; without
it the editor still runs (overrides just don't survive an app restart).
Rename the channel + spec filename per project if desired.
