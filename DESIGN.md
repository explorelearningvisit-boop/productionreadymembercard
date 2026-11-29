# BAD GYM — Current product design direction

**Product.** A phone-first Gym Intelligence platform for member journeys, visits, workouts, payments, staff activity, incidents and owner operations.  
**Character.** Athletic, assured, human and precise.  
**World.** Deep forest-emerald frame around a bright pearl-white glass workspace.  
**Moments.** A compact two-card Gym Intelligence Strip, tangible fitness product art in four KPI cards, attendance ring/calendar; Freeze remains a member-plan action.  
**Signature.** Compact Member Intelligence with a deep-emerald contextual rail, pearl data panel and no duplicated member identity in the top event/context cards.

## Supplied commerce and 3D dashboard references (2026-11-29)
- See docs/SUPPLIED_REFERENCE_ANALYSIS_2026-11-29.md for the image-by-image analysis and exact mapping.
- The supplied white/green 3D BAD GYM reference reinforces Pearl + Emerald tactile surfaces, member identity, four KPI tiles and attendance intelligence; it does not replace the approved Emerald + Pearl master geometry.
- Licious/Swadeshi/Flipkart references contribute only search, category discovery, paired campaign banners, compact product cards and reward storytelling inside Body → Nutrition and Payment → Rewards.
- Do not add cart/checkout, grocery delivery, social-feed chrome, beauty/pink branding, unsupported discounts or fake rewards.
- No generated/uploaded reference image is a runtime background or production asset. Reuse existing PulseVault art unchanged; native Flutter surfaces carry the rest.

## Visual authority
Owner-approved Emerald + Pearl dashboard from 2026-11-28. Source 841×1870px, ratio 0.4497, mapped to 360×800dp full-device. Pixels are not Flutter dp.
- docs/BADGYM_EMERALD_PEARL_VISUAL_MASTER_SPEC_2026-11-28.md
- docs/BADGYM_INTELLIGENCE_ACTIVITY_SYSTEM_SPEC.md
- assets/design_system/emerald_pearl_theme.json
- docs/IMPLEMENTATION_PROGRESS.md

Emerald + pearl is the app language. Purple is not shell/rail/frame/background. Gold=Gold Plan; ice=Freeze; sky=Payment; muted lavender=Workout; mint=Attendance/Body. Rose=due/absent, amber=late, muted violet=holiday, grey=off. Keep pearl dominant, restrained depth, no screen glow/rainbow gradients/gradient text/heavy blur. Preserve order and 360dp one-screen composition. Verify 320/360/390dp and 560–800dp usable heights. Keep four KPI modules and six-item rail. The top row is Event + Smart Context (not permanent Check-in + Freeze); see the Intelligence Activity System spec for visit/session, timeline, incident and admin behavior. Use transparent PulseVault art with BoxFit.contain; text/data stay Flutter. No fake LIVE/transactions/partners/AI/health claims. Flutter/Dart native; finite motion and reduced-motion. Old purple documents are historical where conflicting.
