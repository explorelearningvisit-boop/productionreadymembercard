# Pixel-Perfect Dashboard Plan — deep analysis of owner references (2026-12-09)

Owner supplied three reference images and asked for a pixel-perfect
dashboard: no horizontal/vertical clipping, no scroll at reference size,
readable phone text, bodybuilder photo and all graphics clearly visible.

## Which reference wins

- **Images 1 & 3 (dark Neon Iron, annotated)** — same screen, image 3 adds
  exact dimensions. This matches the AGENTS.md owner override of
  2026-12-07 (Neon Iron: charcoal-glass canvas, lime accent, cut-outs in
  their own art zones), which supersedes the older Emerald + Pearl light
  direction. **This is the target.**
- **Image 2 (light, gold MEMBER PASS frame, bottom nav)** — contradicts
  the Neon Iron override and the locked widget-test contracts
  (`navigation-rail`, rail sponsor slots, top-summary geometry). Its
  MEMBER PASS pill / Updates pill / blinkit strip / bottom-bar elements
  are therefore **not** adopted unless the owner explicitly reverses the
  override. Flagged here so the decision is visible, not silent.

## Extracted reference specs (image 3: 691 × 1536 px screen)

Convert to a 360dp canvas by ratio (content width ≈ 346dp after margins).
Ratios are portable; px are not.

| # | Component | Ref px (W×H) | Ratio | ≈ dp @360 (W×H) |
|---|---|---|---|---|
| 2 | Check-in Card | 336×103 | 3.26:1 | 168×52 |
| 3 | Freeze Card | 320×103 | 3.11:1 | 160×52 |
| 4 | Member Portrait | 133×129 | 1.03:1 | 66×64 |
| 5 | Member Info | 364×75 | 4.85:1 | 182×38 |
| 6 | Notification Bell | 65×61 | 1.07:1 | 33×30 (+badge) |
| 7 | Spark Pass Badge | 101×135 | 0.75:1 | 50×67 |
| 8 | Plan + Active buttons | 408×58 | 7.03:1 | 204×29 |
| 9 | Payment + Promo (split) | 660×111 | 5.95:1 | 346×58 |
| 10 | Membership Progress | 675×93 | 7.26:1 | 346×48 |
| 11–14 | KPI cards ×4 | 166×244 ea | 0.68:1 | 83×122 ea |
| 15 | Carousel Dots | 66×21 | 3.14:1 | 33×11 |
| 16 | Performance Banner | 676×119 | 5.68:1 | 346×61 |
| 17 | Vertical Rail | 109×527 | 0.21:1 | 54×264 |
| 18 | Nutrition & Wellness | 558×527 | 1.06:1 | 279×264 |

Spacing/radius (image 3): outer margin 12–16px, card vertical gap 8–14px,
horizontal gap 8–10px, card radius 16–24px, border 1–2px soft, inner
padding 12–20px, shadow blur 0 4–12px (soft ≈ 2–5dp).

Colours: Primary Green #0A8F4A–#18C964, Accent Blue #0EA5E9–#38BDF8,
Alert Red #EF4444–#DC2626, Gold #FACC15–#EAB308, Soft White
#FFFFFF–#F3F8F4, Text Dark #0F172A–#1E293B (on dark refs the text flips
to pearl white; dark text in the table is for light cards).

## Asset pack audit (assets/material_pack/inbox/PulseVault/, 109 files)

Verified present with usable masters for every reference component:

- Portrait/backplate: `10_member_bodybuilder_cutout.png` (1312×1199),
  `10_gold_photo_backplate.webp`, `ashwani_hero_cutout.png` (470×566),
  `01_member_bodybuilder.webp`.
- Check-in/Freeze shells: `checkin_emerald_biometric_shell.jpg`,
  `checkin_emerald_biometric_clean.png` (1936×534 ≈ 3.6:1),
  `checkin_3d_popout_hero.png` (1774×887),
  `freeze_ice_mountain_clean.png` (1938×575 ≈ 3.4:1),
  `23_freeze_snowflake_graphic.webp`.
- Payment/promo: `11_sbi_payment_card_cutout.png` (1536×1024),
  `01_whey_protein_tub_cutout.png` (1774×887, 2:1),
  `02_whey_protein_bundle_cutout.png`, `05_blinkit_grocery_bag.webp`.
- KPI cutouts: `04_fat_loss_support_tub_cutout.png`,
  `07_creatine_monohydrate_tub_cutout.png`, `06_whey_recovery_tub_cutout.png`,
  `03_purple_protein_product_bundle_cutout.png` — all 1536×1024.
- Performance banner: `bad_gym_intelligence_banner_bg.png` (1098×362,
  3.03:1 vs needed 5.68:1 → cover-crop risk on the man/tubs; see gaps),
  `27_dumbbell_promo_graphic.webp`.
- Badges/pills: `08_gold_profile_badge_panel.webp`,
  `21_gold_plan_badge_background.webp`, `22_green_active_badge_background.webp`,
  `green_active_pill_shell.png`, `gold_laurel_badge_shell.png`,
  `15_purple_progress_bar.webp`.
- Rail/graphic accents: `25_calendar_graphic.webp`, `dumbbell_3d_cutout.png`.

Ratio rule going forward: **transparent cutouts use `BoxFit.contain`**
(never crop a tub/bodybuilder), **shells/backgrounds use `cover` only
with safe-zone alignment** (banner bg 3.03:1 into a 5.68:1 slot must be
checked so the man at left and tubs at right are not clipped).

## Gaps: current build vs reference (from emulator captures)

1. **Theme (largest gap).** Current canvas is light mint/pearl with white
   cards; both dark references are charcoal-green glass with vivid green
   cards and pearl text. This contradicts the Neon Iron override still in
   force. Fix in b41 (stage 1 below) without touching texts/keys/geometry
   contracts.
2. **Check-in/Freeze strip height.** Reference ≈52dp at 360dp. Settled
   shell height measured in tests was ~41dp in one mid-animation capture
   and 65dp in another — allocation between identity row and strip is
   unstable-looking on device (owner reports shrink). Settled-geometry
   test added in b40; strip gets an explicit ≥50dp floor at reference
   height in b41.
3. **KPI art too small.** Reference cutouts occupy ~45% of tile height;
   current jars sit small at the tile bottom on light tiles. Dark tinted
   glass tiles (green/purple/blue/green) + contain-fit cutouts in b41/b42.
4. **Performance banner ratio.** Current promoBannerH 68–78dp vs
   reference ≈61dp at 360dp; banner art 3.03:1 cover-cropped into the
   slot can clip the man/tubs depending on alignment. Fix alignment +
   height in b42.
5. **Payment split height.** Reference ≈58dp; current paymentH clamps
   42–54dp (+delta). Align to ~58dp at reference height in b41.
6. **Portrait size.** Reference 66×64dp; current portrait is
   identityHeight-derived (44–72 clamp) — pin to ~64dp at reference.
7. **Text floors.** No key text below ~10dp at 360dp; values (81%,
   ₹500 Due, 69.5 kg) must stay ≥18dp. Current global fontScale can
   shrink everything — studio-side only, persisted design choice.
8. **No-scroll budget at 360×780.** Heights of stack: top card
   (strip+identity+payment+progress) + KPI (122 target) + banner (61) +
   rail/nutrition workspace must fit availH computed in
   `_buildDashboardHome`. At 320dp width and 560–650dp heights the
   compact path already shrinks; art minimums win over panel padding.

## Staged implementation (keep test contracts green at every stage)

- **Stage 1 (b41) — Neon Iron theme + dimension alignment.** Dark canvas
  gradient, glass card fills/borders, pearl text; paymentH ≈58dp,
  promoBannerH ≈61dp, KPI height from width ratio 0.68 (≈122dp at 360),
  portrait ≈64dp, strip floor ≈50dp. Contracts preserved: same texts,
  keys, top-summary collapsed==expanded geometry, KPI aspect ≤2.2.
- **Stage 2 (b42) — asset fit audit.** Per-widget contain/cover +
  alignment pass (banner bg safe zones, KPI cutouts contain, shells
  cover); crop derivatives only from existing masters with parent SHA
  recorded (asset policy); generate nothing new unless a real gap is
  documented.
- **Stage 3 (b43) — screenshot iteration.** Emulator captures at
  360×780 (and 320×640 / 390×844 spot checks) compared component-by-
  component against references 1/3; spacing/radius/shadow tuning.
- **Stage 4 (b44+) — studio fine-tune.** Owner adjusts live in the
  editor (delete/front-back/crop/remove-BG now built in), exports spec
  (Copy/Save), spec is committed and the next APK is built by CI.

Validation per stage: format, analyze, full widget tests (incl. new
DBG geometry test), ARM64 release build via CI, emulator install +
capture. No claim of visual proof without a capture.
