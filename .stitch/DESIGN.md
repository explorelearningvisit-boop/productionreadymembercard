# Design System: BAD GYM — Pink + Pearl Member Dashboard

Owner-approved source: `assets/material_pack/inbox/PulseVault/09_member_dashboard_reference.png` and the Pink + Pearl acceptance spec dated 2026-11-30.

## 1. Visual theme and atmosphere

A compact, athletic member self-service dashboard. Its character is energetic, human and clear. The visual world is blush pearl, satin rose and small champagne accents, with real gym product artwork rather than decorative technology imagery. Density is deliberately high because this is a one-screen member card, but the content remains grouped and readable.

## 2. Color palette and roles

- Blush canvas `#FBE8EE` — app canvas and shell.
- Pearl surface `#FFF8FA` — cards and elevated content.
- Raised blush `#F8DDE7` — secondary surfaces and controls.
- Soft rose edge `#EAC6D5` — hairline borders and separators.
- Satin magenta `#D23F7E` — brand emphasis and primary navigation.
- Deep rose ink `#8E174B` — high-emphasis headings and selected navigation.
- Champagne gold `#FDE34F` — Gold Plan badge only.
- Semantic emerald `#0F8457` — attendance/progress success and positive indicators.
- Primary ink `#24151D`; secondary text `#786A72`.

Use the same light theme across the app. Avoid purple/blue neon, rainbow gradients, large glows and competing accent colors. Keep shadows neutral, close and subtle.

## 3. Typography

Use the platform's Roboto family so Stitch's design handoff matches the native Flutter app. Keep a restrained scale: screen title 16–18sp, member name 19–22sp, section title 12–14sp, body 10–12sp, compact metadata 8–10sp. Use regular 400 for body, medium 500 for metadata, semibold 600 for labels and bold 700 for primary values. Avoid blanket 800/900 weights and negative tracking on small labels. Numeric values should align consistently.

## 4. Component styling

- Dashboard shell: centered, max 420dp wide, softly rounded outer rim.
- Cards: pearl surface, 14–20dp radius, 1dp rose hairline, minimal neutral shadow.
- Primary navigation rail: satin-magenta vertical rail; selected destination uses a light pearl inset, not a glow.
- Member identity: portrait left, identity and plan/status right; never clip the member name.
- Progress: one compact green fill bar with remaining-day label.
- KPI tiles: four equal-width cards with one clear value, one label, and a small trend.
- Member Rewards: full-width native banner between the KPI row and attendance intelligence. Preserve the owner-supplied 881:163 transparent foreground unchanged; the centre copy and background remain native Flutter content. Any baked points shown in the artwork are illustrative, not a live balance.
- Attendance intelligence: a simple 81% ring, four status rows and a compact calendar with consistent semantic status colors.
- Shop categories: six compact image-led destinations; previews only until catalog/checkout is connected.
- Campaigns: keep each image paired with its correct brand and offer; all unverified prices/discounts/checkout routes remain Demo/Preview.

## 5. Layout principles

- Primary phone canvas: 360dp wide. Validate 320, 360 and 390dp.
- Validate usable heights 560–800dp; keep the full primary dashboard visible without vertical scrolling.
- Use a 4dp spacing rhythm, aligned baselines and equal sibling padding.
- Preserve the information order: brand header; activity and freeze actions; member identity; payment and partner preview; membership progress; four KPIs; Member Rewards; attendance intelligence; October attendance; shop categories and contextual offer.
- At widths above a phone, cap the member dashboard shell at 420dp instead of stretching the phone UI.
- Text must remain legible at Android font scaling; use ellipsis only for secondary metadata.

## 6. Motion and accessibility

Use short ease-out transitions for state changes (approximately 180–360ms), not constant motion. Artwork entrances are decorative and run once; stop timers/controllers off-screen and in background. Respect `MediaQuery.disableAnimations`, preserve hit targets and semantics, and never animate layout dimensions continuously. The product must remain usable with motion disabled.

## 7. Reference data contract

Use the approved visual reference values: Ashwani Kumar Singh, BG215, 28 yrs, Male, Gold Plan, Active; membership 22/30 days, 8 days left, 73%; payment due ₹500; attendance 81%; workout 58 min; body 69.5 kg. Treat these as sample/reference data until a member API is connected. Do not convert them into live data or invent new benefits, prices or discounts.


## Native Flutter tool boundary

This project is a native Flutter Android application, not a Stitch-generated website. Use Stitch for screen/design-system reference work only, then implement approved changes in the existing Dart widgets. Do not run the `stitch-loop` website baton workflow for this dashboard, create `.stitch/next-prompt.md` or `site/public/`, add a React/HTML runtime, or replace the approved Pink + Pearl source design with generic taste templates. Preserve the 360dp phone-first composition and the project rules in `AGENTS.md`.
