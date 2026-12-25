# BAD GYM — Design Authority

## OWNER OVERRIDE — 2026-12-25: Neon Leather Cyber Default Dashboard

On 2026-12-25, the owner supplied the new `1:05` reference screenshot (`reference_2026-12-25_neon_leather_dashboard.jpg`) and explicitly chose to make it the **default member dashboard design** (`Neon Leather Cyber`, `PosterStyleKind.neonLeatherRibbon`), superseding `Training Floor Graphite` as the default appearance while preserving `Training Floor Graphite`, all 55+ selectable theme presets, custom saved designs, uploaded assets, feature order, and data contracts.

- Backdrop: matte dark charcoal-obsidian leather-weave base (`#0B0E14` → `#141A23`) with top-left cyan-blue diagonal neon ribbon, top-right emerald-lime neon curve, and bottom multi-hue neon sweep (`#00D4FF` → `#39E75F` → `#FF1E8E` → `#FF8C1A`).
- Top unified `PassFrame`: single dark frosted glass board (`#0D1420`) with crisp translucent silver-white rim and right-side emerald-lime internal wave glow; `CHECK-IN` (purple circular fingerprint) & `FREEZE` (icy-blue circular snowflake + yellow `UP TO 20% OFF` pill) share the upper tier seamlessly with a hairline divider above the circular lime-halo portrait, `Ashwani Kumar Singh`, `✓ Active`, bell `3`, and `Gold Plan >`.
- Middle tier: electric royal-blue split `Payment Due` + `amazon BIG BILLION DAYS` banner with 3D shopping cart, followed by dark-glass `Membership 22 / 30 Days` card with glowing neon-green progress bar and blue lightning orb.
- KPI tier: 4 glossy dark-glass cards with colored neon rims (`Attendance` rose/magenta silk wave, `Workout` neon-green + dumbbell, `Payment` royal-blue + glowing SBI card, `Body` emerald-green + torso cutout), crisp emerald/blue trend pills, and bright yellow `↗` footer CTA pills.
- Footer dock: dark slate frosted bar (`Theme` purple pill, green live dot, `AI` blue pill, green Mic circle, dark chevron) above the floating green `(v)` collapse toggle.

## OWNER OVERRIDE — 2026-12-24: Full product redesign delegation

The owner delegated the entire BAD GYM software and Studio ecosystem redesign
to engineering judgment. This dated direction supersedes the earlier default
dashboard color direction below, while preserving selectable theme presets,
custom saved designs, uploaded assets, feature order and data contracts.

- Product: gym member intelligence for membership, attendance, training,
  payment and body progress.
- Character: athletic, composed, precise.
- World: graphite equipment, chalk marks and one electric-lime training signal.
- Rich moments: the member pass and one contextual training/progress visual;
  sponsor art stays within its offer surface.
- Signature: a restrained lime activity trace connecting training and recovery.
- Shared rules: neutral graphite surfaces, readable chalk type, lime only for
  active/primary state, semantic colors, quiet borders, consistent geometry,
  scoped interruptible motion and reduced-motion support.

Detailed staged acceptance criteria live in
`docs/ECOSYSTEM_REDESIGN_PLAN.md`.

## OWNER OVERRIDE — 2026-12-14 b101: Studio integration + contrast pass

Owner bugs fixed (structure/data/geometry untouched):
- Asset tap kisi bhi component par ab visible hai: front-slot image
  generic layer se component ke andar (content ke peeche) paint hota
  hai; CheckIn/Freeze pill aur Pay+Promo banner studio image consume
  karte hain.
- Crop X/Y/× **ab asli image** ko move/zoom karta hai (`:Art` slots),
  poore component ko nahi — "graphics andar adjust nahi ho raha" fix.
- Payment banner: `BoxFit.fill` (stretch) hata kar `cover`, aur 4.8:1
  `red_gloss_tub_banner.png` default — ratio kabhi distort nahi hota.
- On-screen LOCK/UNLOCK chip har selected component par (Layers drawer
  ki zaroorat nahi).
- Colours: cream canvas band → deep navy; KPI tiles dark-glass with
  neon accents (amber/violet/blue/green) + white values; neumorphism
  dark shadows; store/activity surfaces dark; status-bar icons light.
- Asset database: `ownerpack/manifest.json` + `owner_asset_library.dart`
  (18 assets, purpose/category/bestFor/aspect). Tray suggested assets
  ko gold border + category caption deta hai; search purpose/tags par
  bhi match karta hai. Device pack:
  `/sdcard/Download/BADGYM_ASSET_PACK_B101/` (18 files + manifest).
- Motion kit: `AuroraBackdrop` canvas aurora, `SheenSweep`,
  `BreathingGlow`, plus Studio presets `swing`, `breathe`, `shimmer`.

---

## OWNER OVERRIDE — 2026-12-13 b100: Neon Intelligence (old concept) + Ownerpack assets

Owner asked to integrate ALL uploaded assets into an asset pack on
local mobile storage AND on GitHub, and implement the old neon
design/graphics/theme/concept in the dashboard. Done:
- Local pack: `/sdcard/Download/BADGYM_ASSET_PACK_B100/` (banners,
  products, characters, frames — 19 files: ownerpack banners pushed,
  from_chat character pack + Download BAD_GYM files copied on-device).
- GitHub/repo pack: `assets/material_pack/inbox/PulseVault/ownerpack/`
  (red-green payment banner, purple pill dumbbell, glass banner,
  red gloss banner, checkin pill popout, fitness athlete female,
  blueberry hydration glass) registered in pubspec + Studio tray
  database. (Latest-message product photos did not persist as files;
  equivalents already in PulseVault from earlier packs.)
- Theme: deep-space canvas, neon-green glass PassFrame with green
  rim, saturated per-metric gradient KPI tiles (amber/purple/blue/
  green) with dark text on pale tops, neon rail selected + toggle,
  purple-pill top strip (ownerpack image, live fronts), red-green
  ownerpack payment banner, green glowing progress. Graphics,
  geometry, texts and keys untouched.

---

# BAD GYM — Design Authority

## OWNER OVERRIDE — 2026-12-13 b91: Organic × ZERO visual language

Owner supplied two product-poster references and asked for their visible
language everywhere on the dashboard, smartly applied:

- **Cabbage (organic hero):** near-black green card on a lime field,
  oversized product breaking the frame, huge white serif display,
  outlined pill CTA, lime price block, glossy diagonal overlay.
- **ZERO WAVE (sage product page):** lime/sage outer field, big soft
  shadow under a white card, huge tight black geometric type, layered
  sage tonal circles behind an oversized deep-green product, sage
  gradient pill nav + CTA, letterspaced microcopy.

**Dashboard translation (b91, structure/data/geometry/copy unchanged):**

- Canvas: sage `#E4EBDD`; surfaces white; hairline `#C9D8BE`; type
  forest-ink `#0E1510`, muted sage-grey `#5F7163`.
- Action: deep lime-green `#3F6D12`; bright lime `#BFE33A`/`#8FD400`
  only as fills (price/offer chips, active rail tile, toggle circle,
  progress fill) with forest ink on top.
- KPI art wells: layered sage circles (ZERO arcs) behind the untouched
  product photography; values w900 tight-tracked; trend chips in sage
  tints; offer pills forest with lime text + lime rim.
- Payment-due surface: sage neumorphic gradient (not pink); promo CTA
  sage-gradient pill with ink text (ZERO ADD TO CART); store ADD same.
- Shadows: one large soft forest-tinted ZERO-card shadow.
- Member "Gold Plan" badge keeps its semantic gold gradient.

Supersedes the b88 quick-commerce (ivory/yellow) override below, which
is kept for history. Locked widget-test contracts (texts, keys,
geometry) unchanged; token contract migrated at same exactness.

---

# OWNER OVERRIDE — QUICK-COMMERCE VISUAL LANGUAGE (2026-12-13) — CURRENT CANVAS AUTHORITY

Owner supplied ten reference screenshots and asked for their visual language
to be applied strictly to the existing dashboard. Structure, data, copy,
component order and geometry stay locked; only the visual system changes.
This supersedes the 2026-12-12 light-neumorphism pass.

- Canvas: warm ivory `#FBF6EC` with a `#FFF9EF` / `#F7F1E5` wash; never a dark
  or cool-grey canvas.
- Cards: pure white `#FFFFFF` with a warm hairline `#EAE3D6`, 12–18dp radius,
  one soft ambient shadow (`0x14` black, 10dp). No bevel pairs, no neon glow.
- Type: near-black `#1C1C1C` display headings (w800/w900, tight tracking),
  `#6E6E6E` muted meta, `#9A9A9A` muted-soft.
- Accents: action green `#0C831F` (buttons, progress, selected states),
  offer yellow `#FFC93C` (price/offer chips, selected rail tint `#FFF3CF`),
  link blue `#0A6BD6`, price-drop red `#D9342B`, district purple `#7A3FF2`.
- Surfaces/tints: mint `#E8F6EA`, pastel lavender `#EFEAFB`, ice `#EAF2FF`,
  rose tint `#FDECEA` for tag and KPI tiles.
- Shape language: white pill search (radius 999), rounded product/art zones,
  outlined green "ADD"-style actions, floating white pill toggles.
- Dark surfaces are forbidden outside artwork: every chrome, panel, chart and
  calendar surface must read as ivory/white with hairline borders.
- Tokens live in `lib/theme/member_theme.dart`; the token contract in
  `test/neon_iron_store_test.dart` migrated to these exact values. Geometry,
  copy and key contracts are unchanged.

# OWNER OVERRIDE — PREMIUM LIGHT NEUMORPHISM (2026-12-12) — CURRENT CANVAS AUTHORITY

Owner supplied a master prompt + light lavender/white reference: keep the
existing structure, data and geometry; replace the dark Neon Iron treatment
with soft light neumorphism (pearl surfaces, dual-direction soft shadows),
restrained glass layering and the controlled accent hierarchy (lavender
primary, blue analytics, rose critical, green success, gold identity).
Tokens live in `lib/theme/member_theme.dart` (`neu*`, flipped core tokens);
`test/neon_iron_store_test.dart` token contract migrated to the new values.
Geometry/text/key contracts unchanged.

# OWNER OVERRIDE — NEON IRON (2026-12-07) — CURRENT CANVAS AUTHORITY

The owner reviewed the b16 Emerald + Pearl build on device and rejected the
pastel canvas and the artwork collisions (product cut-outs printed over
values, tiny white logo squares in perk rows, clipped Check-in art). The
member dashboard now runs the dark **Neon Iron** direction. This supersedes
the "never a black or dark app canvas" lines in the Emerald + Pearl spec
below from 2026-12-07 onward. The Emerald + Pearl spec remains the authority
for composition, order, hierarchy and geometry.

- World: charcoal glass canvas `#02120B` → `#06231A` → `#0A3524`, cards in
  `#101811` / `#121B14` / `#1A241C` with `#2A3A2D` hairline edges.
- Accent: neon lime `#C6FF32` (dim `#6E9E14`) for selected states, offers and
  positive trends; champagne gold `#FFD84D` plates and semantic rose
  `#FF3B55` / sky `#7CC8FF` accents stay.
- Type: pearl `#F3FAF3` primary, `#A9BBAE` muted, `#7E9184` muted-soft.
- Art: 3D cut-outs stay confined to their own art zones; no printed-over
  values, no white logo squares in perk rows.
- Unchanged: member pass / payment / KPI / promo hierarchy, component
  geometry, feature order and every widget-test contract.
- Source of truth: tokens in `lib/theme/member_theme.dart` (restored from
  the b17/b41a/b42 implementation), regression-locked by
  `test/neon_iron_store_test.dart`.

# OWNER OVERRIDE — FINAL VISUAL AUTHORITY (2026-12-03)

This file is the active design authority. The former Pink + Pearl and Frosted Ice-Pearl directions are historical and superseded.

# BAD GYM — Emerald + Pearl Final Dashboard Visual Spec
Owner authority: latest owner-uploaded references in the 2026-12-03 conversation.
- Image 1, `1000324520.jpg`: installed-device screen to improve.
- Image 2, `1000324521.png`: collapsed summary-state reference.
- Image 7, `1000324473.png`: collapsed/showcase-state reference with two promotional banners.
- Image 8, `1000324472.png`: asset contact sheet only; never use as a runtime background or single UI asset.
Platform: native Flutter/Dart; logical width 360dp; validate 320/360/390dp and 560–800dp usable heights.

## Approved direction
Emerald + Pearl is the current owner-approved visual direction and supersedes the earlier Pink + Pearl / Frosted Ice-Pearl directions.
- Product: a phone-first Gym Intelligence dashboard for gym members.
- Character: athletic, vivid, direct and readable.
- World: bright pearl-white and pale mint glass under emerald daylight; never a black or dark app canvas.
- Moments: the emerald check-in strip, champagne Gold Plan badge, expressive KPI product art, and clearly paired partner banners.
- Signature: the ECG trace integrated into the emerald check-in shell.

## Composition and order
1. Integrated top shell: BAD GYM / Member Intelligence brand, notification badge/count, dynamic Check-in or Check-out event, Freeze Plan context. Render labels, icons, counters and hit areas as native Flutter; keep the visual shell as artwork only.
2. Member identity: athlete portrait, Ashwani Kumar Singh, member ID, age/gender, Gold Plan and Active state.
3. Side-by-side Payment Due and MuscleBlaze Creatine Pro promotional cards.
4. Membership progress: 22/30 days, 8 days left, 73%.
5. Four equal KPI cards: Attendance 81% (+6%), Workout 58 min (+12%), Payment ₹500 due, Body 69.5 kg (-0.8 kg). Use full labels; never abbreviate Attendance to “Attend.”.
6. Toggle/chevron between the stable summary stack and the detail workspace.
7. Expanded state: contextual vertical rail below the KPI row plus the selected module's detail panel (Attendance Analytics in the supplied example). The rail contents follow the selected horizontal KPI module.
8. Showcase state: BAD GYM Intelligence banner and exclusive offers banner, matching Image 7. All sponsor content remains clearly labelled Preview/Demo unless verified.
9. Attendance workspace: partner campaign placement, 81% ring, aligned Present/Absent/Holiday/Late rows, streak metrics and October attendance calendar.

## Critical collapse behavior
- Collapsing hides only the lower detail workspace; the top summary keeps exactly the same heights, font sizes, image sizes, padding and card proportions for the same viewport.
- Never feed the collapsed flag into the top summary's compact flag or height interpolation.
- Viewport-based responsive sizing is allowed, but toggling expanded/collapsed on the same device must not resize any top summary component.
- On short screens, preserve text and artwork proportions. Use layout budgeting or scrolling for the lower workspace; never squash the summary to make it fit.

## Palette and materials
- Canvas: pale mint/pearl family around `#E8FFF8`, `#F3FFFB`, `#DCF6EC`.
- Outer rim: white; emerald-mint border accents; fine ice/mint edges.
- Main card: pearl white / very light mint with subtle depth and readable dark ink.
- Primary emerald: `#0A6632` / `#0FA958`; success/progress/check-in.
- Gold Plan: champagne-gold gradient only.
- Payment due: rose/red; Workout: lavender/purple; SBI/payment: ice blue; Body/Attendance: mint/emerald.
- Purple may appear inside the approved exclusive-offer artwork; it must not become a dark/purple dashboard canvas.
- No black/dark full-screen background, dark card chrome, blanket neon glow, rainbow chrome or gradient text. Rich light-catching edges are restricted to the selected top shell, Gold Plan plate and sponsored artwork.
- Status bar: emerald/forest green with light icons. System navigation area: pale pearl/mint.

## Typography and geometry
- Use the bundled PlusJakartaSans/Roboto family already present in the project with genuine available weights. Keep the member name and key values strong; use 700–800 selectively rather than w900 everywhere.
- Full labels must fit on one line. Use scale-down only for small labels where necessary; do not ellipsize “Attendance”.
- 4dp spacing rhythm; consistent corner radii, inner padding and sibling heights.
- Keep the dashboard capped at 420dp on wide viewports; primary target 360dp.
- Uploaded references are 691×1536px portrait screenshots (approximately 0.45 aspect ratio). Keep the device composition portrait and use `BoxFit.contain` for isolated foreground art; never stretch artwork to fit.
- Test text scaling, contrast, semantics, 44dp-class touch targets where practical, reduced motion and no overflow at 320/360/390dp.

## Assets and implementation boundary
- Reuse semantically named, quality-checked originals under `assets/material_pack/inbox/PulseVault/`.
- Use separate individual assets from the repository. Do not ship Image 8's contact sheet, a full screenshot, or a flattened UI as runtime artwork.
- Brand labels, live data, buttons, badges, icons, chart labels and interaction states are native Flutter widgets. Use transparent cut-outs for product/athlete visuals.
- Keep original aspect ratios; no `BoxFit.fill` for isolated cut-outs, no non-uniform scale and no metadata-only fake upscaling.
- Keep each sponsor's artwork, advertiser, message and offer paired. Unverified campaigns remain Demo/Preview and must not imply live partner inventory, price or checkout.

## Data invariants
Preserve the values shown in the latest owner reference: Ashwani Kumar Singh; member ID `IN-UP-VNS-22110-BG-000348`; 28 yrs; Male; Gold Plan; Active; membership 22/30 days; 8 days left; 73%; ₹500 due; attendance 81%; workout 58 min; body 69.5 kg; attendance breakdown 23 present, 2 absent, 4 holiday, 2 late; 5-day current streak, 14-day best streak, +6% versus last month. Keep sample/source labels until backed by live services.
