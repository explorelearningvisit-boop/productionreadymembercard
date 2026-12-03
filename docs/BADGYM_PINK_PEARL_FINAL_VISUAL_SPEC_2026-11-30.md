> HISTORICAL / SUPERSEDED — This 2026-11-30 Pink + Pearl design was replaced by the owner-approved Emerald + Pearl references uploaded on 2026-12-03. Do not use this file as the current visual authority. See [BADGYM_EMERALD_PEARL_FINAL_VISUAL_SPEC_2026-12-03.md](BADGYM_EMERALD_PEARL_FINAL_VISUAL_SPEC_2026-12-03.md).

# BAD GYM — Pink + Pearl Final Dashboard Visual Spec
Owner authority: second screenshot in the 2026-11-30 three-image upload, 1000323408.png (921×1536px).
Inspiration only: first screenshot 1000323411.png.
Rejected implementation: third screenshot 1000323588.jpg.
Platform: native Flutter/Dart; primary logical target 360dp wide; verify 320/360/390dp and 560–800dp usable heights.

## Direction
- Product: member intelligence and gym self-service for gym members.
- Character: athletic, upbeat, human, precise.
- World: blush pearl surfaces, satin pink brand accents and magenta navigation.
- Moments: the extracted Member Rewards banner, magenta Workout Completed action, champagne Gold Plan badge and green attendance intelligence chart.
- Signature: full-width Member Rewards banner directly after the four KPI cards and before Attendance Intelligence.

## Palette
- Canvas #F5DDE5; card #FFF8FA; raised #F2D2DE; edge #EAC6D5.
- Brand magenta #D23F7E; deep rose ink #8E174B; rail #C63272 to #861842.
- Gold badge #FDE34F; semantic emerald #0F8457.
- Use quiet borders and restrained neutral shadows. No full-screen glow, neon, rainbow gradients or purple shell.

## Main dashboard order
1. Integrated transparent top activity shell: BAD GYM / Gym Intelligence, menu, notification and QR scanner, plus left Check-in/event and right Freeze/priority-context modules; all text/icons/actions are native Flutter.
2. Member identity: Ashwani Kumar Singh, BG215, 28 yrs, Male, Gold Plan, Active.
4. Payment due and whey campaign preview.
5. Membership progress: 22/30 days, 8 days left, 73%.
6. Four KPI cards: Attendance 81% (+6%), Workout 58 min (+12%), Payment ₹500 due, Body 69.5 kg (−0.8 kg).
7. Full-width Member Rewards banner extracted from the final screenshot. It remains tappable and opens an honest preview; baked “250 Points” is illustrative, not a live balance.
8. Attendance Intelligence with the 81% ring and breakdown.
9. October 2026 attendance calendar and contextual shop/category/recovery placements.

## Asset provenance
The Member Rewards foreground artwork is the owner-uploaded transparent PNG, SHA-256 `3ad868f033af174e568a6c6a6c10002aa465619b1a95e140a12ee4a99946b479`. It contains the athlete and gift at the edges with a transparent center. Preserve the original binary and aspect ratio. Compose the pink/pearl backdrop and native Flutter text in the transparent center; the 250 Points pill is illustrative, not a live balance. Do not claim 8K or upscale this owner-supplied asset.

## Acceptance
- 320/360/390dp responsive layouts; no clipped text or overflow.
- Banner visible between KPI row and analytics; opens preview that states rewards are not connected.
- Preserve member facts and Activity/Event behavior; do not invent a live rewards balance or real offers.
- Full Flutter format/analyze/test and ARM64 release/signature checks.
- Physical Xiaomi 11i screenshot overlay/diff is required before claiming pixel-perfect.


## Asset naming and responsive acceptance
- Active PulseVault assets use semantic names; campaign artwork is named by its visible subject. See `assets/material_pack/inbox/PulseVault/ASSET_CATALOG.md`.
- Use a 420dp maximum dashboard shell width on wide viewports; do not stretch the phone composition to tablet width.
- Keep the Rewards artwork at its native 881:163 aspect ratio with `BoxFit.contain`; keep text native and accessible.

## Integrated top shell provenance
- Runtime decorative shell: `assets/material_pack/inbox/PulseVault/gym_intelligence_top_activity_shell_blank.png` (2133×645, transparent PNG; original Git blob preserved).
- Visual placement reference only: `gym_intelligence_top_activity_shell_reference.png`; do not use the reference as a flattened UI.
- Branding, title, time, event/category, checkmark/priority state, snowflake, Freeze Plan copy, chevron, menu, notification and QR controls are programmatic Flutter widgets.
- Preserve the 2133:645 source ratio and use a single responsive shell; do not stretch it to a different ratio or bake text/icons into the bitmap.
