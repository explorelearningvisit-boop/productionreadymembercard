# BAD GYM — Wine + Pearl Member Intelligence Dashboard
**Owner reference:** uploaded 2026-11-30 dashboard screenshot, 864×1536px (0.5625 ratio).  
**Platform:** native Flutter/Dart · **Primary logical target:** 360×640dp full-device; verify 320/360/390dp and 560–800dp usable heights.

## Source of truth
This screenshot is a visual reference only; never bundle it as a runtime background or flattened screen. Reconstruct the UI from native Flutter widgets and current sample-member data. Preserve the shared Gym Intelligence event model and four KPI modules.

## Visual system
- Outer shell and vertical rail: deep wine `#5C021F`, raised wine `#84032F`, campaign burgundy `#9C0337`.
- Workspace: warm pearl `#FCF3EC`, card surface `#FFFAF4`, raised cream `#FCEADA`.
- Gold Plan and selected rail: champagne yellow `#FDE34F`; dark text for contrast.
- Check-in, Active, progress: emerald `#0F8457`.
- Attendance/Body: mint `#D9EFE3`; Workout: muted lavender `#EFE6F4`; Payment/Freeze: ice grey-blue `#EEF0F4`.
- Payment due/Absent: rose `#C43E45`; Late: amber `#D69A2D`; Holiday: muted violet `#766899`; OFF: neutral grey `#E4E8E7`.
- Android Roboto, weights 400/500/600/700. Fine card edges and restrained contact shadows; no full-screen glow, rainbow gradients, gradient text, heavy blur or particle fields.

## Section order and member data
1. Compact brand header: menu, BAD GYM / Member Intelligence, notifications preview and member profile.
2. Gym Intelligence Strip: an open visit shows its Check-in event on the left; otherwise show the latest event/action. The right card shows the Freeze plan preview in routine state and switches to smart context for P0/P1 alerts. Do not duplicate member identity.
3. Member identity: Ashwani Kumar Singh, BG215, 28 yrs, Male, Gold Plan, Active.
4. Payment + campaign: ₹500 due on the left; Protein Milkshake creative preview on the right.
5. Membership progress: 22/30 days, 8 days left, 73%.
6. Four equal KPI tiles: Attendance 81% (+6%), Workout 58 min (+12%), Payment ₹500 due, Body 69.5 kg (−0.8 kg).
7. Member Intelligence: attendance ring 81% / 25 of 31, Present 23 (74%), Absent 2 (6%), Holiday 4 (13%), Late 2 (6%); streak 5d, best 14d, month +6%.
8. Campaign previews use owner-supplied Berry Ice Pop, Ice Cream and Legend Membership artwork in compact attendance/recovery/calendar placements.
9. October 2026 calendar; Present mint, Late amber, Absent rose, Holiday muted violet, OFF neutral grey.

## Owner-uploaded campaign art
- Protein Milkshake — `52cb1dac8969e636c0f01aae7fbc8aae.png` (736×1104 RGBA)
- Berry Ice Pop — `911f33165553cef3f9023193cebed6f8.png` (736×1308 RGBA)
- Ice Cream — `4b2a51b2e5e9e1743556f01f96041a2e (1).png` (736×552 RGBA)
- Legend Membership — `IMG-20260606-WA0006(1).png` (1600×800 RGBA)

Use each original unchanged with `BoxFit.contain`. Embedded prices/discounts/QR/member IDs are illustrative artwork only. Every campaign is PREVIEW until a real advertiser, validity window and landing route are configured.

## Motion and performance
Use existing Flutter-native PerspectiveTilt, ArtworkEntrance and AnimatedSwitcher primitives. Motion is local, finite, interruptible and lifecycle-aware. Respect `MediaQuery.disableAnimations`; no autoplay, perpetual shimmer, spin, particles or animated blur. Keep artwork in fixed-size contain slots and avoid new runtime packages.

## Acceptance
- No member data changes and no fabricated live/partner claims.
- No overflow/clipping at 320/360/390dp; no scroll at the 360×640dp reference viewport.
- Check campaign image, label and CTA pairing in every slot.
- Run pub get, format, analyze, full flutter test and ARM64 release/signature checks.
- CI does not prove physical-device pixel parity. Capture on Xiaomi 11i and compare aligned screenshot overlay/diff before claiming pixel-perfect.
