# Design System: BAD GYM — Emerald + Pearl Member Dashboard

Current owner-approved visual authority: `docs/BADGYM_EMERALD_PEARL_FINAL_VISUAL_SPEC_2026-12-03.md`. The latest owner references are Image 2 (collapsed summary), Image 7 (showcase state) and Image 8 (asset contact sheet only). The current installed screen is Image 1 and must be aligned to those references.

## Visual character
Athletic, vivid, direct and readable. The dashboard sits in a bright pearl-white and pale-mint glass world with emerald framing and green check-in states. Never use a black/dark app canvas.

## Color roles
- Pale mint canvas: `#E8FFF8` / `#F3FFFB` / `#DCF6EC`.
- Pearl card surfaces with white rims and subtle mint/ice edges.
- Emerald `#0A6632` / `#0FA958`: frame, check-in, progress and active status.
- Champagne gold: Gold Plan badge.
- Rose/red: Payment Due and absent states.
- Lavender/purple: Workout and approved promotional artwork only.
- Ice blue: freeze and payment partner surfaces.
- Dark product packaging or purple sponsor artwork may appear inside a bounded promotional image; never spread these tones to the dashboard canvas or navigation chrome.

## Typography and geometry
- Use the bundled PlusJakartaSans / Roboto font family and available real weights.
- Strong member name and key values; use 700–800 selectively, not blanket 900.
- Keep every KPI label readable; “Attendance” must never be shortened or clipped.
- Primary logical width 360dp; validate 320/360/390dp and 560–800dp usable heights.
- Preserve 691×1536 reference screenshot ratio when reviewing mobile captures. Keep raster artwork at its native aspect ratio.

## Component order
1. BAD GYM / Member Intelligence branding and notification badge.
2. Integrated activity shell: dynamic Check-in/Check-out and Freeze Plan context.
3. Member portrait, identity, Gold Plan and Active.
4. Payment Due and MuscleBlaze Creatine Pro.
5. Membership progress.
6. Four KPI cards: Attendance, Workout, Payment and Body, with distinct artwork and paired sponsor offers.
7. Summary/detail chevron.
8. Expanded: vertical contextual rail and active module panel; rail options follow the selected KPI module.
9. Showcase: BAD GYM Intelligence and Exclusive Gym Offers banners.

## Collapse contract
A collapse toggle hides only the lower detail workspace; it must not shrink the top header, identity, offer, membership or KPI cards. Their dimensions, type sizes and image proportions stay identical on the same viewport in both states. Viewport-based responsive sizing is allowed; toggle-state-driven scale-down is not.

## Artwork
Use the repository's individual, quality-checked files from `assets/material_pack/inbox/PulseVault/`. Image 8 is only a contact sheet, never a runtime background. Do not flatten the screenshot into the app. Native Flutter owns text, numbers, icons, buttons, charts and touch targets. Use `BoxFit.contain` for isolated foreground art and preserve its ratio.

## Behavior and trust
Keep functional KPI taps separate from sponsored offer taps. Campaigns remain Demo/Preview until advertiser, destination and offer are verified. Preserve the current sample data and source labels. No image or graphic should imply a live payment, partner checkout or attendance record unless the service confirms it.

## Motion
Use only short Flutter-native transitions and one-shot artwork entrances. Respect reduced motion and app lifecycle; no idle pulsing, endless shimmer, WebGL, Three.js or web runtime.
