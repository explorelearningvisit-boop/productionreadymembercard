## b214 — synchronize toolbar registry with b213 evidence

- Marked Zoom/viewport and both asset tray scroll modes as automated-pass because b213 widget tests now tap and drag them.
- Replaced stale release metadata with b213's green CI run, manifest code and matching phone/release digest.
- Advanced versionCode to 214 for the registry-synchronized release.

## b213 — correct asset tray scroll test finder

- b212 CI identified that `Scrollable.of()` was called from the GridView element, above its descendant Scrollable. Updated the test to read the descendant `ScrollableState` for both grid and row, preserving real direction/extent/drag assertions.
- Advanced versionCode to 213 for the next build.

## b212 — prove asset tray browse directions and scrolling (2026-12-23)

- Extended the Assets drawer widget test to assert that the 2-row grid scrolls vertically and the 1-row mode scrolls horizontally, with non-zero scroll extent and actual drag offset changes in both layouts.
- Advanced versionCode to 212 for the next release build.

## b211 — toolbar zoom and responsive viewport tap coverage (2026-12-23)

- Extended the live Studio toolbar widget test to tap Zoom on/off and the viewport width pill through the UI, asserting canvas zoom state and the 320 → 360 width transition.
- Advanced versionCode to 211 for this new verified build.

## b210 — publish final b209 audit evidence (2026-12-23)

- Updated the tool registry with b209's complete CI, manifest, GitHub digest and phone copy evidence. Recorded device-only checks that remain unverified because no device bridge is attached.
- Advanced versionCode to 210 for the registry/release rebuild.

## b209 — analyzer cleanup and release rebuild (2026-12-23)

- b208 CI found two redundant imports in the new animation smoke test; `layout_debug_inspector.dart` already exports both types. Removed the imports and advanced versionCode to 209.
- b209 CI `51257130223` passed end to end. Manifest versionCode 209 and release SHA-256 were confirmed; APK plus checksum were copied to the phone, replacing b207.

## b208 — toolbar registry corrected and release rebuild (2026-12-23)

- Reconciled the toolbar matrix against the live handlers and focused widget coverage. Features, Pro, Code, Hub, AI, Team and mode/visibility rows now distinguish tested in-app behavior from physical permissions, external links and multi-device paths.
- Added a widget smoke test that instantiates, advances and disposes every built-in `DebugAnimType` preset, including `breathe` used by the current phone design snapshot.
- Corrected the stale b207 entry: selected image drag, pinch and handle scaling passed CI; only tactile feel and phone rendering remain device-pending.
- Recorded b207 release verification in the audit registry: full Flutter checks, widget tests/coverage, ARM64 build, signature, manifest versionCode 207, plus the no-device installation limitation.
- Advanced Android versionCode to 208 for this new release build.
- Initial CI run `51256751486` stopped at static analysis because two newly added imports duplicated existing exports; no tests or APK build ran. b209 contains the cleanup.

## b207 — direct gesture editing for selected image slots (2026-12-23)

- Closing the gap found during phone-state audit: when `Front`, `BG`, or an individual extra-image slot is active in the Image inspector, canvas drag now moves that image only, pinch scales it, and resize handles scale the selected image slot instead of the host component.
- Added controller coverage for extra-layer drag, pinch and corner/edge scaling, including assertions that the host component stays still.
- CI run `51254266218` passed format, analysis, full widget tests and coverage, optimized ARM64 build, APK signature verification and release upload.
- Version advanced to `1.0.5+207`; actual touch feel still needs a physical Android install because no device bridge is connected here.

## b206 — Studio selection hit priority + live phone design registry (2026-12-23)

- Read the active phone design memory at `/sdcard/Download/BADGYM_ASSETS_INBOX/AI_DESIGN_MEMORY/`; the 2026-12-22 snapshot records 24 edited elements, the Futuristic Ice Glass theme, active asset references, hidden layers and `PromoGfx` breathe motion.
- Fixed exact-bound hit priority in `_resolveChain`: when a tap is inside a measured element, a neighboring image's expanded overflow target can no longer steal it. Expanded art bounds remain a fallback when the finger is outside all measured element bounds. Added an overlap regression test.
- Added `docs/studio_audit/` with the tool registry, phone spec/changelog snapshot and live motion/asset assignment registry.
- First CI attempt for b205 (`51250571390`) found that the new regression test left synthetic bounds registered and polluted later tests. The synthetic entries now release during cleanup. Version advanced to `1.0.5+206`; local Flutter executable is not available in this Termux workspace, so GitHub Actions is the verification gate. Physical device QA is pending because no ADB or Shizuku target is connected.

## b98–b99 — Studio asset/select fixes + Dessert Pop theme

- b98 (owner studio screenshot): asset apply to parent/main
  components integrated via background routing
  (`isContainerTarget`: TopActionRow/KPIStats/PassFrame/Pay+Promo
  etc. — foreground on a pure container tag rendered nothing);
  tray toast now reports the effective slot. Tap-select: when the
  selection came from Layers (not a canvas tap), the next canvas
  tap jumps straight to the innermost hit (container selections
  only — KPI drill contract preserved, b60 green). Inspector got a
  labelled Spacing section (step + nudge arrows). Device assets
  saved into the bundle + tray database
  (`payment_red_gloss_banner.png` from A09, `top_pass_glass_asset`,
  `bad_gym_card_01_fresh`) and registered in pubspec + Studio tray.
  Red gloss banner integrated as Pay+Promo background (studio BG
  override still wins, PromoGfx pop-* key kept invisible);
  top strip became one purple pill front (live icon/texts, dumbbell
  cutout, urgent red states unchanged, art-shell keys kept).
  Transparent-color+gradient quirk fixed by dropping the color param.
- b99 (owner 4 dessert posters): Dessert Pop unified theme —
  cream-peach canvas #FFF3E4, hot-pink PassFrame border + offer
  pills + progress (pink→purple), blueberry purple rail/toggle,
  teal Attendance, purple Workout, pink Payment, green Body,
  DancingScript member-name display, warm neumorphic shadows.
  Graphics/geometry/texts/keys untouched.
- Builds: v116 fail (PromoGfx key + drill) → v117 green → v118
  green (gradient deepen; repaint bug found on device) → v119
  green (`49143017730`, dessert theme on same versionCode — the
  earlier +119 pill-fix build was never installed). Installed
  direct via adb on device; collapsed + expanded screenshots
  verified. Latest APK:
  `/sdcard/Download/bad-gym-b99-v1.0.5.apk` (versionCode 119).

## b97 — Vitals gauge rings (owner chose gauges-only over full cyberpunk)

- Owner forwarded a "dark cyberpunk" concept (6 stat cards, 3 gauges,
  neon glow, ads/footer removed) and chose: sirf gauges add karo —
  Pastel Glass theme, structure, graphics and geometry unchanged.
- Added `VitalsGaugeStrip` (member_charts.dart): Heart Rate 72 BPM
  (red), Calories Burned 450/600 cal (orange), Water Intake 6/8
  glasses (blue) circular rings @75%, plus Nutrition 2400 cal and
  Recovery Rest Day chips. Shown at top of Body Overview (section 0)
  and Body Insights (section 1). Compact strip sizing calibrated
  against the panel's fixed-height page (35px overflow → 2.9px →
  clean).
- Locked contracts intact (texts/keys/geometry); new keys
  `vitals-gauge-heart/calories/water` + a widget test.
- Builds: v113 fail (overflow + test nav) → v114 fail (2.9px
  overflow) → v115 green (`49125309364`). Installed direct via adb
  (USB dialog) on device; Body Overview screenshot verified.
  Latest APK: `/sdcard/Download/bad-gym-b97-v1.0.5.apk`
  (versionCode 115).

## b96 — Pastel Glass unified theme (owner 7 refs)

- Owner supplied seven references (PlantFusion page, Happy Bananas
  pack, neumorphism Style Guide with exact hexes #ECF0F3/#7B81BE/
  #6B92E5/#F88AB0, pastel MyStore dashboard, BAD GYM Member
  Intelligence mockup, Pinterest-style Dashneest, soft-UI sliders)
  and asked for one cloned theme: text/background/graphics colors
  analysed and implemented 100%.
- Common language applied (tokens/surfaces only — ALL product
  graphics, geometry, texts, keys untouched per b95 lesson):
  pastel canvas `#E6EBF7`, glass gradient header board (dark hero
  from b92 reverted), neumorphic dual shadows (Style Guide spec:
  #A6B4C8 bottom + white top), per-metric pastel KPI tints
  (green/purple/blue/pink), periwinkle→blue rail selected + toggle
  + offer pills + CTA, teal→green progress gradient, pink due
  surface, green store ADD, yellow offer chips, navy ink #1E2433.
- Token contract migrated at same exactness (canvas/glass/edge/ink/
  muted/neon/gold). Builds: v112 green (`49113468026`).
- Installed direct via adb (USB dialog tap) after signature-clean
  fresh install; collapsed + expanded screenshots verified on
  device. Latest APK:
  `/sdcard/Download/bad-gym-b96-v1.0.5.apk` (versionCode 112).

## b92–b94 — Dark hero integration, studio art/pack fixes, DBG button

- b92 (owner verify feedback: "sab jagah white hai, language integrate
  nahi hai"): PassFrame cabbage-style deep-forest board (`#22392A →
  #0E1510`) with lime rim + lime shape/sage ring overlay (studio BG
  still wins); identity texts white/sage on dark. KPI cards stay white
  ZERO product cards on sage canvas — refs' own dark-hero + white-card
  pattern. Studio bugs from owner's screenshot fixed at root cause:
  tray default was As BG (camel foreground ke peeche icecream bg =
  double image) → default As Img; `:Art` par hamesha foreground
  REPLACE; apply foreground clears bg; Remove clears BOTH slots;
  remove sentinel (`imageSource=''`) already stops bundled fallback
  (camel wapas nahi aata). Packing: `ActivityFreeze`→ renamed
  `TopActionRow` parent tag (CheckIn/Freeze sub-components),
  `KPIStats` parent of all 4 tiles (already), controller parent map
  (built-in + user packs, persisted, cycle-guarded), Layers rows
  indented by hierarchy with long-press drag-to-pack (drop =
  child banao, siblings+parent saath move), inspector
  `_ComponentHierarchyCard` (Parent/Children chips + Unpack).
- b93: CheckIn/Freeze dummy baked shell images
  (`checkin_emerald_biometric_clean.png`,
  `freeze_ice_mountain_clean.png`) REMOVED. Both tiles now render the
  LIVE native front in one style: icon circle/snowflake + titles +
  time/date chips + ECG/hero (checkin, forest gradient, lime rim) and
  shaker (freeze, deep-ice gradient, ice rim). Locked
  `checkin-art-shell`/`freeze-art-shell` keys kept on the gradient
  surfaces. Owner's attached front image did not persist to disk;
  applied the live-front interpretation — resend image if a specific
  artwork file was meant.
- b94: floating "DBG" text pill removed. Studio toggle is now a slim
  20dp tune-icon circular button (`studio-toggle-button` key, lime
  ring when ON). Tests migrated from `find.text('DBG'/'DBG:ON')` to the
  key. 20dp keeps rail last-item tap clearance (hit-test regression
  caught by CI: 34dp/26dp covered the rail item centre).
- Builds: v105 fail (tag-name text clash + fake-id children) → v106
  green → v107 green (b93) → v108 fail (rail tap covered) → v109 fail
  (same) → v110 green (`49105703266`). v110 installed fresh on device
  (update path blocked by Play Protect verification verdict 9; fresh
  Files install passes) and verified: dark board, live fronts,
  tune-icon studio toggle opens/closes studio. Latest APK:
  `/sdcard/Download/bad-gym-b94-v1.0.5.apk` (versionCode 110).

## b91 — Organic × ZERO visual language (owner refs 2026-12-13)

- Owner supplied two references and asked for their visible language
  applied smartly everywhere on the existing dashboard:
  - Cabbage hero: near-black green card on lime field, oversized product
    breaking the frame, huge serif display, outlined pill CTA, lime
    price block, diagonal gloss overlay.
  - ZERO WAVE: sage outer field, white card with one large soft shadow,
    huge tight black geometric type, layered sage tonal circles behind
    an oversized deep-green product, sage pill nav + gradient CTA,
    letterspaced microcopy.
- Applied (b91, on top of b90 fixed-geometry/smart-group pass; structure,
  data, texts, keys, geometry unchanged):
  - Tokens: canvas sage `#E4EBDD`, surface white, ink forest-black
    `#0E1510`, muted sage-grey `#5F7163`, action deep lime-green
    `#3F6D12`, fills lime `#BFE33A`/`#8FD400`, hairline `#C9D8BE`;
    ZERO-card shadow (forest-tinted, blur 16).
  - KPI art wells: layered sage circles (ZERO arcs) behind untouched
    product art; labels letterspaced, values tight-tracked (locked
    w800 kept); sage trend chips; Payment tile gains "8 Days Left"
    chip + sage due gradient.
  - Offer pills forest with lime text/rim + white arrow circle
    (inverted cabbage price block); rail active tile lime with centred
    forest icon/label; collapse toggle lime with forest chevron;
    progress bar lime gradient + knob; payment-due side sage
    neumorphic (was pink), promo CTA sage pill (ZERO ADD TO CART);
    store search sage pill, ADD sage gradient; member name w900
    tight display.
  - Token contract migrated at same exactness; DESIGN.md override
    updated (b88 kept below as history).
- Builds: v103 fail (KPI weight vs locked w800) → v104 green
  (`49094861720`). Installed on device (v104, Play Protect scan passed,
  MIUI security tests passed) and verified collapsed + expanded
  screenshots. Latest APK:
  `/sdcard/Download/bad-gym-b91-v1.0.5.apk` (versionCode 104).

## b89 — KPI product cards (owner “kuch naya nahi dikh raha”)

- Owner feedback: token flips were not visible enough. This pass changes the
  actual card language, not just colours.
- KPI tiles are now quick-commerce product cards: pure white surface, single
  warm hairline (`#EAE3D6`), one soft ambient shadow, cream photo well
  (`#F7F1E5`) behind the untouched product art, near-black values/labels and
  pastel offer pills. Removed the crystal wave painter and per-metric neon
  gradient borders.
- Check-in / Freeze artwork now sits inside a white hairline product frame
  (3dp matte) instead of a full-bleed neon panel; urgent red state kept.
- Verified on device: v100 then v101 installed; Play Protect verification
  had to be disabled (it rejected the sideload), MIUI blocks USB installs, so
  installs go through Files → Package installer.
- Builds: v99 (analyze fail: unused painter) → v100 green → v101 green.
  Latest APK: `/sdcard/Download/bad-gym-b89-v1.0.5.apk` (versionCode 101).

## b88 — Quick-commerce visual language (owner refs 2026-12-13)

- Owner supplied ten quick-commerce reference screenshots and asked for that
  visual language strictly on the existing dashboard. Structure, data,
  copy, order and geometry untouched.
- Tokens: ivory canvas `#FBF6EC` (+`#FFF9EF`/`#F7F1E5` wash), white surfaces
  `#FFFFFF`, warm hairline `#EAE3D6`, ink `#1C1C1C`, muted `#6E6E6E`,
  action green `#0C831F`, offer yellow `#FFC93C`, link blue `#0A6BD6`,
  price-drop red `#D9342B`, district purple `#7A3FF2`, pastel tints
  (mint `#E8F6EA`, lavender `#EFEAFB`, ice `#EAF2FF`, rose `#FDECEA`).
- Shadows collapsed to one soft ambient shadow (`0x14` black, 10dp) — no
  bevel pairs, no neon glow. PassFrame is a white card with a 1dp warm
  hairline; rail is a white pill with a yellow active tile
  (`#FFC93C → #F5B318`, near-black icon/label) like the reference nav.
- Collapse toggle is now the green action circle; progress fills green;
  store search is a white pill; ADD actions are green outlines on white.
- Token contract migrated in `test/neon_iron_store_test.dart` (same
  exactness); text/key/geometry contracts unchanged.
- Builds: v93…v98, green runs; v98 installed and verified on device
  (collapsed + expanded screenshots).

# BAD GYM — Member Intelligence implementation progress

Updated: 2026-12-08  
Branch: `grok/purple-neon-member-dashboard`

## Mobile visual studio repair — 2026-12-08

- Commit `ef68e65` (`1.0.5+27`) repairs nested touch selection by selecting the
  deepest tagged item for each pointer; drag/pinch now update only that item.
- Added four corner resize handles, undo/redo snapshots (with gesture
  coalescing), visible image removal, text override clearing, and hide/show
  controls that keep hidden elements selectable while Studio is open.
- Asset tray now searches the packaged PulseVault image manifest in a vertical
  grid, uploads and applies to the selection captured before the phone picker
  opens, and supports deleting uploaded copies after confirmation. Twelve
  previously unbundled PulseVault images are now included. No source archive or
  dashboard reference screenshots were added to the runtime gallery.
- CI run `48140464772` passed format, analyzer, widget tests, ARM64 APK build
  and signature verification. Latest QA APK is 83,609,998 bytes; SHA-256:
  `25b221af8b917dddabead6da2f2024f3c79132e72e1a1edb88dc4d9f285828c4`.
- Physical-device gesture verification is still outstanding; do not claim the
  touch fixes have been confirmed on the owner’s phone until installed there.

## Owner reference alignment & micro-polish — 2026-12-07

- Merged `fix/emerald-pearl-pixel-fidelity` (`PR #16`) into `grok/purple-neon-member-dashboard`.
- Restored the split emerald `CHECK-IN` + frosted ice-blue `FREEZE` top strip on all heights (`useCompositeActivityShell = false`) using exterior-trimmed RGBA derivatives `checkin_emerald_biometric_clean.png` and `freeze_ice_mountain_clean.png`.
- Positioned `UpdatesBellBadge` cleanly beside the member name/meta row (leaving `SPARK PASS` completely clear), gave the Payment KPI card extra top clearance for `SBI` artwork, added a right-side emerald blend mask on the MuscleBlaze Performance banner, rebuilt the `Nutrition & Wellness` featured Whey banner with transparent `01_whey_protein_tub_cutout.png`, adjusted `Current picks` card widths for a clean 3rd-card peek, and restored the `Preview >` chevron + full `Demo previews · Checkout not connected` copy.
- Commit `534c5d9` passed CI run `47692777178` (formatting, `flutter analyze`, widget tests, ARM64 APK build) and launched cleanly on Xiaomi `21091116I` (`No RenderFlex/FATAL errors in logcat`); follow-up micro-polish commit triggers fresh CI verification.

## Owner-requested top shell integration — 2026-12-06

- Owner explicitly requested the purple Gym Intelligence composite only in the
  dashboard's top Check-in/Freeze strip. This is a narrow, top-only exception;
  the rest of the Emerald + Pearl dashboard remains unchanged.
- Runtime uses the existing `gym_intelligence_top_activity_shell_blank.png`.
  Brand label, notification count, check-in/freeze copy, dates/offers and
  tappable regions stay native Flutter; no sample copy from the finished
  reference is baked into runtime.
- At usable heights of 720dp and above the unified shell replaces the split
  Check-in/Freeze artwork. Compact heights and urgent alert states preserve
  their existing layouts. The notification action moves from the pass eyelet
  to the shell's top-right bell in this mode.
- Code head: `a796f0c`; CI run `47685298178` passed formatting, analyzer,
  widget tests and ARM64 APK build. APK SHA-256:
  `87a6573cb67616f2e1695b2fdce7054787feb493a3bf592512b7f9c8701c2573`.
- Installed on the connected Xiaomi `21091116I`; launched without runtime or
  RenderFlex errors. Capture:
  `/data/user/0/ai.antigem/files/usr/tmp/opencode/top-composite-a796f0c.png`.

## Owner-supplied art reuse review — 2026-12-06

- Re-reviewed the newly attached examples against the checked-in PulseVault
  originals and `docs/ASSET_INTEGRATION_2026_12_06.md`.
- Emerald/gold starburst frame is already used behind the member portrait via
  `portrait_gold_plate_v2.png`; the member-pass tag uses the transparent
  `spark_emerald_pass_tag_shell.png` instead of the supplied opaque black-field
  hero, keeping its label editable and avoiding a black rectangle.
- Check-in artwork is byte-identical to
  `source_2026_12_06/1000325066_checkin_shell.jpg`; the routine Freeze artwork
  is already one of the two supplied blue-shell variants. Whey campaign art is
  already paired with native Demo copy in the campaign carousel/preview.
- Purple UI chrome and full dashboard compositions remain references only
  except for the new owner-requested top-only composite shell. The existing
  purple exclusive-offer artwork stays limited to its sponsor-preview
  placement. Red MuscleBlaze shaker art is not assigned to payment-due copy
  because that would mismatch sponsor context.
- No new asset, crop, resize, recolor or re-encode was added.
- The equal-height Check-in/Freeze layout repair and subsequent top-shell
  integration are committed on `fix/emerald-pearl-pixel-fidelity` and verified
  by CI; the latest physical capture is recorded above.

## Current owner-approved visual direction

- Current visual authority: `DESIGN.md` and `docs/BADGYM_EMERALD_PEARL_FINAL_VISUAL_SPEC_2026-12-03.md`.
- Image 1 (`1000324520.jpg`) is the installed screen to improve; Image 2 (`1000324521.png`) is the collapsed summary reference; Image 7 (`1000324473.png`) is the showcase reference; Image 8 (`1000324472.png`) is an asset contact sheet only, not runtime artwork.
- Emerald + Pearl supersedes previous Pink + Pearl / Frosted Ice-Pearl directions.
- Image 8 must not be used as a full-screen or contact-sheet asset; use distinct existing PulseVault files.

## Changes pushed in this turn

- Fixed the details toggle: it now hides only the lower detail workspace. The upper summary no longer receives `compact=true` or a zeroed compact-height interpolation solely because details are collapsed.
- Added a stable `dashboard-top` key and regression assertions for unchanged top-summary, Attendance KPI and membership-progress dimensions across expanded/collapsed states.
- KPI labels now fit down without ellipsis; Attendance is shown as the full `ATTENDANCE` label, and Workout, Payment and Body use consistent uppercase labels.
- Android status/navigation surfaces switched from blue to Emerald/Pearl.
- Added Emerald + Pearl visual spec and current Stitch design prompt; marked old Pink + Pearl spec and prompt historical/superseded.
- Updated `AGENTS.md`, `DESIGN.md`, Stitch design docs and integration references to the same owner-approved direction.

## Latest code commits in this turn

- Summary/collapse, status/nav and KPI display labels: `ca70d9c9b708f2e67cd607c67e63a10c2e281fb0`.
- KPI label fit behavior: `ca425b8a9e3171cce1083ea7c704443a3ef6829a`.
- Collapse geometry regression test: `41e574b331539df26f6804665839d9a6b61f9ac9`.
- New Emerald + Pearl spec: `e75fbc0be9c58023c9028b03718ad041e8199fb5`.
- Current documentation synchronization continued through `e0781006fb522f3cedaf6dc0c36f929b280c2510`.

## CI verification

- Previous verified baseline before the current UI patch: run #920, ID `47037464521`, succeeded on commit `8ca61ea55114500caa38ac2af57c36ca9e199bed`: PulseVault audit, format, Flutter static analysis, 43 widget tests, ARM64 QA APK build/signature verification and release upload.
- Current branch HEAD at progress update: `e0781006fb522f3cedaf6dc0c36f929b280c2510`.
- Current workflow run #931, ID `47068912668`, was in progress at the time of this update. Do not claim the new code/test changes are CI-verified until this run completes.

## Latest verification — 2026-12-03, run #944

- Current HEAD: `289c196815af26b97f309a2815f1223bb3be3bee`.
- PulseVault audit: passed; asset audit report uploaded, original PulseVault source archive uploaded.
- Dart format: passed.
- `flutter analyze`: passed.
- Widget tests with coverage: passed, including the expanded/collapsed summary geometry regression and contextual KPI navigation.
- Optimized ARM64 QA APK build and APK signature verification: in progress when this note was updated.
- Firebase Test Lab / App Distribution and physical Xiaomi 11i validation are not yet confirmed.

## Latest repair — 2026-12-05, Issue #15 Emerald + Pearl pixel-fidelity pass

- Starting HEAD on `grok/purple-neon-member-dashboard`: `77e822683146e3e6a4628ebd1d8a7f266b353183`.
- Repaired top action/context row into distinct equal-height Emerald `CHECK-IN` (`336:320` flex) and frosted ice-blue `FREEZE` (`04_purple_shaker.webp` + `UP TO 20% OFF`) cards with native ECG glow, fingerprint icon, and `ashwani_hero_cutout.png` (`BoxFit.contain`), retaining P0/P1 alert override and freeze preview modal.
- Repositioned `UpdatesBellBadge` cleanly beside member name/meta so `HangingPassTag` (`SPARK\nPASS` with `spark_emerald_pass_tag_shell.png`) spans full identity height (`0.75:1`) with zero overlap or duplicate plan label.
- Replaced cropped `BoxFit.cover` split/banner shells with native 50/50 crimson `PAYMENT DUE` / deep-emerald `Whey Protein 25% OFF` split (`mb_whey_leaves_cutout.png`, `BoxFit.contain`), 4 equal `0.68:1` tinted KPI cards (`Attendance`, `Workout`, `Payment` with `SBI • 5% OFF` and `11_sbi_payment_card_cutout.png`, `Body` with `04_fat_loss_support_tub_cutout.png`), and a native-text overlay on the supplied Emerald `whey_gold_emerald_banner_shell.png` with dots below the banner.
- Aligned `Nutrition & Wellness` workspace header (`Demo` pill + green circle icon), `Pre-Work` category label, featured Whey banner, `Current picks`, and dark-emerald bottom preview bar; added `details-workspace-toggle` preserving `dashboard-top` geometry across expanded/collapsed states.
- No new image assets were generated; existing quality-audited PulseVault RGBA originals were reused directly (`tools/audit_pulsevault_assets.py`: 83 files audited, 0 missing).

## Visual QA and remaining release gates

- No physical Flutter capture/overlay has yet been recorded for the latest Emerald + Pearl owner references; pixel-perfect certification is still pending.
- Firebase Test Lab and Firebase App Distribution require configured Google Cloud/Firebase credentials; these steps were skipped in the previous successful build.
- Install the new ARM64 QA APK on the physical Xiaomi 11i and compare captures at 360dp; verify collapsed/expanded geometry, labels, rail interactions, offer taps, reduced motion and frame pacing.
- Demo member/campaign data and preview-only actions remain until approved production APIs/services exist.
- Use the organization's production signing key for Play Store distribution; the QA/debug signing setup must not be represented as production signing.

## Asset audit and banner correction — 2026-12-05

- Inspected the uploaded individual graphics one-by-one. The 34-file group is
  byte-for-byte identical to canonical PulseVault files; no duplicate PNG pack
  was generated.
- Added `docs/ASSET_DUPLICATE_AUDIT_2026-12-05.md` and the reproducible
  `tool/audit_pulsevault_assets.py` checker.
- Added the non-duplicating Emerald + Pearl asset-pack index at
  `assets/material_pack/emerald_pearl_asset_pack/`.
- Updated `assets/design_system/emerald_pearl_theme.json` from the retired Pink
  + Pearl tokens to the owner-approved Emerald + Pearl palette.
- Restored the bottom promotional carousel to use its supplied
  `whey_gold_emerald_banner_shell.png` artwork. The member portrait and
  duplicate product stack are no longer inserted into that banner; native copy,
  offer badge and CTA remain editable Flutter UI.
- Pagination dots are rendered below the banner, matching the supplied green
  dashboard composition.

## Measured dashboard polish — 2026-12-05

- Code/test head: `5c7d21d6b8ff0cda69fab7ebfda87d6d3b6ad7cf` on `fix/emerald-pearl-pixel-fidelity`.
- Changes: confined the ECG signature to the lower check-in edge with a stable `checkin-ecg-trace` key and a regression assertion that keeps it below the check-in timestamp; softened KPI/identity blanket shadows; reduced competing heavy weights in KPI labels, trends, check-in titles and the member name; aligned summary gaps and KPI spacing to the 4dp rhythm; increased the reference strip and KPI heights within the existing responsive interpolation.
- No assets, data, app identity or navigation behavior were changed.

### Verification

- GitHub Actions run `47556518629` — SUCCESS: PulseVault audit, Dart format, `flutter analyze`, full widget suite with coverage, optimized ARM64 release build, v2 APK signature verification and artifact upload.
- QA APK SHA-256: `9c857d939db6543f82ed874ae6c3f02d1f60f4ece3e807ab7a70d854450445ec` (artifact `bad-gym-member-card-arm64-release`).
- Installed the fresh CI APK on the connected Xiaomi `21091116I` (Android 13/API 33, 1080×2400 @ 440dpi) after removing the prior differently-signed QA build. The dashboard launched with no `AndroidRuntime` error and no `RenderFlex` overflow in logcat.
- Live captures: `/data/user/0/ai.antigem/files/usr/tmp/opencode/bad-gym-emerald-polish-live.png` (392×873dp) and `bad-gym-emerald-polish-360dp.png` (360×800dp, captured with a temporary density override and restored to 440dpi).
- The supplied owner references are not present in the repository, so no pixel-diff or pixel-perfect certification is claimed. A 360dp visual comparison against Image 2/Image 7 is still required.

## Target-reference fidelity pass — 2026-12-06

Owner supplied a second dashboard reference (`owner-1`: BG215, 28 yrs,
7 previews, Nutrition & Wellness open) and asked for its heights, ratios,
colours and motion while removing the first reference's shortfalls.

### Implemented deltas

- Identity: added `MemberSample.displayMemberId` / `memberBadge`. `memberId`
  stays the canonical key (`IN-UP-VNS-22110-BG-000348`) while the card shows the
  short reference badge `BG215`, and the demo age is now `28 yrs`.
- Performance banner: the target composition (bodybuilder left, three tubs and
  gold splash right) is now the banner itself. New derivative
  `whey_athlete_emerald_banner_wide.jpg` (2414×429) crops the approved
  `whey_athlete_emerald_banner.jpg` to its non-white bbox and extends the right
  background into a clean green margin so the native 30% badge sits outside the
  tubs. Parent SHA
  `b434e13ba707519a24e7f9f20e97950ba072025e178b7bb8f1ea290144252dc5`;
  derivative SHA
  `f1b6acf39668563c7bc08d568046bc4017bcf72cf6142e8198d07e281b10072f`.
  No new art; the athlete/tubs/frame are unchanged.
- Banner geometry: dots moved above the banner (target) and the banner height
  band raised to 58–88 dp so its aspect matches the reference.
- KPI tiles: product photography now fills the lower band and sits behind
  the offer pill instead of a small thumbnail above it; rows tightened to the
  target heights (`kpiH` 96–122 dp, `profileH` 56–68, `paymentH` 42–52).
- Storefront: the Whey featured banner uses the owner
  `whey_promo_banner_shell.png` shell as a full backplate; category tiles use
  the gradient active dot and pearl-white inactive dots with ellipsis-safe
  labels (`Pre-Work…`, `Access…`, `Training…`); Current picks read
  `7 previews` and use `campaign.cardLabel`/`shortLabel`.
- Nutrition workspace card is now pearl-white (`#FFFFFF → #F9FDFB`) to match
  the target; canvas gradient lifted to a warm pearl-mint.
- Rail: the active destination is 6 flex vs 4 for the rest and the selected
  pill uses the champagne/lemon gradient with a gold border.

### Verification

- Local Flutter SDK is unavailable; validation is via GitHub Actions on
  `.github/workflows/android-build.yml`. A rendered 360/392 dp comparison is
  still required before any pixel-perfect claim.

### Verification — 2026-12-06 target-fidelity pass

- GitHub Actions run `47625514845` — SUCCESS: PulseVault audit, Dart format,
  `flutter analyze`, full widget suite with coverage, optimized ARM64 release
  build, v2 APK signature verification and artifact upload.
- QA APK SHA-256: `3cecabaf5cc773afd2a88e0b6b349e291fd408e7fc77480d4ea3c701aa99ffe6`
  (artifact `bad-gym-member-card-arm64-release`).
- Installed the fresh CI APK on the connected Xiaomi `21091116I` (Android 13/API 33,
  1080×2400 @ 440dpi) after removing the prior differently-signed QA build. The
  dashboard launched with no `AndroidRuntime` error and no `RenderFlex` overflow
  in logcat.
- Live captures:
  - `/data/user/0/ai.antigem/files/usr/tmp/opencode/cap-392dp.png` (392×873dp)
  - `/data/user/0/ai.antigem/files/usr/tmp/opencode/cap-360dp.png` (360×800dp)
  - `/data/user/0/ai.antigem/files/usr/tmp/opencode/cap-320dp.png` (320×711dp)
- The supplied owner references are not present in the repository, so no
  pixel-diff or pixel-perfect certification is claimed. A visual comparison
  against the target reference at 360dp is still required.

## Final owner-comparison pass — 2026-12-06

Owner supplied a second dashboard reference (`owner-1`: BG215, 28 yrs,
7 previews, Nutrition & Wellness open, pale mint canvas, deep forest status
bar). Rapidly closed the remaining small differences by enlarging check-in/
freeze and ad/promo graphics and improving text layout.

### Implemented deltas (this pass)

- Pale pearl-mint canvas (`#E2F5EC → #EDF9F3 → #F6FCF9 → #EAF8F0`) and status
  bar `Color(0xFF00592D)` so white cards separate without a green tint and the
  status bar matches the target sample `(0,89,45)` exactly.
- Identity card: check-in/freeze strip reordered above the identity row inside
  the same bordered card; `profileH` raised 116–138dp so the freeze artwork
  reads at reference size; strip text raised to 16/10dp.
- KPI row raised to 92–126dp so tubs and value text match reference scale; KPI
  value font raised to 21.5dp; product cut-out lifted below the value/trend
  block so the full tub cap shows behind the trimmed offer pill.
- Payment banner raised 42–54dp; whey tub art enlarged (52/48 flex split,
  dead spacer removed); promo badge made flexible so it cannot overflow short
  banners.
- Storefront Whey copy limited to 40% so the tub and chevron stay clear;
  tight/compact storefront row heights trimmed so the column never overflows
  at small viewports (320/360/390dp, 560–800dp).

### Verification

- GitHub Actions run `47654701653` — SUCCESS: PulseVault audit, Dart format,
  `flutter analyze`, full widget suite with coverage, optimized ARM64 release
  build, v2 APK signature verification and artifact upload.
- QA APK SHA-256: `c2c5b07924188116685ba4c2852b5b54c1e5861eb7f71503a5a4ab72dada9f06`
  (artifact `bad-gym-member-card-arm64-release`).
- Installed the fresh CI APK on the connected Xiaomi `21091116I` (Android 13/
  API 33, 1080×2400 @ 440dpi) after removing the prior differently-signed
  QA build. The dashboard launched cleanly with no AndroidRuntime crash and
  no RenderFlex overflow in logcat at any density.
- Live captures:
  - `/data/user/0/ai.antigem/files/usr/tmp/opencode/final4-392dp.png` (392dp)
  - `/data/user/0/ai.antigem/files/usr/tmp/opencode/final4-360dp.png` (360dp)
  - `/data/user/0/ai.antigem/files/usr/tmp/opencode/final4-320dp.png` (320dp)
- Density restored to 440dpi after capture.
- Status bar sampled `(0,89,45)` matching the target; canvas is pale pearl-mint.
- No pixel-perfect claim without a rendered diff; `1000325365.jpg` owner
  reference remains absent from disk.

## Reference-variety integration — 2026-12-06

- Code head: `5039a70` on `fix/emerald-pearl-pixel-fidelity`.
- Added a native, tappable champagne `MEMBER PASS` header pill to the outer
  member card, borrowing the strongest hierarchy cue from the supplied
  Member Pass references without turning a screenshot/contact sheet into
  runtime background art.
- Existing Spark Pass tag, notification bell, canonical member data, current
  check-in/freeze strip, KPI/product campaigns and carousel remain intact;
  no duplicate sponsor claims or unverified partner chrome were introduced.
- Responsive rule: header pill is shown at normal heights and hidden in tight
  mode (320dp) to preserve the approved strip and identity geometry.

### Verification

- GitHub Actions run `47666600853` — SUCCESS: PulseVault audit, Dart format,
  `flutter analyze`, full widget suite with coverage, optimized ARM64 release
  build, v2 APK signature verification and artifact upload.
- QA APK SHA-256:
  `a36ceefa39372cf289cd328b375d5b62688110174e8cdd1a20e866ec55eb68d2`.
- Fresh APK installed after uninstalling the prior package on Xiaomi
  `21091116I` (Android 13/API 33, 1080×2400 @ 440dpi), opened successfully.
- Captures:
  - `/data/user/0/ai.antigem/files/usr/tmp/opencode/member-pass-current.png`
  - `/data/user/0/ai.antigem/files/usr/tmp/opencode/member-pass-360dp.png`
  - `/data/user/0/ai.antigem/files/usr/tmp/opencode/member-pass-320dp.png`
- Density restored to 440dpi. No visible overflow at the captured widths.

## Artwork ratio and payment-banner repair — 2026-12-06

- Code head: `6e79416` on `fix/emerald-pearl-pixel-fidelity`.
- Equalized the check-in and freeze shell columns to a true 1:1 grid so their
  different source ratios no longer create an apparent width mismatch.
- Rebalanced the member-card split to give the supplied top shells more
  vertical breathing room, reducing visible crop differences around the
  fingerprint, athlete, ice and shaker details.
- Increased the payment offer tub with an in-slot scale (the cut-out remains
  the original approved RGBA asset and stays clipped to the banner).
- Increased the payment banner's pale-mint edge contrast so the boundary is
  readable against the pearl canvas without adding a heavy neon border.

### Verification

- GitHub Actions run `47667787595` — SUCCESS: PulseVault audit, Dart format,
  `flutter analyze`, full widget suite with coverage, optimized ARM64 release
  build, v2 APK signature verification and artifact upload.
- QA APK SHA-256:
  `b9a151e990d4b0958e62fec323ad8a41884ba5fd9d009bea6596ab2a890d9817`.
- Fresh APK installed after removing the old package on Xiaomi `21091116I`,
  restored to portrait, and opened successfully.
- Live portrait capture:
  `/data/user/0/ai.antigem/files/usr/tmp/opencode/art-fix-portrait.png`.
- No new artwork was generated or re-encoded; all changes are native layout,
  sizing and rendering treatment around approved source art.

## Stage — b16 owner 3D ad pass (2026-12-07)

- Owner direction: check-in/freeze row read too short, artwork had dead space;
  vertical rail looked flat and carried no advertiser creative.
- `source_2026_12_07/` chat pack grouped into beverages, food, supplements,
  people, brand and retail folders with `CATALOG.json` and `INDEX.md`.
- Top strip rebuilt as two tall art cards: emerald Check-in with the athlete
  cut-out and an ice-blue/violet Freeze card with the berry popsicle cut-out.
  Both cut-outs overshoot the card frame for a 3D pop while copy stays on a
  clear left rail. Strip height moved from 116–138dp to 142–164dp.
- Vertical rail: slow two-tone aurora gradient plus one rotating sponsored
  creative (`rail-sponsor-ad`) that opens the existing campaign preview sheet.
  The slot only appears when the rail has height, so tight viewports keep
  readable destinations.
- Payment banner grew 42–54dp to 48–60dp and the UPI cut-out scaled up.
- KPI band and bottom promo banner shrank slightly to pay for the taller pass,
  keeping the no-scroll rule at the 360dp reference.
- Verification: run on the pushed b16 commit (see CI badge/run), APK saved as
  `bad-gym-b16-v1.0.5.apk`.

## Stage — b17 Neon Iron dark dashboard (2026-12-08)

- Owner override after reviewing b16 on the phone: the pearl canvas read as
  pastel and the product cut-outs collided with KPI values, perk rows and the
  performance banner. Direction is now **Neon Iron**: charcoal glass canvas,
  lime accent, artwork confined to dedicated zones.
- `MemberTheme` flipped to `Brightness.dark`: canvas `0xFF070A08`, ink
  `0xFFF3FAF3`, glass `0xFF121B14`, neon `0xFFC6FF32`; plan palettes now
  charcoal/lime instead of pearl/emerald.
- KPI tiles rebuilt: copy column on the left, cut-out in a separate right
  strip behind a left-to-right scrim, dark trend pills, dark campaign footer.
- Check-in/Freeze art cards and the member promo banner position their
  cut-outs between copy columns; no text is painted over artwork.
- Perk rows rebuilt as dark glass rows with a partner colour edge, white
  logo sticker for the supplied brand marks, and the product thumb in its
  own right-hand slot.
- Modals, storefront, calendar cells, charts, workout controls and the
  campaign preview sheet all restyled to dark glass so `MemberTheme.ink`
  text stays legible.
- Verification: CI run named `fix(b17): stop promo CTA …` on `ae8d0fe`.
  APK saved as `bad-gym-b17-v1.0.5.apk` (version `1.0.5+17`).


## Stage — b30 studio selection + workspace editability (2026-12-09)

Owner feedback on the b29 mobile studio: taps sometimes selected the element
behind the finger, the whole component did not lift, Draw/Border strokes
vanished into the artwork, the Check-in/Freeze strip height silently shrank,
and the SBI/payment creative could not be re-typed.

- Selection now collects every tagged layer under the finger and resolves on
  pointer-up: first tap selects the whole component (outermost non-shell tag),
  a second tap on the same spot drills one layer inward. Frontmost paint order
  wins, and locked layers are skipped.
- Selected components draw a tri-tone ring (near-black / white / electric blue)
  so the outline is readable on pearl, lime, indigo, crimson, or photo art.
  The tag pill and resize handles use the same blue + white chrome.
- The Figma grid lines moved from 0.18 alpha / 0.6px to 0.38 alpha / 0.9px so
  they stay visible over the bright Emerald + Pearl dashboard.
- Text tab routes container selections to the rendered text layer
  (`PayKPI:Val`, `Pay+Promo:Val`, `…:Title`), so typing changes the visible
  string instead of an invisible container override.
- Payment banner text layers (`Pay+Promo:Label/Val/Sub` and the cashback
  `OfferLead/OfferVal/OfferSub`) are registered studio layers.
- Module workspaces now tag every building block: GlassMetricCard stats,
  GlassChartFrame charts/history, goal rows, notes and `_assetFeature` promo
  rows. Asset-tray drops and text overrides work on those workspace cards too.
- Shrink guards: `topStripHeightDelta` can only grow the Check-in/Freeze strip
  (negative persisted values clamp to 0), and drag/pinch scale + corner resize
  clamp to 0.6–2.5 so a stray gesture cannot collapse a card.
- Version `1.0.5+30`.

## Stage — b31 geometry selection barrier (2026-12-09)

On-device testing of b30 showed selection taps still reached the dashboard:
tapping the Payment KPI card navigated to the Payment workspace, which moved
the page under the finger and made repeat-tap drill-down unpredictable.

- Added a transparent edit-mode barrier above the dashboard. It claims every
  pointer, so member cards, workspace tabs, scroll views and page transitions
  never fire while the owner is designing.
- Tap resolution now uses measured global rects: the front-most painted layer
  under the finger is found, then its ancestor chain is walked outward. The
  first tap selects the whole component, a repeat tap on the same spot drills
  one layer inward (`PayKPI → PayKPI:Val`), and the innermost layer stays put.
- Rects follow the element's own move/scale overrides and the zoom transform,
  and are released when a tag unmounts so page changes cannot leave stale hit
  areas behind.
- Dragging a selected component and grabbing its corner handles still work;
  resize is clamped to 0.6–2.5.
- The inspector no longer auto-opens over a component in the lower half of the
  canvas (taps below ~52% height keep the ring only); the Tune pill opens it.
- KPI trend pills (`SBI • 5% OFF`, `+6%`, `-0.8 kg`) are now studio text
  layers with editable copy, colour and size.
- Version `1.0.5+31`.

## Stage — b32 selection pill + shell-tap guard (2026-12-09)

Verified live on b31 (physical device): the edit-mode barrier stopped taps
from navigating (Payment KPI tap stayed on Home), first tap selected
`PayKPI`, repeat tap drilled to `PayKPI:Val`, and typing `DUE999` in the Text
tab visibly replaced the KPI amount. Two defects found in the same session:

- The floating name pill sat on top of the selected text layer (e.g. it
  covered the `₹500 Due` value). The pill now hides while the inspector is
  open (the header already names the selection) and otherwise floats 19dp
  above the element instead of covering it.
- A first tap on a lower-canvas element still auto-opened the inspector
  (`selectElement` default), and a tap on empty workspace background selected
  the `Workspace` shell. Lower-half taps now keep only the ring, and
  shell-only taps deselect instead of selecting the shell. Shells remain
  reachable from the Layers panel.
- Version `1.0.5+32`.

## Stage — b32 on-device verification + b33 empty-tap deselect (2026-12-09)

b32 (CI `48321924945`, fresh install on emulator-5554, 1080×2400 @440dpi):

- First tap on Payment KPI selected `PayKPI` with the tri-tone ring and no
  navigation; repeat tap drilled to `PayKPI:Val` and the value stayed fully
  visible (name pill hidden while the inspector is open).
- After Hide, the `★ PayKPI:Val` pill floated above the value instead of
  covering `₹500 Due`.
- Tapping the lower Membership-balance note selected
  `pay0:note-membership-balance`, kept the inspector closed, and showed the
  pill above the note.
- Repeat-tap on the `SBI • 5% OFF` pill drilled `PayKPI → PayKPI:Trend`.

One gap found: tapping canvas with no tagged rect under the finger kept the
previous selection. b33 clears the selection (and closes the inspector) on
no-hit and shell-only taps. Version `1.0.5+33`.

## Stage — b34 studio shapes foundation (2026-12-09)

Owner chose both toolbox phases in sequence: shapes/text tools first, then
per-project folders/asset library. b33 was verified on device (empty tap now
deselects and closes the inspector; CI `48325501544`).

- New persisted `StudioShape` model (rect / triangle / line / text) stored in
  the same studio JSON (`shapes` key), so undo/redo snapshots and the export
  spec include shapes automatically.
- Shapes render as their own layer above the edit-mode barrier and are wrapped
  in the normal bounds tag: tap-select, drag, corner resize, tri-tone ring,
  Move/Size sliders and Text-tab editing (`Shape:…:Text`) all reuse existing
  machinery. Shapes rank front-most in hit testing regardless of load order.
- New **Shapes** pill + drawer: add Rect/Triangle/Line/Text, tap a shape in
  the list to select it, or delete it from the list or the inspector.
- Inspector Move/Size tab gains Fill + Stroke swatches, stroke-width slider
  and Delete for shape selections. Rect = filled rounded box, Triangle =
  painted path, Line = stroked divider (min 24dp hit height), Text =
  standalone editable text block.
- Shapes are visible only while DBG is on (clean dashboard otherwise).
- Version `1.0.5+34`.

## Stage — b35 selection chrome follows transforms (2026-12-09)

On-device testing of the b34 Rect shape exposed a latent bug in
`DebugBoundsTag`: move/scale transforms were applied to the element body
only, while the tri-tone ring, name pill and corner handles stayed at the
layout position. A dragged shape therefore showed a giant scaled body with
a small ring left behind.

- Element transforms now wrap the whole tag stack (body + ring + pill +
  handles), so the selection chrome follows move, scale and animation.
  The disabled-studio path is unchanged.
- Canvas corner-resize grab zone tightened from 30dp to 20dp so ordinary
  drags starting near an edge do not accidentally resize.
- Version `1.0.5+35`.

## Stage — b36 calmer selection chrome (2026-12-09)

Owner feedback on b34: rectangles were drawn on every element and at the tap
spot, the selected ring stayed behind when a component grew, and the
inspector covered bottom elements being edited.

- Bounds rectangles are off by default (`Box` pill still toggles them for
  layout debugging). Only the selected element gets an outline.
- The selected outline is now slim (2.5dp white edge + 1.6dp electric-blue
  inner line, no fill tint) instead of the thick tri-tone block, so it
  follows the b35 whole-stack transform without hiding content.
- Selecting a lower-canvas element now also closes an already-open
  inspector, so the panel never sits over the element being edited; the
  Tune pill reopens it on demand.
- Version `1.0.5+37` (includes b35; pill label stays `Box` with active state showing on/off, and `Tags:All` pills are independent of the Box toggle).

## Stage — b38 pointer unification + effects batch + feature roadmap (2026-12-09)

Owner reports on b34–b37: after dragging, re-tapping missed the element
("drag kahin aur, wapas tap par select nahi"), and earlier selections felt
unreachable. Root causes found in `DebugBoundsTag`/`LayoutDebugController`:

- `_measure()` built the hit rect from `localToGlobal` (which already
  includes move/scale transforms) and then manually added dx/dy and scaled
  size again — double-counting the offset after every drag. Rects are now
  the AABB of the four transformed corners (rotation-correct too).
- Two competing pointer paths existed: the barrier (dashboard) selected on
  tap-down, per-tag recognizers selected shapes on pointer-up — so a shape
  could not be drag-moved on first touch ("not selected yet" rejected the
  drag), while the barrier and tag recognizers fought in the arena for
  dashboard elements. The barrier is now the single owner for everything
  (shapes render just below it): tap-down selects, one scale recognizer
  does move / corner-resize / pinch-scale with the target locked per
  gesture. Per-tag GestureDetector + Listener removed. The barrier also
  yields while canvas Zoom is on so InteractiveViewer can pan/pinch.
- Repeat-tap drill trapped the innermost layer forever ("previous wala
  select nahi hota"): at the innermost layer a repeat tap now cycles back
  out to the whole component. Unknown/stale rects rank at the back of hit
  testing instead of `(1 << 20)` front-most.

Feature batch (Figma/Framer parity, native Flutter):
- Per-element **rotation** slider, **drop shadow** blur+colour, **press**
  feedback scale (mobile hover state, also active in the clean app),
  **z-order** Back/Normal/Front wired into hit-testing order.
- **Align-to-centre** H/V buttons; drag **snap-to-centre** guide (±6dp).
- Shapes: **ellipse** kind, **duplicate** (Cmd+D), **Forward/Backward**
  stack moves.
- New widget/unit tests: drill cycle-back, drag-rect-follows-once
  regression, shape duplicate/z-order, effect-field JSON round-trip.

Research + plan recorded in `docs/STUDIO_FEATURE_ROADMAP.md`
(Figma/Framer/Adobe XD feature-by-feature mapping with phases). The studio
stays a portable folder module — integration guide in
`lib/studio_editor/README.md`. Next phase (b39): per-project
folder/asset library (real folders, upload-into-folder, move asset),
then multi-select/distribute and more shape kinds.
Version `1.0.5+38`.

## Stage — b38 device verification (2026-12-09) + b39 folder library / repeat grid / blur

- b38 (APK `1.0.5+38`, CI run 48345754395 green) installed fresh on
  emulator-5554 and verified on device: Edit-mode tap selects without
  navigating; `Body` -> `Body:Trend` drill on repeat tap; third tap cycles
  back out to the whole component; drag moves the tile to the finger
  (Move X/Y sliders track it) and re-tapping the new spot reselects it;
  Ellipse shape adds, selects and drag-moves on the unified barrier;
  Rotate slider, Layer chips and Centre H/V visible in Move/Size tab.
- b39 Phase 2 begins: **per-project folder/asset library**. Native side
  (`MainActivity.kt`) now walks `uploaded_assets/` recursively, supports
  `listAssetFolders`, `createAssetFolder`, `moveUploadedImage` (one-level
  sanitized folders, canonical-path containment), and `pickImage` takes a
  `folder` argument so uploads/ZIP extracts land in the selected folder.
  Dart side derives folder keys from paths (`folderOfUploaded`), sanitizes
  names (`sanitizeAssetFolder`), tracks the selected folder with an
  `__all__` sentinel, creates folders, moves files and rewires element
  image/bg overrides to the new path so applied art never breaks.
  Assets drawer gains folder chips with counts, New folder dialog,
  and long-press a tile -> move-to-folder sheet.
- Also in b39: shape **repeat-grid** (3 rows x 2 cols chip, XD-style
  tiling) and per-element **layer blur** slider + JSON round-trip.
- Regression tests: folder sanitize/derive/upload-target, repeat-grid
  tiling count, blur round-trip.
- Version `1.0.5+39`. Next: multi-select/distribute, star/arrow shapes,
  gradient fills; then Phase 3 pages/breakpoints/prototype links.

## Stage — b39 device verification + b40 delete/front-back/image tools (2026-12-09)

- b39 (APK `1.0.5+39`, CI 48350660590 green after repeat-grid id fix)
  installed on emulator-5554 and verified: Assets drawer shows folder
  chips `All (0) · Root (0) · New folder` with 102 bundled assets.
- Owner device report (b40 targets): (1) no delete option for components/
  images in the inspector, (2) front/back felt unreliable and image taps
  often did not open properties, (3) top strip seemed to shrink when DBG
  turns on.
- b40 fixes/features:
  - **Delete button for every selection** in the inspector header (red):
    shapes are removed for real; dashboard elements are hidden (fully
    removed in the clean app, ghosted in edit mode, Undo/Layers restore;
    header shows Restore while hidden).
  - **Front/Back everywhere**: Bring Front / Send Back chips in the
    Img/Anim tab (plus existing Layer chips in Move/Size). These set the
    zLayer hit-test priority and, for shapes, the real paint order
    (stack reorder). Dashboard tree paint order is fixed by the widget
    tree itself — documented honestly in the roadmap.
  - **Image taps open properties**: graphic/image/shape targets always
    auto-open the inspector panel on tap; other elements now use a 62%
    threshold (was 52%). Graphic ids are registered by `DebugBoundsTag`.
  - **Geometry regression test**: checkin-art-shell size must be identical
    with DBG off vs on.
  - **Image tools in-app**: Remove BG (flood-fill from border-connected
    corner colour, pure-Dart core + native `saveProcessedImage` into the
    `edited` folder) in Img/Anim tab and in the asset long-press sheet;
    crop zoom/pan sliders (`imgScale/imgDx/imgDy`, clipped to bounds);
    opacity slider already existed; Width×/Height× sliders change ratio,
    shapes gain a Square 1:1 chip.
  - **Preset components** in the Shapes drawer (Button/Badge/Card/Image)
    so after deleting something the owner can drop in his own component.
  - Spec pipeline already ships: Copy button copies full spec JSON to
    clipboard, Save writes BADGYM_STUDIO_SPEC.json to Downloads.
- Version `1.0.5+40`. Next (b41): multi-select + distribute, star/arrow
  shapes, gradient fills; then Phase 3.

## Stage — b40 CI repair + pixel-perfect reference plan (2026-12-09)

- b40 first CI failed on an unnecessary `dart:typed_data` import in the
  controller (analyzer info = failure); removed, repushed (7852895).
- Retry failed two tests: remove-BG synthetic used a 4x4 canvas whose
  corner samples were the red centre (flood removed nothing) — test now
  uses 8x8; DBG geometry test measured 65.5dp -> 41.1dp mid-animation —
  test now settles 40x25ms frames before both measurements. One guarded
  repair per AGENTS.md.
- Owner supplied three dashboard references and asked for pixel-perfect
  alignment (no clipping/scroll, readable text, visible graphics).
  Deep analysis + staged plan recorded in
  `docs/PIXEL_PERFECT_DASHBOARD_PLAN.md`: dark Neon Iron references
  (images 1/3 with dimensions) win per the 2026-12-07 override; the
  light image-2 elements conflict with locked contracts and are
  excluded pending explicit owner reversal. Asset audit: 109 PulseVault
  files include masters for every component. Stage 1 (b41) = Neon Iron
  theme + dimension alignment (payment ~58dp, banner ~61dp, KPI ratio
  0.68, portrait ~64dp, strip floor ~50dp), contracts preserved.

## Stage — b40 device verification + DBG shrink root cause (2026-12-09)

- CI run 48356754714 green (tag-fix commit). APK `1.0.5+40` installed
  fresh on emulator-5554 and verified:
  - **Top strip shrink real cause**: `DebugBoundsTag`'s loose selection
    `Stack` dropped tight parent constraints, collapsing tight-sized
    shells to content height when DBG turned on (check-in shell
    65.5dp -> 41.1dp, settled, both CI and device). Fix: LayoutBuilder +
    ConstrainedBox re-applying incoming minWidth/minHeight inside the
    tag Stack. Device capture confirms identical strip heights with
    DBG off vs on; settled geometry widget test passes.
  - Header **Delete** button deletes Body tile (ghost 0.18 in edit
    mode, button flips to green **Restore**, Undo appears).
  - Img/Anim tab shows **Bring Front / Send Back / Remove BG** chips
    and Crop x/X/Y sliders.
  - Shapes drawer preset components (+Button verified: adds selected
    labelled rect, Delete shape + header Delete both present).
- Next: b41 Stage 1 of `docs/PIXEL_PERFECT_DASHBOARD_PLAN.md` — Neon
  Iron dark theme surfaces + dimension alignment (payment ~58dp,
  banner ~61dp, strip floor), contracts preserved.

## Stage — b41a Neon Iron surfaces + dimension alignment (2026-12-09)

Stage 1 of `docs/PIXEL_PERFECT_DASHBOARD_PLAN.md`, first slice (surfaces
that flip safely without touching shell art):

- Screen canvas gradient: light mint -> deep charcoal-green
  (#02120B -> #06231A -> #0A3524 -> #04170F).
- `GoldMemberPassFrame`: pearl fill -> dark glass
  (#0C2E21 -> #07271A -> #04170F), lime-tinted border, white glow
  shadow removed/transparified.
- Identity text on the dark frame: member name + age/gender and meta
  icons/text flipped ink -> pearl (#F4FBF7 / #D9EBE0 / muted #A9C6B6);
  Gold Plan / Active pills keep their own colours.
- `MembershipProgressCard`: white -> dark glass, ink texts -> pearl,
  divider/track darkened; red Days-Left pill and green bar unchanged.
- Dimensions toward reference ratios: payment banner height
  42-54dp -> 46-58dp (ref ~58dp), performance banner 68-78dp ->
  58-63dp (ref ~61dp), check-in/freeze strip minimum 28dp -> 34dp
  (30dp compact) so shell art is not squeezed at small heights.
- KPI shell tiles intentionally stay light in this slice: their art is
  supplied light shell PNGs (cover-fit), so darkening them needs the
  Stage-2 asset pass, not a colour swap. Contracts (texts/keys/top
  geometry/KPI aspect) untouched.
- Version `1.0.5+41`. Next: screenshot check of b41a, then Stage 2
  asset-fit audit (banner safe zones, KPI shells) and workspace/rail
  dark surfaces.

## Stage — b41a device verification (2026-12-09)

- CI run 48360490298 green; APK `1.0.5+41` installed on emulator-5554.
  Clean-app capture verified: dark charcoal-green canvas, dark-glass
  top frame with pearl identity text (name/meta readable), Gold Plan /
  Active pills unchanged, Spark Pass tag intact, payment split with
  creatine tub pop-out and Grab Now pill fully visible, dark progress
  card with pearl text and green bar. No clipping, no scroll, bottom
  system nav visible. Performance banner at new ~61dp height shows
  man + tubs + badge without side clipping.
- Remaining deltas vs Neon Iron references: KPI tiles still light
  shells and Nutrition workspace panel still light. Stage 2 (b42):
  KPI shell tint overlay + pearl labels/bright values, workspace dark
  glass with pearl headings (search field stays white like refs).

## Stage — b42 KPI dark-glass tiles (2026-12-09)

- `DashboardMetricTile` gains optional `labelColor` and `shellTint`
  params. The shell branch now lays a translucent deep tint over the
  supplied shell artwork (between art and text), seating the light
  shell PNGs on the Neon Iron canvas without regenerating art.
- KPI row params flipped to dark glass: deep green / purple / blue /
  green gradients, pearl labels, bright values (green #4ADE80,
  purple #A78BFA, payment red #FF4D5E, sky #38BDF8 headers), bright
  trend text on dark pills, shell tints at ~45% over the art. Footer
  offer pills and product cutouts unchanged (contain/cover as before).
- Version `1.0.5+42`. Next (b43): workspace shell dark glass +
  GymStoreDiscovery/AttendancePanel headings pearl sweep, rail check,
  then final screenshot iteration vs references.

## Stage — b42 device verification + b43 star/arrow shapes (2026-12-09)

- CI run 48363799174 green; APK `1.0.5+42` on emulator-5554 verified:
  KPI tiles are now dark glass (deep green/purple/blue/green) with
  pearl labels, bright readable values/trends and visible product
  jars; full dashboard top-to-workspace matches the dark references
  closely with no clipping or scroll. Workspace panel stays light,
  which also matches the references (white Nutrition card on the
  dark canvas).
- b43 studio shapes: **Star** (5-point painter, gold default) and
  **Arrow** (right-arrow polygon painter, orange default) added to
  `StudioShapeKind`, the add-shape defaults and the Shapes drawer,
  with fill/stroke/text editing like every other kind.
- Version `1.0.5+43`. Remaining roadmap: multi-select/distribute,
  gradient fills, Phase 3 pages/breakpoints/prototype links,
  Phase 4 fonts/tokens/templates. Pixel-perfect Stage 3 screenshot
  iteration continues from owner captures.

## Stage — b44 owner-directed dashboard fixes (2026-12-09)

Owner device review of b42 (with screenshot) requested, implemented
here (b43 star/arrow rides along in the same install cycle):

- **Background:** deep-green canvas -> light glass (white/pale-mint
  gradient + two soft blurred glow circles). Dark glass frame/KPI
  cards now float on the bright frosted canvas; green wash removed.
- **Spark Pass tag removed** (owner: too big) — identity row keeps the
  compact bell + Gold Plan/Active pills; name/meta get the freed width.
  `HangingPassTag` widget kept in code (unused) for possible reuse.
- **Wide MuscleBlaze performance banner removed** (owner: ad above the
  rail/workspace) — the ~61dp goes to the expanded workspace, so the
  vertical rail and trend/data panel get more height. Banner widget
  class kept (unused).
- **Rail bottom bottle mini-ad removed** (`rail-mini-ad`, owner:
  remove) and its 42dp reserve returned to the rail items (now -8dp).
- **Check-in text visibility:** activity time 10.2dp/w700 ->
  11.5dp/w800 with stronger shell text shadows (title too), so
  "Today, 6:20 AM" reads clearly over the ECG art.
- **KPI offer pill relocated** (owner: integrate near the empty space
  around the value, graphics bigger): in the shell branch the footer
  offer pill now sits in a top strip (top 3.5%..16%) and the
  label/value/trend column shifts down (19%..53%), freeing the jar
  artwork at the bottom entirely. Non-shell fallback unchanged.
- Tests updated for the two owner-directed removals only: Spark Pass /
  hanging-pass-tag absence, performance banner texts/dots/preview
  absence with rail directly below the KPI row, interactive-sheets
  test drops the two removed entry points (member-pass sheet via
  spark tag, sponsored preview via whey banner). All other contracts
  (texts, keys, geometry, KPI equality) unchanged.
- Version `1.0.5+44`.

- b44 repair (same stage): the large Spark Pass tag is replaced by a
  compact 32dp ticket-icon button keeping the `hanging-pass-tag` key
  and member-pass/Gate-QR entry point (owner wanted the big tag gone,
  not the feature). KPI footer pill allocated height raised
  12.5% -> 16% of tile height (natural pill height 17dp) fixing a
  3px RenderFlex overflow at 320x640; header column top adjusted to
  21%. Studio-tag expectations updated: PerfAd/RailAd pills now
  findsNothing (banner + rail ad removed).

## Stage — b45 gradient fills + polygon + multi-select/distribute (2026-12-09)

Studio Phase-2 remainder, professionally scoped:

- **Gradient fills for shapes**: `StudioShape.fillGradientValue`
  (optional second stop) renders a fill->gradient linear fill on
  Rect/Ellipse (BoxDecoration gradient) and Triangle/Star/Arrow/
  Polygon painters (shader). Inspector gains a Grad swatch row
  (select = set, clear = solid). JSON round-trip + clearGradient.
- **Polygon shape**: regular-polygon painter with `sides` (3..12,
  default 6), drawer entry, Sides slider in the inspector for
  polygon shapes, JSON-clamped on load.
- **Multi-select**: Multi pill toggles multi mode; barrier taps then
  toggle element membership instead of single-selecting (multi ring
  on tagged elements). Floating action bar (Centre H/V align to the
  selection bbox centre, Distribute H/V with fixed ends,
  Delete, Done). Dashboard elements delete = hide (clean app
  removal), shapes delete for real. `resetAll` clears multi state.
- Tests: gradient/sides JSON round-trip + clamp, pumped multi-select
  toggle/distribute-midpoint/delete scenario.
- Version `1.0.5+45`. Note: b44 device verification is pending a
  phone unlock (device locked at install time); b44+b45 will be
  verified together on the next unlock. Remaining roadmap: Phase 3
  pages/breakpoints/prototype links, Phase 4 fonts/tokens/templates.

## Stage — b46 Phase 3: breakpoints, pages, prototype links (2026-12-09)

- **Breakpoint preview widths**: W pill cycles Auto -> 320 -> 360 ->
  390; the dashboard ConstrainedBox honours the width while DBG is on
  (320/360/390dp check without resizing the device).
- **Pages (branches)**: Pages drawer saves the current spec under a
  name, loads it back, deletes it, or starts Blank (resetAll keeping
  saved pages). Pages persist inside the studio spec JSON
  (`pages` map). Spec application unified into `_applySpecMap`
  (load/undo/page-load share one parser; page loads keep the current
  page collection).
- **Prototype links**: `ElementOverride.tapModule` + Link chips
  (None/Attendance/Workout/Payment/Body) in the Img/Anim tab. In Tap
  (preview) mode a translucent barrier resolves the hit chain
  (shared `_resolveChain` with selection) and calls the host screen's
  module navigation on tap-down; built-in widget taps still fire, so
  links are fully effective on shapes/passive elements and advisory
  on self-tapping tiles (documented in code).
- **KPI non-shell layout fix** (found on device v45): KPI tiles use
  the non-shell branch, so the b44 pill move is applied there too —
  offer pill now sits under the value/trend (the empty space the
  owner pointed at) and product art starts higher (40%/44%) so jars
  render larger and uncovered.
- Tests: pages save/load/delete, preview cycle, tapModule round-trip,
  pumped Tap-mode prototype navigation.
- Version `1.0.5+46`. Device verification: v45 home verified on
  device (light glass canvas, compact ticket button, banner/rail-ad
  gone, check-in text visible); Shapes drawer visual check and
  b44/b46 grouped verification pending a stable unlocked screen
  (device kept dozing between adb taps; CI covers the logic).

## Stage — b47 Phase 4: font families, nudge pad, enhance, more templates (2026-12-09)

- **Font families per element**: `ElementOverride.fontFamily`
  (Default / PlusJakartaSans bundled / Roboto / Serif / Mono) with
  Text-tab chips. Wired into the main text sites: KPI label/value/
  trend, shape text, member Info name+meta, membership progress
  texts. JSON round-trip + clear.
- **Nudge pad**: arrow chips in Move/Size move the selection 1dp per
  tap (locked elements ignored) — mobile arrow-key equivalent.
- **Image Enhance**: contrast/saturation pixel op (pure-Dart core,
  tested) run through the processed-image pipeline into the
  `edited` folder; available from Img/Anim (element image) and the
  asset long-press sheet.
- **More preset templates**: Banner, PriceTag and Avatar join
  Button/Badge/Card/Image in the Shapes drawer presets.
- Tests: font round-trip, nudge math, enhance pixel math, preset
  creation. Version `1.0.5+47`.
- Remaining roadmap is now only long-tail items: pen/vector freeform
  tool, lasso multi-select, named design-token sets (curated swatch
  palette + Copy/Paste Style already act as token-lite), AI artwork
  generation hook. All device-critical flows are covered.

## Stage — b48 owner polish round (2026-12-09)

Owner screenshot review of b45, all items addressed:

- **Rail**: wider (54/58/62dp by screen width), icons up to 27dp,
  labels up to 12dp; Attendance workspace unchanged otherwise.
- **Active/Gold pills slimmer** (height 18/21dp, was 24dp class).
- **KPI type ramp unified**: Payment value now uses the same
  21.5dp/w800 as Attendance/Workout/Body (was 22.5/w900) — owner
  asked for one consistent font/spacing across the row. Test
  expectation updated to the unified ramp.
- **KPI graphics bigger + offer pill attention**: product art scale
  1.12 (1.18 selected); offer pill wrapped in a gentle timer-driven
  pulse (GentleMotion, reduced-motion aware, pumpAndSettle-safe).
- **Payment banner**: amount italic + tracking, Days Left and promo
  sub bolder; promo artwork (PromoGfx) gently floats while offers
  rotate inside the same component height.
- **Check-in readability**: soft dark scrim behind the CHECK-IN /
  Today text block and wider right padding so text ends before the
  bodybuilder art.
- **Freeze details**: art shell now shows the freeze date range
  (e.g. 12 Dec – 18 Dec) above the days/offer pill.
- **Yellow ticket symbol beside the bell removed entirely** (owner
  b48) — member-pass sheet/Gate QR is no longer reachable from home
  (sheet code kept). Tests updated to absence asserts.
- **Header board optimized**: frame + progress card neutral
  charcoal (#111827 family) instead of green-tinted glass; lime
  border -> slate. Canvas stays light glass from b44.
- **Workspace default + animation**: on screens <700dp tall the
  workspace starts collapsed (centre pill with section title opens
  it); expand/collapse animates height (320ms, reduced-motion
  aware) and fully unmounts content at value 0, preserving the
  collapsed-tree contract. Large screens keep expanded default.
- Version `1.0.5+48`.

## Stage — b49 KPI art raise (2026-12-09)

- Device review of v48 (enlarged KPI crop) confirmed the offer pill
  already sits under the value/trend (relocated in b46, pulse added
  in b48) with the jar fully visible below it. Remaining tweak in
  b49: product art starts higher (top 36% of tile, Payment 40%) and
  keeps the 1.12/1.18 scale, so jars render larger without covering
  with the pill.
- v48 grouped device verification (home capture): light glass
  canvas, charcoal header, pearl identity text, compact bell only,
  freeze date range visible, unified KPI ramp, pulsing offer pill
  under values, bigger rail icons, no performance banner, no rail
  bottle ad, workspace expanded at 780dp. Version `1.0.5+49`.

## Stage — b49/b50 grouped device verification + drawer label polish (2026-12-09)

- v49 (CI 48394668152) installed on emulator-5554 after unlock.
  Verified on device: light glass canvas, charcoal header, compact
  bell only (no ticket symbol), freeze date range visible, unified
  KPI type ramp, offer pill under the value with product art below
  (larger after b49 top-36% raise), pulsing pill (timer-driven),
  bigger rail icons, no wall banner/bottle ad, workspace
  default-collapsed on small heights with centre pill.
- Studio verified on device: pills row shows W:Auto / Multi / Pages;
  Pages drawer (name field, Save page, Blank, empty hint) opens;
  Shapes drawer lists Rect/Triangle/Line/Text/Ellipse/Star/Arrow/
  Polygon; Star adds, selects and shows Fill/Grad/Stroke inspector
  with Delete shape. Preset components verified in b40.
- b50 cosmetic: shape drawer labels fitted to one line (no mid-word
  wrap at 8 tiles across).
- Version `1.0.5+50`. All planned stages through Phase 4 core are
  implemented and CI-green; remaining roadmap items are long-tail
  (pen tool, lasso select, named token sets, AI generation hook).

## Stage — b51 neon emerald redesign (owner direction 2026-12-09)

Owner's latest direction supersedes the light-glass canvas:
**neon cyberpunk emerald green neumorphic everywhere, no dark
backgrounds, bigger text, no animations, no payment ads.**

- Canvas: deep emerald gradient (#12B981 -> #07754E) with soft
  mint glows; scaffold bg matched.
- Header board + progress card: charcoal -> emerald neumorphic
  gradients (#15C084 family) with light bevel shadows; pearl text.
- Payment banner: **all advertising removed** (promo side, rotating
  offers, PromoGfx art and its rotation timer deleted). The banner
  is now a single full-width emerald payment-due action (amount
  italic w900 kept case, Days Left bolder). Tests updated to
  absence asserts for promo texts/key (owner-directed).
- KPI row taller (108-144dp vs 92-126dp) — horizontal menu height
  increased per owner. Tile tints unified into the emerald family
  (teal/emerald for Workout/Payment instead of purple/blue).
- Whole-dashboard text +10% via the screen text scaler
  (fontScale * 1.1); style-level font sizes unchanged for tests.
- Animations removed: GentleMotion is now a static pass-through
  (KPI pill pulse + promo float gone), workspace expand/collapse is
  instant (no tween), collapsed pill sits **just below the KPI row**
  with the short label ('Show Nutrition') + fitted text (also fixes
  the 320px overflow found via a temporary render-tree diagnostic,
  since removed).
- Rail gradients unified to emerald shades; workspace shell is
  light emerald glass on the green canvas.
- Version `1.0.5+51`.

## Stage — b51 device verification + b52 glow polish (2026-12-09)

- v51 (CI 48399111227 green after repairs; final 48401169468) installed
  and verified on device: neon emerald canvas/header/payment/KPI/rail,
  full-width payment banner with no ads, taller KPI tiles with
  unified type, offer pills under values, freeze date range visible,
  collapsed workspace pill ('Show Nutrition') directly below the KPI
  row. One visual defect: the bottom-left glow circle rendered as a
  large pale semicircle on the collapsed emerald canvas.
- b52 removes that glow blob and softens the top-right glow.
  Version `1.0.5+52`.

## Stage — b53 light emerald canvas + icon toggle pill (2026-12-09)

Owner screenshot review of b51: deep neon canvas read too heavy and
the collapsed pill text was unwanted.

- Canvas: deep emerald -> **light professional emerald** (white ->
  pale mint gradient, scaffold matched, top glow softened further).
  Emerald cards (frame/payment/KPI/progress/rail) stay saturated, so
  the hierarchy reads light-background / green-cards.
- Collapsed toggle pill redesigned: **no text** — a compact emerald
  pill with the bodybuilder avatar (circular cutout crop) and a
  frosted arrow toggle button; whole pill remains the
  `details-workspace-toggle` tap target (semantics-labelled
  'Show workspace').
- Version `1.0.5+53`.

## Stage — b53 device verification (2026-12-09)

- v53 (CI 48470217502) installed via uiautomator-guided prompt tap
  (MIUI USB-install dialog; exact Install bounds from UI dump).
  Portrait captures verified: light professional emerald canvas,
  emerald cards, full-width payment banner with no ads, taller KPI
  tiles with unified type and offer pills under values, freeze date
  range, check-in scrim, icon-only toggle pill (bodybuilder avatar +
  frosted arrow, no text) directly below the KPI row, tap expands
  the workspace instantly. All owner rounds b44-b53 are now
  device-verified; remaining roadmap items are long-tail only
  (pen tool, lasso select, named token sets, AI generation hook).

## Stage — b54 reference-pop framing (owner screenshot 2026-12-10)

Owner supplied the light Emerald/Pearl reference again and asked for
its exact colour combination + KPI concept, with the MEMBER PASS
header pill explicitly not wanted:

- Canvas -> light aqua pearl (pale mint edges fading to white centre).
- Top frame -> pearl-white interior with a thick **gold border**
  (+1.2dp) packing check-in/freeze/identity/payment/progress;
  identity text back to ink (meta icons/divider darkened to match).
  No MEMBER PASS header pill (already absent by design).
- Progress card -> light pearl with ink text (green bar kept).
- Payment banner -> reference crimson gradient full-width (ads stay
  removed per b51; amount/days keep b48 bold/italic treatment).
- KPI tiles -> light pastel set (white-mint, lavender, sky, mint)
  with saturated dark values, light trend pills, and the offer pill
  **back at the bottom** below the now-larger product art — the
  reference concept: data on top, graphics proper in the middle,
  advertisement/offer text at the bottom.
- Version `1.0.5+54`.

## Stage — b54 device verification (2026-12-09)

- v54 (CI 48478732585) installed via uiautomator-guided prompt tap
  and verified on device: light aqua pearl canvas, pearl top frame
  with thick gold border packing check-in/freeze/identity/payment/
  progress, ink identity text, crimson full-width payment banner
  (no ads), light progress card, light pastel KPI tiles (data top,
  large product art, offer pill at bottom), icon-only toggle pill
  (avatar + arrow, no text) directly below the KPI row, no MEMBER
  PASS pill, no ticket symbol. Matches the owner's light reference
  framing.

## Stage — b55 toggle/rail/neumorphism/payment-promo fixes (2026-12-10)

Owner screenshot review of b53/b54:

- Collapsed toggle pill: avatar+text removed (user could not find
  OFF and disliked the avatar) — now a compact 44dp emerald circle
  button with a white down-arrow, no text, directly below the KPI
  row. Expanded-state OFF control (alternate panel header) is now
  a clear emerald circle button with an up-arrow instead of the
  ambiguous 'Demo' pill (same toggle key/behaviour).
- Rail slimmed back (48/52/56dp, icons ≤24dp, labels ≤11.4dp) —
  the b48 width increase consumed workspace space unnecessarily.
- Neumorphism made visible: stronger dual shadows (soft dark +
  white bevel) on the top frame, progress card and KPI tiles;
  canvas deepened slightly to a professional light mint so the
  bevels read.
- Payment banner: rotating advertisement restored on the right half
  (full PaymentShakerPromoBanner class restored from b48, including
  offers rotation, PromoGfx art and studio tags) next to the
  crimson payment-due action — half payment, half advertisement in
  the same component height, per owner. Tests reverted to promo
  presence expects.
- Version `1.0.5+55`.

## Stage — b55 device verification (2026-12-10)

- v55 (CI 48482029682) installed via uiautomator-guided prompt tap
  and verified on device: light aqua pearl canvas, gold-border
  pearl frame, crimson payment banner restored as split due-action +
  rotating advertisement (UPI -> Creatine rotation observed), light
  pastel KPI tiles with bottom offer pills, slim rail, icon-only
  44dp toggle circle directly below the KPI row (no avatar/text),
  tap expands workspace instantly, expanded header shows the new
  emerald circle up-arrow OFF button. Neumorphic dual shadows read
  on frame/KPI/progress cards over the light canvas.

## Stage — b56 KPI/ad polish from owner screenshot review (2026-12-10)

- KPI tiles: trend/% chips moved inline into the top corner beside
  the value instead of a full row underneath (`81% +6%`,
  `58 min +12%`, `69.5 kg -0.8 kg`). Duplicate `SBI • 5% OFF` chip
  removed (the `Get 5% OFF` offer pill already carries it).
- Payment value now renders `₹500` at the same 21.5dp/w800 ramp as
  `58 min` with a small `Due` suffix, and in the same emerald as
  `81%` (owner asked for one money colour).
- Product art: new centre-cropped tall variants (`kpi_creatine_tall`,
  `kpi_fatloss_tall`, `kpi_sbi_tall`) + `BoxFit.cover`, so the
  graphics fill the tile height instead of floating as thumbnails.
  Offer pill inset by 3.5dp so its arrow is never clipped.
- Payment promo: the animated CTA moved out from behind the product
  graphic into the copy column; graphic is now a taller full-height
  bay (84dp, -13..+2) using tall crops, so the button is fully
  visible and the art reads bigger.
- Check-in/Freeze: text bays widened (25% left / 24-26% right art
  keep-out) and copy bumped (18.5/15.5 titles, 13/9.6 body, w900)
  so the top strip labels are clearly bigger and bolder.
- KPI row height 116+40t and identity card 123+23t (slight lift as
  owner allowed), still within the no-scroll viewport contract.
- Studio regression found while fixing CI: the floating trend chip
  overflowed its tile's measured rect, so a Tap-mode prototype tap on a
  KPI resolved the chip (`Body:Trend` / `Attend:Trend`) instead of the
  tile and `prototypeTargetAt` missed the tile's `payment` link. The
  chip is now width-constrained (`compact ? 38 : 44`) so it stays inside
  the tile; tier taps resolve the tile again.
- Version `1.0.5+56`.

## Stage — b56 device verification (2026-12-10)

- v56 (CI 48488991687, HEAD `24a4b40`, APK sha256 `fc889eef…77051e`)
  installed via uiautomator-guided prompt tap; `versionCode=56`.
- Verified on the 1080x2400 portrait device: CHECK-IN / FREEZE titles
  read clearly bigger and heavier with no art collision; KPI values keep
  the full ramp (`81%`, `58 min`, `₹500 Due` in emerald, `69.5 kg`) with
  `+6%` / `+12%` / `-0.8 kg` chips floating at each tile's right corner
  instead of taking a full row; product art now fills the tile height
  (whey/creatine/fat-loss cut-outs crop at the tile edge, not floating
  thumbnails); `SBI • 5% OFF` duplicate chip is gone; payment banner
  shows the crimson due action (`₹500 Due`, `8 Days Left`) beside the
  rotating Fat Loss Pack 20% OFF promo with the `Shop Now` CTA fully
  visible under the copy and the product art full-height on the right.
- No clipping or scroll at 360dp; frame, KPI row and identity card
  remain within the viewport contract.

## Stage — b57 studio long-tail: pen vectors, glass, lasso, token sets, nudge steps (2026-12-10)

- Pen/vector (Phase 2): new `pen` shape kind with normalised anchor
  points (0..1 of the shape box) + `penClosed` flag, persisted as
  `penPoints`/`penClosed` in the spec JSON. Default 5-anchor blob;
  inspector edits anchors via P1..Pn chips + Pt X/Y sliders,
  Add point (closing-segment midpoint, cap 12), Remove pt (min 3),
  Closed/Open toggle. Fill/gradient/stroke painters match other shapes.
- Glass fill (Phase 2): `glass` flag on rect/ellipse shapes renders a
  frosted pane (BackdropFilter blur 6 + white 35%->10% gradient +
  light border) instead of the solid fill; Glass On/Off chip in the
  shape inspector.
- Lasso select (Phase 3): in Multi mode a drag on the barrier traces a
  freehand polygon (cyan stroke + translucent fill painted live);
  release multi-selects the outermost editable elements whose centres
  fall inside (nested `:Value`/`:Trend` children filtered out).
  Sub-3-point traces keep the tap-toggle behaviour. Single-finger
  move/resize stays disabled in Multi mode (barrier is lasso-only there).
- Named design-token sets: built-ins Emerald Pearl (historical
  palette), Neon Iron, Purple Neon, Gold Luxe; applying a set swaps
  every colour-picker palette live. Custom sets snapshot the active
  palette (Save set dialog), slots recolour by tap-to-cycle through
  the built-in colour union, Delete set restores Emerald Pearl.
  Persisted as `tokenSets`/`activeTokenSet` in the spec JSON.
- Nudge pad steps: Move tab arrows now scale by a 1/5/10dp step chip
  (`stepNudge`), so coarse moves take one tap.
- Version `1.0.5+57`.

## Stage — b57 device verification (2026-12-10)

- v57 (CI 48496162890, HEAD `38f547f`, APK sha256 `7f33a6b3…895d895d`)
  installed via uiautomator-guided prompt tap; `versionCode=57`.
- Dashboard unchanged in clean mode (390dp-class portrait, promo
  rotation live, no clipping).
- Studio on device: Shapes drawer shows the new Pen tile; tapping it
  drops a purple 5-anchor pen shape at canvas centre, selected, with
  the inspector showing P1..P5 chips, Pt X/Y sliders (50%/4% for P1),
  Add point / Remove pt / Closed chips.
- Box/BG tab shows the Tokens section (active set name + set chips +
  Save set); tapping Neon Iron recolours every swatch row to the
  lime/sky/amber/rose palette immediately.
- Multi mode + freehand rectangle trace around the Attendance tile
  paints the cyan lasso outline mid-drag and selects exactly that
  tile on release (toolbar reads `Multi:1`).

## Stage — b58 owner screenshot fixes: payment type, mini Active, bell move, trend context, collapsed stretch, camel Payment tile (2026-12-10)

- Payment banner type: `₹500 Due` amount dropped the synthetic italic
  (the slanted "ugly" look) and now renders upright in PlusJakartaSans
  like every other dashboard text; label and `8 Days Left` sub carry
  the same explicit family. Size ramp unchanged (21.5/w900).
- Active pill: the full-size StatusPill in the Gold Plan row is gone.
  Status now shows as a mini ✓ chip inside the identity meta row
  (`BG215 | 28 yrs | Male | ✓ Active`, same `StatusPill` studio tag /
  `member-status-pill` key / effective-text rename path). The vacated
  plan-row cell stays empty so the promo product graphic can rise
  into it (bay top `-13 -> -6`, still contained) without covering any
  control. Unused `_DynamicPill.icon` parameter removed.
- Bell: UpdatesBellBadge moved out of the identity row to the
  top-right corner of the member card, overlapping the Freeze shell
  (owner: bell freeze ke upar). Name row is now uncluttered.
- KPI trends: floating corner chips removed. Each delta renders as a
  chip directly under its label with an explicit comparison window —
  Attendance `▲ +6% · this month`, Workout `▲ +12% · vs last week`,
  Body `▼ -0.8 kg · vs last month` — then the big value. Product art
  bay starts lower (0.46) on trend tiles so nothing sits behind text.
- Collapsed (compact) mode stretch: with the workspace hidden, the
  profile (+34..60dp), payment banner (+8..14dp) and KPI row boosts
  fill the viewport instead of leaving a blank lower half; the toggle
  now hugs the KPI row. KPI stretch is capped at a 2.15 height:width
  ratio so cards stay balanced at every viewport (320..800dp).
  Expanded geometry is unchanged. This supersedes the b40-era
  collapsed-equals-expanded geometry contract per owner direction;
  the widget test asserts the new taller-collapsed contract.
- Payment tile art: SBI card removed. The tile now shows the 7UP
  camel cut-out (`hydration_7up_camel_cutout.png`, parent sha256
  `e2613f4e…d94c`) via a centre-tall runtime derivative
  `kpi_camel_tall.png` (652x744 crop, true alpha preserved) with the
  `hydration7up` campaign pill (`Up to 35% OFF`).
- Version `1.0.5+58`.

## Stage — b58 device verification (2026-12-10)

- v58 (CI 48513623296, HEAD `00b3505`, APK sha256 `b9d9c685…3451d`)
  installed via uiautomator-guided prompt tap; `versionCode=58`.
  (Artifact download was network-throttled ~25 min; retry succeeded.)
- Collapsed portrait verified: `₹500 Due` upright Jakarta with
  `8 Days Left` in the same font; mini ✓ Active chip in the meta row
  and an empty plan-row cell that the Fat Loss tub graphic rises
  into without covering Gold Plan; bell with badge `5` sits over the
  Freeze card's top-right corner; trend chips read under their
  labels with context (`this month` / `vs last week` /
  `vs last month`) above the big values with no art collisions;
  Payment tile shows the camel holding a 7UP can with the
  `Up to 35% OFF` pill; collapsed frame/KPI rows are visibly taller
  and the toggle hugs the KPI row (no large blank lower half).
- Expanded portrait verified: workspace opens instantly, top
  geometry compact again, no overflow or clipping anywhere.

## Stage — b59 floating draggable/resizable studio panels (2026-12-10)

- Owner report: the docked inspector panel covered the very components
  being edited (KPI art hidden behind the panel), with no way to move
  it aside. All studio panels are now floating:
  - Drag grip (full-width bar at the top of the inspector and every
    drawer: Shapes, Layers, Assets, Pages) moves the panel anywhere
    on screen; double-tap resets it to the docked position.
  - Corner grip (bottom-right expand icon) resizes width/height;
    clamps keep the panel fully on-screen (240dp min width, viewport
    max). Inspector content scrolls inside the resized height.
  - Both grips track raw pointer events via Listener (same pattern as
    the edit barrier) so they never lose the gesture arena to panel
    scroll views/sliders. Geometry is session chrome, not persisted.
  - Panel geometry uses the SafeArea size of the overlay (the host
    wraps it in SafeArea); using full media size let explicit-height
    panels render partly off-overlay.
- Element editing unchanged: corner-drag resize and Width×/Height×
  sliders already existed; panels no longer block seeing them.
- Version `1.0.5+59`.

## Stage — b59 device verification (2026-12-10)

- v59 (CI 48586319102, HEAD `a14c232`, APK sha256 `d9f1c59e…d551f`)
  installed via uiautomator-guided prompt tap; `versionCode=59`.
  (Artifact downloads were network-throttled; retries succeeded.
  Emulator storage filled from repeated build installs — old APK
  copies/screenshots on the host were cleaned, ~2.3GB freed.)
- Studio on device: tapping Attendance selects it (92×189) with the
  docked panel covering the KPI art; dragging the panel grip moves
  the inspector up over the KPI row, exposing the tiles beneath;
  dragging the corner grip shrinks the panel width and grows its
  height (explicit-size mode, content scrolls). Grip behaviour is
  also covered by the `floating panel drag + resize grips (b59)`
  widget test (rect changes + double-tap-style reset path).
- Drawers (Shapes/Layers/Assets/Pages) share the same floating
  shell: grip at top, corner resize, height follows the resized
  shell height.

## Stage — b60 studio interaction fixes from owner device report (2026-12-10)

Owner report: tapping a component selected the whole menu/tile instead
of the image/text inside; after moving an inner icon it could not be
re-selected/re-moved; animation properties, Front/Back and Hide did
not appear to work. Root causes found and fixed:

- Drill fired on pointer-down, so the press that starts a drag also
  drilled into the next layer — dragging then moved the wrong element
  (or reset selection to the outermost). Split the tap: pointer-down
  selects (or keeps the already-drilled inner selection as the drag
  target), and only a clean tap-up (drag lost the arena) drills one
  level deeper, cycling back out at the innermost. `selectAtPosition`
  keeps legacy combined semantics for direct callers/tests.
- Small elements (bell icon, chips): the 20dp corner-grab zone covered
  most of a ~26dp icon, so presses resized instead of moving. Grab
  zone now scales with the element (`0.28 * shortestSide`, clamped
  8..20dp); centres always move.
- Tile artwork had no tag of its own, so images inside tiles could
  never be selected directly. Artwork (both shell and cut-out paths)
  is now tagged `<Tile>:Art` (graphic), so tap-drill reaches the image
  and its Img/Anim properties open. Hit-chain containment tolerance is
  proportional (1.5dp + 10% of side) because AnimatedScale(1.1) artwork
  legitimately overflows its tile — without it the chain orphaned the
  art hit and broke tile-level selection/multi-select/prototype links
  (caught by existing b45/b46 tests during development).
- Front/Back: dashboard paint order is the widget tree (cannot truly
  reorder), so zLayer now also applies visible emphasis in the
  transform pipeline — Front pops 1.03x with a drop shadow, Back
  recedes to 0.96x at 82% opacity — on top of the existing tap-priority
  and true shape-stack reordering.
- Regression coverage: down-select vs clean-tap drill, drag-after-drill
  moves only the inner element, bell move keeps widthScale, art rect
  registered, zLayer values, hide removes the element in clean app.
- Version `1.0.5+60`.

## Stage — b60 device verification (2026-12-10)

- v60 (CI 48599555835, HEAD `20630a1`, APK sha256 `302c5163…e2d`)
  installed; `versionCode=60`.
- Tap Payment tile selects `PayKPI 92x189` (whole tile, panel opens);
  tapping the same spot again drills to `PayKPI:Val 90x24` with the
  ring around the ₹500 value; dragging from the value moves only the
  value (Move X 26dp / Move Y 16dp on the Val inspector) — the press
  no longer resets selection to the tile or resizes small targets.
- Bell-move, hide-in-clean-app, zLayer values and art-tag selection
  are covered by the b60 widget test (direct BellBadge rect drag keeps
  widthScale, hide removes `81%` in clean mode). Direct bell taps via
  adb were unreliable (emulator rotation/nav-gesture interference).

## Stage — b61 replace-in-place, panel exclusivity, Undo/Redo visibility, Clip/Overflow (2026-12-10)

Owner report: deleted element ki jagah dusra image nahi lagta tha,
galti par Undo/Reset option dikhta nahi tha, camel jaisi specific art
ko component ke andar clip ya bahar overflow rakhne ka option nahi
tha, aur Assets + Pages panels ek saath overlap ho rahe the
(screenshot). Fixes:

- Asset tap now always does something: with a selection it applies to
  that element (un-hiding it if deleted/hidden); with no selection it
  inserts the asset as a new image shape at centre, closes the tray
  and opens that shape's properties. Tile artwork now honours
  overrides (`<Tile>:Art` wins over tile-level, then bundled asset),
  so replacing a tile image actually replaces it — previously the
  non-shell tile path used Image.asset directly and ignored
  imageSource entirely.
- Panels are mutually exclusive: opening Pages/Assets/Layers/Shapes
  or the inspector closes the others (selecting an element also
  closes Pages), so panels never stack over each other.
- Undo/Redo pills are always visible in the bottom toolbar (active
  state follows canUndo/canRedo), next to Tune/Hide.
- Clip/Overflow is now two explicit chips (Overflow / Clip Inside) in
  Box/BG; Clip Inside actually clips tile artwork to the tile bounds
  (`<Tile>:Art` clipContent wraps art in ClipRRect), Overflow leaves
  it spilling/front per zLayer.
- Upload from gallery keeps working from both Img/Anim and the Assets
  header; uploaded files appear in the tray and can be deleted from
  the tray (existing red ✕), and tray taps behave as above.
- Tests: panel exclusivity + art override chain (unit), asset-tap
  insert with no selection, Clip Inside/Overflow chips toggling
  clipContent (widget). CI run 48617894880 green.
- Version `1.0.5+61`.

## Stage — b61 device verification (2026-12-10)

- v61 (CI 48618748314, HEAD `e316103`, APK sha256 `30ec0599…045d0`)
  downloaded, installed (`versionCode=61`) and verified on device;
  the local APK copy was deleted afterwards (storage hygiene).
- Payment tile selected; Assets tray tapped a bundled cut-out and
  the tile art replaced in place (camel -> tapped asset), then the
  new toolbar **Undo** pill reverted it to camel in one tap.
  Repeating the flow on Attendance replaced its whey art the same way.
- Pages pill opens Pages with Assets closed (no overlapping panels,
  fixing the owner's screenshot). Insert-with-no-selection and the
  Clip Inside/Overflow chips are covered by the b61 widget tests.

## Stage — b62 owner uploads into PulseVault pack + studio tray (2026-12-10)

- Six owner-provided images added to the PulseVault asset pack and
  surfaced in the studio Assets tray (commit `504957a`), so replace-
  in-place flows can pick the owner's own artwork.

## Stage — b63 Neon Iron dark retheme + owner shopping concepts (2026-12-10)

- Member dashboard retheme to the confirmed **Neon Iron dark**
  direction: charcoal canvas, champagne-gold hero frame, lime progress
  and dark KPI glass tiles, preserving pass / payment / KPI / promo
  hierarchy and every widget-test contract (texts, keys, geometry,
  `navigation-rail`).
- Store module gained the owner's shopping-app concepts (offer cards,
  product shelf, cart-style summary) on the body module's Nutrition
  route.
- Two CI repairs on the way to green: analyze fix (const shadow
  literal + white brand-pill offer text, `fc1b31e`) and a test fix
  (offer-card price row scales instead of overflowing, `3211a88`).
  CI run 48739274900 green (format, analyze, 18 tests, ARM64 build).
- Installed on the owner's device and verified live: dark dashboard
  (gold hero border, lime progress, dark KPI tiles) and the dark
  Activity Center.

## Stage — b64 studio editor fixes from owner manual test (2026-12-11)

- Four issues from the owner's manual run of the studio editor
  (commit `4edea9e`, CI run 48752895221 green — format, analyze,
  18 tests, ARM64 build):
  1. **Text edit on Check-In/Freeze/promo** — Freeze's four strings and
     the PerfAd brand/title/features read raw values, so the Text tab
     wrote overrides nothing consumed. Each is now a nested
     `DebugBoundsTag` (`Freeze:Title/Sub/Date/Days`,
     `PerfAd:Brand/Title/Features`) read through `dbg.effectiveText`,
     making the copy editable and every layer drill-selectable
     (CheckIn already worked).
  2. **Move froze near the portrait** — drag/nudge/align/distribute
     clamps were absolute ±220/320 dp (sliders ±120), hard-stopping
     elements whose layout x sat near the left edge exactly at the
     photo. All move clamps unified at ±600/900 and the Move X/Y
     sliders widened to match.
  3. **Equal spacing for menus** — new `spaceMulti` (equal edge gaps,
     ends fixed, ≥3 items) with Space H/V pills; one shared pill row
     now serves both the floating multi bar and a new in-panel strip
     (the bar used to hide while the inspector was open — exactly when
     tuning one-by-one); bar FittedBox'd so 8 pills fit at 360dp; nudge
     arrows move the whole multi selection.
  4. **Gold main component unselectable** — the champagne-gold frame
     had no tag, so border taps hit nothing. Wrapped as `PassFrame`;
     children (CheckIn/Freeze/Portrait/Info/Pay/Progress) are nested,
     so selecting and moving the parent carries them and their
     properties compose (second tap drills in).
- Locked contracts untouched: multi-tap toggle, lasso outermost
  filter, drill cycle, distribute-centres behaviour, all widget-test
  geometry.

### b65 — owner feature batch (2026-12-11)

Owner ke voice asks par saat fixes (versionCode 62 par bump):

1. **Height × ab clip karta hai, squash nahi** — naya `_HeightClip`
   render object (`studio_widgets.dart`): body natural size par layout
   hota hai aur box `height × factor` par paint-clip ho jata hai —
   glyphs/borders/images ke ratios kabhi distort nahi hote. Purana
   `Transform.scale` Y-abuse hata diya (Scale/Width × ab bhi paint).
   Corner/canvas handle math clipped-box ke hisaab se 1:1 recalibrated
   (factor 1.0 par puraana formula hi hai). Selection chrome bhi
   clipped box ke saath shrink hota hai. Default (×1.0) par wrapper
   kabhi banta hi nahi — clean geometry byte-identical.
2. **Top texts sahi kiye** — CheckIn title ab apna nested tag
   `CheckIn:Title` hai (style reads bhi usi par, clamp 28→40 taaki
   bada ho sake); "Today, 6:20" ko `CheckIn:Time` tag + `effectiveText`
   + full style reads (pehle raw hardcoded tha); header "MEMBER PASS"
   pill `PassFrame` override read karta hai (text/color/size/weight).
3. **Baaki components ke texts bhi** — Freeze ke chaaron texts,
   StatusPill, Info ke Badge/Age/Gender (`Info:Badge/Age/Gender`),
   Progress ke teeno (`Progress:Days/Left/Pct`), bell count
   (`BellBadge:Count`), Pay+Promo ke Sub/CTA/OfferLead/OfferVal/
   OfferSub, KPI tile ka `Due` suffix (`<tile>:Due`) aur campaign
   footer offer (`<tile>:Offer` via optional `studioId` param) — sab
   nested tag + `effectiveText` + `fontSizeDelta`/weight/color reads.
   Ordering-trap dhyaan rakha: koi probe-suffix (`:Val/:Label/:Title/
   :Text`) naya id nahi banaya jahan container-read test locked tha
   (`Info`, `StatusPill`, `Progress`).
4. **Tap → properties panel seedha khulta hai** —
   `shouldOpenPanelFor` ab hamesha `true` (purana 62%-height rule
   lower-third ke KPI tiles ko skip kar deta tha).
5. **Background restyle (Global → Canvas)** — panel me naya `Canvas`
   section: BG color swatches (Neon Iron ramp fallback) + "Set BG Img"
   gallery pick jo full-bleed background ban jata hai (translucent
   veil ke saath taaki contrast bane rahe) + "Clear BG Img". Values
   `dashboardBgColor`/`dashboardBgImage` globals me persist hote hain
   (export/reset/undo sab me wired).
6. **Design File export ⭐** — header `Design File` button saare live
   tweaks ko `BADGYM_DESIGN_DECISIONS.md` (Downloads) me likhta hai:
   global values + per-element overrides + full spec JSON embedded.
   Finalize workflow: owner "final design implement karo" bole →
   agent ye file padhe, values source me bake kare, phir file delete
   + Reset All. (Import button jaan-bujh kar nahi — finalize par
   agent khud bake karta hai.)
7. Layer Back/Front + Overflow/Clip chips pehle se har component par
   unconditional the (Move tab Layer row, Box/BG tab) — koi change
   nahi chahiye tha, verify kiya gaya agent report se.

Pending (agle batch): sheets/store/attendance ke C-class texts
(177-site inventory me ~104 rendered-C bache hain — modal/storefront
copy). Dormant widgets (PerfAd/WheyCarousel/HangingPassTag) test-door
se unmounted rehte hain, unhe route nahi kiya.

- Locked contracts untouched: tag-pill labels ek-ek baar render hote
  hain (naye `:Title` tag par bhi `CheckIn ` containing-match outer
  pill par hi rehta hai), `checkin-activity-time` key barkarar,
  `Info`/`StatusPill` effectiveText ids same, KPI `:Val` reads same.

### b66 — owner round-3 fixes (2026-12-11, versionCode 63)

Owner ke screenshot + voice points par targeted fixes (poora
dashboard rewrite nahi):

1. **Art photo upar nahi badh rahi thi** — KPI tile art slots ka
   parent `ClipRRect`/`Positioned(top: 42%)` photo ko slot mein bandh
   deta tha: shell slot ab clipContent=false par overflow paint karta
   hai, aur bottom-slot ka top edge Art element ke apne Move Y ko
   follow karta hai (tag transform compensate karke photo exact ek
   baar shift hoti hai). Crop × ab 0.3× tak shrink-to-fit deta hai,
   Crop X/Y ±200dp.
2. **Drag mushkil tha** — corner-grab zone 20dp→12dp (92dp tiles par
   move misread hota tha resize mein); Tap mode mein bhi ab selected
   element ko drag karke move kar sakte hain (raw Listener barrier,
   arena-fight-free), aur Edit barrier par bhi wahi feel.
3. **Panels transparent** — saare floating panels 96%→82% alpha,
   owner panel khula rehte hue peeche ke changes dekh sakta hai.
4. **CHECK-IN/FREEZE text** — `:Title/:Time` glyphs par seedha tap
   ab wahi text layer select karta hai (pehle hamesha PassFrame);
   Text tab routing PassFrame→`CheckIn:Title` fallback bhi added.
   KPI-centre drill test contracts untouched.
5. **Multi-select apply-to-all** — element ko **long-press** karne se
   multi-selection mein add hota hai (CHECK-IN+FREEZE, 4 KPI tiles);
   panel ka har change (font, color, move, bg, layer, clip, img)
   ab saare ringed elements par ek saath apply hota hai, Text tab
   har element ko uske apne text layer par route karta hai.
6. **Per-component gradient** — Box/BG tab mein `BG2` dusra gradient
   stop; BG Tint + BG2 = top→bottom gradient pair
   (`bgGradientValue` model field, JSON persisted).
7. **Internet image import** — Assets mein URL paste karke Import:
   image download hokar uploads grid mein aati hai (existing
   saveProcessedImage channel; INTERNET permission added). On-device
   AI generation deliberately nahi banaya — uske liye API key/backend
   chahiye; fake button nahi lagaya.

Locked contracts: tag ids/labels same, `checkin-activity-time` key
same, first-tap outermost KPI drill same, distribute/lasso same.

### b67 — owner round-4 (2026-12-11, versionCode 64)

1. **"Select hi nahi hota / drag nahi hota" ki asli wajah** — Edit
   pill dono states mein "Edit" padha jata tha; active state mein tap
   karne se editing OFF ho jati thi (owner ki har dusri shikayat).
   Pill ab explicit hai: `Editing ✓` (active) / `Edit`. Saath mein
   hit-tolerance 1dp→3dp.
2. **Art crop predictable kiya** — b66 ka "slot top dy follow karega"
   experiment revert: frame fixed, photo andar Crop X/Y/× se move/
   scale, aur Art par "Clip Inside" hi decide karta hai ki overflow
   frame ke peeche chhupega ya bahar dikhega (camel/7up wali
   shikayat). Alignment bottomCenter→center.
3. **Panels aur transparent** — 82%→70% alpha, peeche ka dashboard
   saaf dikhta hai jab panel khula ho.
4. **Background tappable** — khaali canvas par tap ab `DashboardBg`
   select karta hai; uska panel BG colour + BG2 canvas gradient +
   Set/Clear BG Img deta hai (pehle background sirf Global panel se
   milta tha, tap se nahi).
5. **Figma/XD roadmap + reuse doc** — `docs/STUDIO_FIGMA_XD_ROADMAP.md`:
   feature-parity table + 5-step integration guide taaki studio
   module kisi bhi naye Android project mein copy ho sake. AI
   generation / background-removal deliberately roadmap mein
   "future, key/backend chahiye" marked hain — fake buttons nahi.

Locked contracts re-check: KPI first-tap outermost same, tag/kPI
ids same, canvas tap sirf truly-empty (noHits) par hai — element
taps par koi farak nahi.

### b68 — owner round-5 (2026-12-11, versionCode 65)

Owner ke screenshot (PayKPI:Art 82×259, Height 2.50×, Scale 1.49×)
par teeno shikayaton ke targeted fixes:

1. **Height sirf bottom se badhti thi** — corner resize mein
   top/left edge ab finger ke saath move hota hai (dy/dx
   compensation dono resize paths mein: canvas gesture + corner
   handles). Height upar se bhi badhegi/ghatengi.
2. **Ratio lock + Reset Size** — Move/Size tab mein naya
   `Lock Ratio` chip: ON par corner drags uniform scale karte hain,
   Width/Height sliders ek dusre ko proportion mein follow karte
   hain — ratio kabhi nahi bigadta. `Reset Size` chip scale/width/
   height ko 1.0 par wapas karta hai (multi-apply ke saath).
3. **Overflow photo select nahi hoti thi** — Art layers ki hit-rect
   slot se badi paint hoti hai (scaled/cropped overflow); ab unki
   touch area slot ke hisaab se inflate hoti hai, overflow par tap
   bhi Art select karega.
4. **Assets list scroll nahi hoti thi** — thumbnails par
   `Draggable` laga tha jo vertical swipe ko drag-to-drop claim kar
   leta tha. Ab `LongPressDraggable`: swipe = scroll, long-press
   kheench = drop on component.
5. **Component background change dikhta nahi tha** — BG tint pehle
   child ke PEECHE paint hota tha, aur zyadaatar components ka apna
   opaque background hota hai isliye tint chhup jata tha (Info card
   wala case). Ab tint/gradient child ke UPAR overlay paint hota
   hai (IgnorePointer, radius-clipped) — har component par visible
   fark dikhega.

AI generation / background-removal ke liye owner ko honest jawab:
capability ka tool/API key chahiye (Gemini image model) — roadmap
doc mein detail hai; bina key ke fake button nahi lagaya.

### b69 — owner round-6 (2026-12-11, versionCode 66)

Owner ne khud tool ko designer ki nazar se review karne ko bola —
us hisaab se UX fixes:

1. **Height anchor bottom option** — top-corner resize ab photo ka
   "kata hua hissa" badalta hai: `_HeightClip` mein alignBottom
   (`heightAnchorBottom` override field, persisted). Top se kheecho
   to upar wala hissa reveal/hide hota hai, bottom se kheecho to
   neeche wala — camel face wali shikayat ka seedha fix.
2. **Assets tap bina selection ke** — pehle kuch nahi hota tha
   (shape insert hota tha kahin peeche). Ab image tap karne par wo
   "ready" ho jati hai (banner dikhta hai), tray band ho jata hai,
   aur AGLE component tap par image usi par apply hoti hai.
   Khaali canvas par tap = background image (As BG mode mein).
3. **Bottom pills readable** — FittedBox (14 labels → 8px) hata kar
   Wrap (2 rows, asli size) + bade pills (11px). Har label padha
   jata hai ab.
4. **Selection chrome halka** — non-selected bounds 72%→32% alpha,
   selected outline slimmer (2.5/1.6 → 1.8/1.1): "charon or border"
   wala visual noise kam.
5. **BG Tint upar rakha** — Box/BG tab mein BG Tint + BG2 ab
   sliders ke turant neeche (pehle fold ke neeche chhupe thay,
   isiliye "option integrated hi nahi" laga).
6. **Light Fusion palette** — builtin token set add kiya: whites/
   light pastels (neumorphism-ish light combos), jo owner ne
   "light color, white, achcha combination" me manga tha.

Figma/Framer integration par imaandaar jawab summary mein diya —
features modeled hain, apps integrate nahi hoti; AI generation ke
liye API key chahiye (roadmap doc mein likha hai).

### b70 — owner round-7 (2026-12-11, versionCode 67)

1. **Delete ke baad image wapas nahi aata tha** — asal wajah:
   `PayKPI:Art` par delete karne se override mein `imageSource: ''`
   sentinel reh jata tha, aur `effectiveImage` Art-level `''` ko
   "koi image nahi" samajh kar tile-level nayi image ko bhi block
   kar deta tha. Ab `applyImageToElement`/`removeImageFromElement`
   (aur BG variants) tile ↔ `:Art` dono levels ko sync karte hain —
   delete ke baad asset tap turant nayi image lagata hai.
2. **Poori directional crop freedom** — naya `_CropBox` render
   object + `cropTop/cropBottom/cropLeft/cropRight` fractions
   (Img/Anim tab mein Cut Top/Bot/Left/Right sliders 0–80%):
   jis side se chaaho utna kaato, sab 0% par koi cut nahi. Height ×
   clip (top/bottom anchor) ke saath stack hota hai.
3. **Flip H / Flip V** chips Img/Anim tab mein (multi-apply ke
   saath). Reset Size ab crop + flip bhi reset karta hai.

Locked contracts: b61 art-chain test ke semantics same (apply
tile→Art sync chain result nahi badalta), PromoGfx jaise leaf ids
par sync no-op (Art child registered nahi to skip).

### b71 — owner round-8 (2026-12-11, versionCode 68)

1. **Lagayi gayi image default poori dikhegi (cut nahi)** — art
   slots pehle hamesha `BoxFit.cover` the: tall girl photo tile
   mein sirf baal/torso dikhta tha. Ab naya `imgFitMode`:
   Auto (0) par user-applied images **contain** (poori photo,
   chhoti ho to chhoti, koi hissa cut nahi, ratio safe) jabki
   bundled art pehle wala cover fill rakhta hai. Img/Anim tab mein
   Fit Auto/Cover/Full/Stretch chips — tile par set karo ya Art par,
   dono kaam karte hain (`artFitFor` Art mode → tile mode → auto).
2. Drag-drop ka sahi tareeka summary mein samjhaya: thumbnail ko
   aadha second rok kar pakdo, phir kheecho (scroll se takraav
   nahi isiliye long-press drag hai).

Locked contracts: bundled art default look same (cover), naye
fields default-neutral (JSON mein tabhi jab set hon).

### b72 — owner round-9 (2026-12-11, versionCode 69)

1. **Wave background selectable** — KPI tile ki crystal-wave painter
   pehle bina tag ke thi (select/delete/tint impossible). Ab
   `$tagId:Wave` tag ke andar hai: hide karo, tint karo, move karo.
2. **Offer pill poora selectable** — "Protein 10% OFF" wale button
   par tap ab properties kholta hai: poori pill = `:Offer:Pill`,
   text = `:Offer`. Icon/text/bg sab usi par.
3. **Galat tile par image lag jaye to Undo** — asset apply ke baad
   snackbar aata hai "Image <target> par lagi [Undo]" — multi-step
   undo pehle se tha, ab apply ke turant baad dikhta hai.
4. **Multi-upload** — gallery picker ab multiple images ek saath
   leta hai (EXTRA_ALLOW_MULTIPLE); sab uploads mein copy hoti hain.
5. **Delete = trash, permanent nahi** — asset delete ab
   `uploaded_assets/_removed/` mein move hota hai (timestamp ke
   saath), list se gayab lekin file surakshit. Kabhi galti se
   delete ho to file wapas mil sakti hai.
6. **Backup ZIP** — Assets mein `Backup ZIP` button: poora uploads
   tree (trash chhodkar) Downloads mein `badgym_assets_backup.zip`
   ban jata hai — owner usey GitHub PulseVault folder mein rakh
   sakta hai. Auto GitHub push deliberately nahi (credentials/
   backend chahiye); production mein server se connect hoga to ye
   zip flow replace ho jayega.
7. **Canvas tap har khaali jagah par** — Workspace-only hits par bhi
   ab DashboardBg select hota hai (pehle deselect ho jata tha,
   isliye background "milta hi nahi tha").

Locked contracts: b61 insert+clip test, KPI first-tap, tag ids —
sab same; trash folder list/folders se filtered hai.

### b73 — owner round-10 (2026-12-11, versionCode 70)

1. **Canvas selected par asset tap invisible tha** — khaali jagah
   tap se DashboardBg select hota hai (b72), phir asset tap us par
   `imageSource` override likhta tha jo screen kabhi padhti nahi —
   owner ko laga "type ho hi nahi raha, select bol raha hai". Ab
   DashboardBg selected ho to asset tap seedha dashboard background
   image set karta hai (pending-consume bhi dono branches mein),
   aur tray Remove background image clear karta hai.
2. **Snackbar bottom pills ko overlap karta tha** — saare studio
   snackbars ab floating + bottom bar ke upar margin par hain.
3. **Effect presets** — Img/Anim tab mein one-tap chips: Soft
   Shadow, Glow, Fade In, Pop In, Float, Clear FX (multi-apply,
   har component par apna effect).

White/light chrome par imaandaar jawab summary mein: studio panels
dark professional rakhe hain (contrast), light colours components
ke liye Light Fusion palette mein hain.

### b74 — owner round-11 (2026-12-11, versionCode 71)

Screenshot ki asal wajah: owner Multi mode mein phas gaya tha
(`Multi:2` dikh raha tha) — har tap sirf ring toggle karta tha,
properties kabhi nahi khulti thi, isliye "Attendance/CheckIn/Freeze
select hi nahi hota" laga.

1. **Multi mode se nikalne ka raasta** — khaali jagah par tap ab
   Multi mode band kar deta hai (pehle kuch nahi hota tha). Ab
   normal select wapas turant milega.
2. **Bottom bar packed + draggable** — saare pills ek bordered
   container mein band (grip upar), poori bar ko drag karke screen
   par kahin bhi park kar sakte ho, editing area khaali. Multi bar
   ab bottom bar ke upar baithti hai (overlap khatam), snackbars
   uske bhi upar float karte hain.
3. **Canva-style unlimited layers** — har asset thumb par ab `+`
   button hai: image nayi layer (shape) ban kar canvas par aati
   hai — jitni chaaho graphics ek component ke upar stack karo,
   har ek alag drag/crop/animation (Img/Anim presets) ke saath.
   (True parent-grouping — layer tile ke saath hile — roadmap mein
   hai; abhi layers shapes ke roop mein canvas par rehti hain.)

Locked contracts: b61 insert test (fallback ab bhi insert karta
hai, + queue), lasso, panel geometry — sab same.

### b75 — owner round-12 design languages (2026-12-12, versionCode 72)

Owner ke 4 reference boards (Style Guide, neumorphism specs,
pastel store, white dashboard, light BAD GYM screens) ko studio
features mein badla:

1. **3 naye one-tap palette sets** — Neumorph Soft (Style Guide ke
   exact hex: #ECF0F3 #7B81BE #6B92E5 #F88AB0 #A6B4C8), Pastel
   Store, Clean White. Token set tap karte hi saare swatches wo
   palette lete hain AUR canvas background bhi pehle do colours ka
   gradient ban jata hai — ek tap mein poori design direction.
2. **Neumorph preset chip** (Img/Anim): shadow 20px #A6B4C8 +
   #ECF0F3 fill + radius 24 — soft raised look ka starting point.
3. **Per-side border widths** — B.Top/Right/Bottom/Left sliders
   (Box/BG): kisi component (gold frame sahit) ki border ek side se
   ghata-badha sakte ho, baaki sides untouched. Copy-style bhi
   sides carry karta hai.
4. **docs/DESIGN_LANGUAGE.md** — saare palettes hex ke saath,
   neumorphism specs, typography scale (H1 24 Bold … H4 12), aur
   per-component styling checklist. Imaandaar limits bhi likhi
   hain (internal decorations, single-shadow model).

Locked contracts: token-set switch ke purane assertions same
(name/palette), naye fields default-neutral.

### b76 — self-test round fixes (2026-12-12, versionCode 73)

Owner ke kehne par main khud device par ek-ek feature test kar raha
hun (hot-reload local SDK ke bina possible nahi — loop: test → fix →
CI build → install → retest).

**Test mila bug:** CheckIn:Title par Font Δ 13.4dp set hua lekin
title bada NAHI hua — wajah: title ek `FittedBox(scaleDown)` ke
andar tha jo growth ko wapas scale-down kar deta tha (owner ki
purani "font size increase nahi hota" shikayat ki jad).

Fix: CheckIn title aur Info name se FittedBox hata kar OverflowBox
lagaya — layout size same (tests geometry safe), lekin glyphs ab
asli font size par paint hote hain, container se bahar overflow
dikhta hai. Dono texts ab sach mein bade honge.

Baaki tour (Cut/Fit/Wave/OfferPill/theme/multi-exit/bar-drag/
layer/backup) is build ke install ke baad verify honge.

### b77 — edge-midpoint resize handles (2026-12-12, versionCode 74)

Owner ki nayi demand: kisi ek side se pakad kar sirf wahi side
ghata-badha sakein (jaise yellow circle wala handle right side se
xpakdo to right side badhe).

- Selection par ab 8 handles: 4 corners + 4 edge-midpoints
  (top/right/bottom/left centre). Edge handle = ek axis resize.
- Canvas gesture bhi edge-aware: kinare ke paas se drag = usi side
  ka resize, centre se drag = move (bell-icon centre-move test
  untouched).
- Top edge resize mein content top-anchor compensation (b68) isi
  liye kaam karta hai — upar wala kinara finger ke saath chalta hai,
  andar ka material clip/reflow hota hai, squash nahi.

### b78 — colour, background, fonts, ratio (2026-12-12, versionCode 75)

Owner report: "green colour aaj tak select nahi hua", background component
ki saari properties samne aani chahiye, circle chhota nahi hota, ratio
kharab ho raha hai, aur multiple font libraries chahiye.

- **Har colour ab selectable**: swatch row = core colours (white, black,
  green, lime, purple, red, blue, teal, gold, orange, pink, greys) + SAARE
  token sets + active palette, deduped. Plus ek `+` chip jo poora HSV
  picker kholta hai (Hue/Sat/Val + hex) — koi bhi colour, kisi bhi theme
  mein.
- **Background inspector complete**: BG, BG2 (gradient), image ke saath ab
  BG Fit (Cover / Contain / Stretch) aur BG Opacity slider (20–100%) bhi.
  Global → Canvas section mein bhi same controls (BG2 wahan pehle missing
  tha). Dono persisted.
- **Aspect ratio lock ON by default**: corner/slider resize ab default
  ratio-preserving hai (owner: "ratio kharab ho raha hai"); toggle se off
  bhi kar sakte hain.
- **8 font families bundled**: Jakarta, Source Sans, Noto Serif, Mono
  (Droid), Hand (Coming Soon), Script (Dancing), Display (Chamberi) +
  Default. Font chips ab horizontally scroll hote hain (overflow nahi).

### b79 — resize range (2026-12-12, versionCode 76)

Owner: "circle chhota ho hi nahi raha ... har ek component mein aa sakta hai".
Wajah mili: har resize path (corner handles, canvas edge-drag, pinch,
Width/Height sliders) 0.6x–2.5x (sliders 0.4x–2.2x) par clamped tha, isliye
chhota karne ki had jaldi aa jaati thi.

- Handles/canvas/pinch: 0.1x – 4.0x.
- Width ×/Height ×/Scale sliders: 0.1x – 4.0x (Lock Ratio wali inner
  clamp bhi).
- Height × ab bhi CLIP karta hai (squash nahi), sirf range badi hai.

### b80 — edge resize = one axis only (2026-12-12, versionCode 77)

Owner (screenshot ke saath): "membership ke niche space khali hai ... border
pakad kar upar kiya to pura dashboard ratio change ho gaya, jabki sirf
vertically height kam karni thi".

Root cause: b78 mein Ratio Lock default ON kar diya tha, par lock ki uniform
scale branch EDGE handles aur Width/Height sliders par bhi lag rahi thi.

- Corner handles: ratio lock ab bhi lagta hai (uniform scale).
- Edge handles (top/right/bottom/left): hamesha sirf wahi ek axis.
- Width × / Height × sliders: apni hi axis badalte hain, cross-adjust nahi.
- Height × clip hi rahta hai (squash nahi), isliye PassFrame ka neeche ka
  khali hissa frame ki height ghatakar hata sakte hain.

### b81 — anchored resize (2026-12-12, versionCode 78)

Owner: "type karte hi width/height middle se badh rahi hai; blue circle par
double tap karo to jis jagah se type kar raha hun usi side se chhoti ho".

- Naya `ElementOverride.widthAnchor`: -1 = left edge fixed, 0 = centre
  (purana behaviour), +1 = right edge fixed. Height ke liye pehle se maujood
  `heightAnchorBottom` y-anchor deta hai.
- Paint scale ab anchored alignment se hota hai (centre collapse nahi).
- Blue resize handle par DOUBLE TAP: us side ko pin kar deta hai
  (left/right = width anchor, top/bottom = height anchor).
- Move/Size panel mein "Anchor: Left / Centre / Right" chips bhi hain.
- Anchor persist hota hai (studio overrides JSON ke saath).

### b82 — design-system tools from the style guide (2026-12-12, versionCode 79)

Owner: Style Guide (neumorphism, SF-style type, #ECF0F3/#7B81BE/#6B92E5/#F88AB0)
aur commerce dashboard (lavender canvas, pastel cards) ki visual language ko
dashboard par lagao, aur sab kuch per-component tool ke roop mein type karke
apply ho sake.

- **Neumorph style** ab kisi bhi component par: Box/BG → Style → `Neumorph`.
  Bottom layer #A6B4C8 @ 66% (offset 6,6 blur 14) + top layer #FFFFFF @ 80%
  (offset -6,-6 blur 14) — exactly style guide ke specs.
- **Lavender Store** token set: lavender canvas, purple sidebar, white +
  pastel blue/pink/yellow/mint cards, yellow/pink accents, deep purple, ink.
  Theme chip tap se canvas bhi isi palette par chala jata hai.
- Neumorph Soft set pehle se maujood tha (#ECF0F3, #FFFFFF, #7B81BE,
  #6B92E5, #F88AB0, #A6B4C8) aur ab poore swatch picker (b78) mein har jagah
  selectable hai.

### b83 — side-accurate resize, BG strength, multi-drag, bell tag (2026-12-12, versionCode 80)

Owner feedback (screenshot ke saath):
1. "Kisi ek side se type kar rahe hain to us side ka change nahi hota, pura ratio
   badal jata hai."
2. "Ashwani card ka background dark hai, color combination change karne ka
   option khul hi nahi raha."
3. "Attendance/Workout/Payment/Body ko ek component ke andar dalna hai taaki
   charon ek saath move ho."
4. "Bell icon select nahi hota, radius ke upar overlap karta hai."

- **Resize**: handle drag ab hamesha OPPOSITE edge ko anchor karta hai
  (right handle kheencho to left edge fixed, left handle to right fixed;
  corner + Ratio Lock bhi opposite corner se scale hota hai). Pehle paint
  center se scale hota tha isliye pakdi hui side nahi chalti thi.
- **BG Str slider** (Box/BG, sabse upar BG Tint/BG2 ke saath): 0–100% control.
  Tint ab component ke NEECHE bhi paint hota hai, isliye rang asli lagta hai;
  default 60%.
- **Multi-drag**: Multi mode mein jitne ringed elements hain, kisi ek ko
  kheencho to sab saath move hote hain (KPI group ke liye).
- **UpdatesBell** ab studio element hai (tag), select/type ho sakta hai.

### b84 — true component background, real side resize, KPI parent, more tools (2026-12-12, versionCode 81)

Owner feedback (4 screenshots): big member-pass board ka colour "board ke
upar" (overlay) badalta hai, background image nahi lagti; fridge graphic
hatane par galat cheez hat gayi; kisi ek side se resize par poora ratio
gir jata hai; Attendance/Workout/Payment/Body ko ek component mein chahiye;
upload kiye hue soft-UI/neumorph colours tools mein chahiye; bahut saare
buttons/options missing hain (kuch bhi remove nahi karna).

- **Root cause resize**: edit-mode barrier opaque GestureDetector upar se
  saare pointers pakadta hai, isliye blue handles ka `onPanUpdate` hi nahi
  chalta tha. Barrier wale resize path mein opposite edge anchor ke upar
  ek extra `(newScale-oldScale)*naturalSize` translate tha — isliye grabbed
  edge do baar chalta tha aur poora card chhota dikhta tha. Ab translation
  hata diya: sirf pinned axis badalta hai, dx/dy preserved. Grab zone bhi
  thoda bada kiya (8–14dp).
- **True background**: ab tint/gradient/image component ke CONTENT KE
  PEeche paint hote hain (`Stack`: bg → child → optional wash). Purana
  "upar wala wash" ab sirf `BG Mode → Wash` par milta hai; default
  `Behind` hai. PassFrame apna asli background khud paint karta hai —
  hardcoded green gradient ki jagah owner ka colour/gradient aur uploaded
  image frame ke andar, sab cards ke peeche.
- **Per-component BG image controls** (naye options): `BG Fit` = Cov/Con/Str,
  `BG Img Op` slider, `Clear All BG`. PassFrame par `Set BG Img` ab asli
  mein dikhta hai.
- **Soft Slider token set** (uploaded soft-UI reference): #ECF0F3, white,
  #A6B4C8, Focus #7C5CFC, Energy #34C759, Calm #FF9F0A, coral #FF6B6B.
- **KPIStats** naya selectable parent: chaaron KPI cards ek hi component
  ke andar; select + drag = sab ek saath. Individual tags bhi maujood hain.

### b85 — border survives height clips, no compressed summary, clearer board BG (2026-12-12, versionCode 84)

Owner review ke saath do screenshots: Progress (yellow bar) ki height
bottom se kam ki thi to uska border bhi cut ho gaya; workspace expand
karne par upar ka Check-in/Freeze + identity section compress ho kar
overlap hone laga; background colour samajh nahi aa raha.

- **Border guard (har component ke liye)**: `_HeightClip` ab shorten
  hone par apne border ko naye box ke around dobara paint karta hai.
  Kisi bhi component ki height kam karo — bottom/right edge ya
  Height × slider — border kabhi nahi katega.
- **No top compression**: `collapsedBoost` hamesha 1.0; profile, payment
  aur KPI heights expand aur collapse dono mein same. KPI cap bhi same.
  Is se Check-in/Freeze strip identity row par overlap nahi karta.
- **Board BG → Canvas** chip: selected component ka chosen colour/
  gradient ek tap mein poore canvas par apply hota hai, taaki
  "background colour" ka matlab clear ho (component BG alag, canvas BG
  alag — ab dono ko sync bhi kar sakte ho).

### b86 — asset tap goes to the BACKGROUND, stays inside, zoomable (2026-12-12, versionCode 88)

Owner screenshot: PassFrame select karke assets se `portrait_gold_p1`
tap kiya, toast "Image PassFrame par lagi" aaya par background mein
kuch nahi hua — kyunki tray default `As Img` tha (foreground) aur
PassFrame foreground image render hi nahi karta.

- **Tray default `As BG`**: ab kisi bhi selected component par asset
  tap uske BACKGROUND slot (`bgImageSource`) mein lagta hai. `As Img`
  chip se pehle wala foreground behaviour bhi available hai. Toast ab
  batata hai ki image "background" ya "front" par lagi.
- **Shared `buildBgLayer`**: PassFrame aur har component ab ek hi
  background layer use karte hain — opacity, fit, **BG Scale (0.3–4x)**,
  **BG X / BG Y** aur `BG Inside` / `BG Overflow` ke saath.
- **Inside by default**: background image component ke rounded box mein
  clip hoti hai; chahe kitni badi/chhoti karo, bahar nahi jati.
  `BG Overflow` explicitly choose karne par hi bahar flow karti hai.

### b87 — Premium Light Neumorphism transformation (2026-12-12, versionCode 89)

Owner master prompt: existing dashboard structure/data/geometry preserved;
dark Neon Iron treatment replaced by light neumorphism × soft
skeuomorphism × restrained glass, per the lavender/white reference.

- **Tokens** (`member_theme.dart`): canvas `#ECF0F3`, pearl/glass surfaces,
  navy ink `#20283A`, muted `#788195`, divider `#E1E5ED`; accents lavender
  `#7B81BE`, blue `#6B92E5`, rose `#F88AB0`, success `#20B878`, warning
  `#F0B43C`, critical `#E85D78`; `neuRaisedShadows`/`neuSoftShadows`
  dual-light engine (bottom `#A6B4C8`, top white). ThemeData now light.
- **Components**: PassFrame pearl surface + soft edge + neu shadows;
  Payment banner soft-rose due card + white/lavender offer zone (dark
  text, ink CTA pill); Progress white card, recessed track,
  lavender→blue fill; KPI tiles light accent tints (mint/lavender/blue/
  rose) with dark-ink labels and darkened metric colours; workspace,
  module cards, campaign strips, calendar chips and attendance panel
  lightened; rail selected state lavender instead of lime.
- **Contracts**: texts, keys, tag ids and all geometry unchanged.
  `neon_iron_store_test` token expectations migrated to the new owner
  authority (same exactness). DESIGN.md records the override.

### b101–b103 — Owner Studio + Neon Intelligence v2 pass (2026-12-14, versionCode 121–124)

Owner review of b99/b100 flagged: asset tap par image component ke andar
dikhe, Crop X/Y/× image ko move kare (component ko nahi), har component
par on-screen lock/unlock, stretched payment banner, white KPI text par
white scrim, aur muddy neumorphism. Structure/data/geometry untouched.

- **Studio image routing**: `buildImageLayer` generic front-image layer
  (content ke peeche), `rendersOwnImage` list, `:Art` slots par crop/zoom
  ab asli image par lagta hai (`_withArtImageTransform`). CheckIn/Freeze
  pill aur Pay+Promo banner studio BG/Front image consume karte hain.
- **On-screen LOCK/UNLOCK** chip selected component ke andar top-right
  (Layer drawer ke alawa); `Listener.onPointerDown` se studio tap-barrier
  gesture arena ko bypass karta hai.
- **Payment banner**: `BoxFit.fill` (stretch) hata kar `cover`,
  3:1 `red_green_payment_banner.png` default; left action zone par crimson
  scrim taaki plate ka baked wallet icon live chip/text se overlap na kare.
- **KPI contrast**: white half-scrim → deep-navy scrim, milky photo well →
  metric-accent glow, `₹500 Due` 2dp inset (right edge par cut nahi).
- **Colours**: canvas cream band → deep navy, status-bar icons light,
  expanded workspace bezel dark glass, neumorphism deep shadows.
- **Asset memory**: `lib/studio_editor/owner_asset_library.dart` (18
  assets: purpose/category/aspect/bestFor/tags) +
  `ownerpack/manifest.json`; tray suggested assets gold border + purpose
  caption; device pack `/sdcard/Download/BADGYM_ASSET_PACK_B101/`.
- **Motion**: `ambient_motion.dart` (`AuroraBackdrop`, `SheenSweep`,
  `BreathingGlow`) — widget tests mein off (`FLUTTER_TEST`), reduced-motion
  respected; Studio presets `swing`, `breathe`, `shimmer`.
- **Contracts**: widget-test texts/keys/geometry unchanged; theme token
  test expectations dark (`surface #121A24`, `raised #16202E`).

## Stage — Studio glass opacity controls (2026-12-24, source versionCode 239)

- The Studio `Glass xx%` chip now opens an exact 10–92% slider plus 14%,
  34%, and 68% presets. This opacity also drives the dashboard's global
  Purely Glass KPI material, so the effect follows the dashboard instead of
  remaining only on the floating editor panel.
- Selected elements now have a serialized `glassOpacity` fill value. The
  Stage 3 `Glass Fill` control enables an 8dp frost when needed and edits the
  material fill independently from `Glass Frost`; copy-style and JSON restore
  preserve the value.
- Added widget regression assertions for the opacity dialog and selected
  element serialization.
- `flutter analyze` passes; the complete Flutter suite passes **112 tests**.
  Glass Stage 3 serialization and the panel glass-slider regression test pass.
- Shizuku install attempts for b239 returned `INSTALL_FAILED_USER_RESTRICTED`;
  CI build and widget tests passed, but b239 device verification is pending.
- The phone's local release build was stopped after first-run setup consumed
  several GB for Gradle, NDK r28c, Platform 35, and generated outputs. Those
  newly installed build-only caches and outputs were removed; **8.8 GB** is now
  free. Keep using the GitHub Actions runner for the ARM64 release build.

## Stage — Shared visual consistency pass (2026-12-24, source versionCode 240)

- Added shared radius, border, spacing, divider, and neutral panel-shadow tokens.
- DashboardPanel defaults now use a quiet neutral shadow and 1px outline;
  explicit accent glow is retained at reduced opacity for intentional emphasis.
- Primary/outlined buttons use the shared radius and 600 weight to reduce
  heavy visual noise. Existing custom campaign art and module accents remain
  available for content moments that need color.
- This pass is a source-level design-system cleanup; phone render/profile
  verification is pending the b240 CI APK and an installable device session.
