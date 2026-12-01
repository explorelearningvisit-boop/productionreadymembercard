# OWNER OVERRIDE — FINAL VISUAL AUTHORITY (2026-11-30)

The second of the three screenshots uploaded on 2026-11-30 (1000323408.png, 921×1536px) is the final BAD GYM dashboard reference. The first (1000323411.png) is inspiration only; the third (1000323588.jpg) is the rejected current implementation. This Pink + Pearl direction supersedes all earlier Wine + Pearl and Emerald + Pearl directions in this document wherever they conflict. Rebuild with native Flutter widgets; never use the full screenshot as a runtime background.

The final composition includes a full-width Member Rewards banner directly after the four KPI cards and before Attendance Intelligence. Use the exact transparent foreground artwork unchanged; compose the native banner background, headline, subtitle and illustrative 250 Points pill in Flutter. The points figure is not a live balance.

The owner-approved top component is `gym_intelligence_top_activity_shell_blank.png` (2133:645). Use it only as a transparent decorative shell: render BAD GYM / Gym Intelligence branding, menu, notifications, QR, current Check-in/event text, status indicator, Freeze Plan/priority context, and all hit targets as native Flutter widgets. The companion `gym_intelligence_top_activity_shell_reference.png` is design-only; never load it as runtime UI. Keep the selected purple/blue component treatment contained to this top shell; the rest of the dashboard remains Pink + Pearl.

# BAD GYM — Current product design direction

**Owner visual reference.** The latest owner-uploaded dashboard screenshot (2026-11-30, 921×1536px) is the composition and styling reference. It is visual guidance only and must never be shipped as a flattened screen or runtime background.

**Product.** A phone-first Gym Intelligence platform for member journeys, visits, workouts, payments, staff activity, incidents and owner operations.  
**Character.** Athletic, assured, high-contrast and precise.  
**World.** Blush pearl surfaces, satin pink structural accents and a magenta navigation rail.  
**Moments.** Magenta Workout Completed, champagne Gold Plan, emerald attendance intelligence, four compact KPI cards and the Member Rewards artwork.  
**Signature.** The 881:163 transparent Member Rewards foreground art, paired with native Flutter headline, subtitle and illustrative points pill.

## Visual authority

- Current: `docs/BADGYM_PINK_PEARL_FINAL_VISUAL_SPEC_2026-11-30.md`
- Activity behavior: `docs/BADGYM_INTELLIGENCE_ACTIVITY_SYSTEM_SPEC.md`
- Theme tokens: `assets/design_system/emerald_pearl_theme.json` (current Pink + Pearl token set; legacy filename retained)
- Progress: `docs/IMPLEMENTATION_PROGRESS.md`
- Runtime art: `assets/material_pack/inbox/PulseVault/`
- Theme: `lib/theme/member_theme.dart`
- Screen: `lib/screens/member_dashboard_screen.dart`

## Color and material rules

- Blush canvas: `#F5DDE5`; pearl card: `#FFF8FA`; raised surface: `#F2D2DE`; edge: `#EAC6D5`.
- Satin magenta: `#D23F7E`; deep rose ink: `#8E174B`; rail gradient: `#C63272` to `#861842`.
- Champagne-yellow: `#FDE34F` for Gold Plan only.
- Emerald: `#0F8457` for check-in, active state and progress.
- Mint for attendance/body success; lavender for Workout; ice-grey for Freeze/Payment.
- Rose for payment due/absence; amber for late; muted violet for holiday; neutral grey for OFF.
- Pearl cards use fine edges and restrained neutral contact shadows. Magenta is structural brand chrome, not a blanket glow.
- No rainbow gradients, gradient text, full-screen glow, particle field, heavy blur or continuous shimmer.

## Typography and geometry

- Android Roboto; regular 400, medium 500, semibold 600, bold 700. Avoid blanket w900.
- Preserve the screenshot's compact type hierarchy; text stays native Flutter and remains readable at 360dp.
- 4dp spacing rhythm; 14–18dp cards, 24–28dp outer shell, 8–12dp controls.
- Primary width 360dp; verify 320/360/390dp and usable heights 560–800dp. No clipped key data or tablet-sized layout.

## Owner-supplied advertising artwork

The following four campaign images are approved runtime artwork from PulseVault, not screenshots of UI:

- Berry Ice Pop: `berry_ice_pop_campaign.png`
- Protein Milkshake: `protein_milkshake_campaign.png`
- Ice Cream: `ice_cream_treat_campaign.png`
- Legend Membership: `legend_membership_campaign.png`

Use the original files unchanged with `BoxFit.contain`. Their embedded prices, QR patterns and member IDs are illustrative artwork, not live offers or access credentials. All campaign actions remain PREVIEW until a verified advertiser and landing route exist. Keep each image paired with its own campaign label.

## Motion

Use the existing Flutter-native perspective tilt, press-depth and finite ArtworkEntrance primitives. Keep movement local and bounded; no new runtime dependencies, WebGL or Three.js. Respect reduced motion and app lifecycle. Do not add idle autoplay, continuous shimmer, spinning or animated blur.

## Product and data invariants

- Preserve Ashwani Kumar Singh / BG215 / 28 yrs / Male / Gold Plan / Active.
- Preserve 22/30 membership days, 8 days left, 73%, ₹500 due, 81% attendance, 58 min workout and 69.5 kg.
- Preserve the attendance breakdown and Demo/source labels. Do not invent live records, rewards, partner validation, prices or discounts.
- The single top shell contains the brand/utility header and side-by-side current event/action + plan-context strip. Routine state offers the native Freeze preview; P0/P1 alerts retain the smart-context override. Never bake text/icons into the shell image and never duplicate member identity there.
- Visit and workout lifecycles remain separate. See the Activity System spec.
