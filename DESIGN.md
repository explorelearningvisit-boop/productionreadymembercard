# OWNER OVERRIDE — FINAL VISUAL AUTHORITY (2026-11-30)

The second of the three screenshots uploaded on 2026-11-30 (1000323408.png, 921×1536px) is the final BAD GYM dashboard reference. The first (1000323411.png) is inspiration only; the third (1000323588.jpg) is the rejected current implementation. This Pink + Pearl direction supersedes all earlier Wine + Pearl and Emerald + Pearl directions in this document wherever they conflict. Rebuild with native Flutter widgets; never use the full screenshot as a runtime background.

The final composition includes a full-width Member Rewards banner directly after the four KPI cards and before Attendance Intelligence. Use the exact extracted campaign artwork, retain its 881:163 aspect ratio, and keep the baked “250 Points” explicitly illustrative in the preview.

# BAD GYM — Current product design direction

**Owner visual reference.** The latest owner-uploaded dashboard screenshot (2026-11-30, 864×1536px) is the composition and styling reference. It is visual guidance only and must never be shipped as a flattened screen or runtime background.

**Product.** A phone-first Gym Intelligence platform for member journeys, visits, workouts, payments, staff activity, incidents and owner operations.  
**Character.** Athletic, assured, high-contrast and precise.  
**World.** Deep wine-burgundy structural frame and navigation rail around a warm pearl/cream workspace.  
**Moments.** Emerald check-in and progress, champagne Gold Plan and selected navigation, pale ice Freeze, four compact KPI cards and attendance intelligence.  
**Signature.** Compact Member Intelligence with a wine rail, pearl analytics panel, native Flutter text/data and user-owned campaign art.

## Visual authority

- Current: `docs/BADGYM_WINE_PEARL_VISUAL_SPEC_2026-11-30.md`
- Activity behavior: `docs/BADGYM_INTELLIGENCE_ACTIVITY_SYSTEM_SPEC.md`
- Theme tokens: `assets/design_system/emerald_pearl_theme.json` (current Wine + Pearl token set; legacy filename retained)
- Progress: `docs/IMPLEMENTATION_PROGRESS.md`
- Runtime art: `assets/material_pack/inbox/PulseVault/`
- Theme: `lib/theme/member_theme.dart`
- Screen: `lib/screens/member_dashboard_screen.dart`

## Color and material rules

- Wine shell: `#5C021F`; raised wine: `#84032F`; campaign burgundy: `#9C0337`.
- Warm pearl canvas: `#FCF3EC`; surface: `#FFFAF4`; raised cream: `#FCEADA`.
- Champagne-yellow: `#FDE34F` for Gold Plan and selected navigation only.
- Emerald: `#0F8457` for check-in, active state and progress.
- Mint: `#D9EFE3` for attendance/body success; lavender for workout; ice-grey for Freeze/payment.
- Rose `#C43E45` for payment due/absence; amber for late; muted violet for holiday; neutral grey for OFF.
- Pearl cards use fine edges and restrained contact shadows. Burgundy is structural chrome, not a blanket glow.
- No rainbow gradients, gradient text, full-screen glow, particle field, heavy blur or continuous shimmer.

## Typography and geometry

- Android Roboto; regular 400, medium 500, semibold 600, bold 700. Avoid blanket w900.
- Preserve the screenshot's compact type hierarchy; text stays native Flutter and remains readable at 360dp.
- 4dp spacing rhythm; 14–18dp cards, 24–28dp outer shell, 8–12dp controls.
- Primary width 360dp; verify 320/360/390dp and usable heights 560–800dp. No clipped key data or tablet-sized layout.

## Owner-supplied advertising artwork

The following four campaign images are approved runtime artwork from PulseVault, not screenshots of UI:

- Berry Ice Pop: `911f33165553cef3f9023193cebed6f8.png`
- Protein Milkshake: `52cb1dac8969e636c0f01aae7fbc8aae.png`
- Ice Cream: `4b2a51b2e5e9e1743556f01f96041a2e (1).png`
- Legend Membership: `IMG-20260606-WA0006(1).png`

Use the original files unchanged with `BoxFit.contain`. Their embedded prices, QR patterns and member IDs are illustrative artwork, not live offers or access credentials. All campaign actions remain PREVIEW until a verified advertiser and landing route exist. Keep each image paired with its own campaign label.

## Motion

Use the existing Flutter-native perspective tilt, press-depth and finite ArtworkEntrance primitives. Keep movement local and bounded; no new runtime dependencies, WebGL or Three.js. Respect reduced motion and app lifecycle. Do not add idle autoplay, continuous shimmer, spinning or animated blur.

## Product and data invariants

- Preserve Ashwani Kumar Singh / BG215 / 28 yrs / Male / Gold Plan / Active.
- Preserve 22/30 membership days, 8 days left, 73%, ₹500 due, 81% attendance, 58 min workout and 69.5 kg.
- Preserve the attendance breakdown and Demo/source labels. Do not invent live records, rewards, partner validation, prices or discounts.
- The top row remains an event/action + plan-context strip; routine state offers the native Freeze preview, while P0/P1 alerts retain the smart-context override. Never duplicate member identity there.
- Visit and workout lifecycles remain separate. See the Activity System spec.
