# BAD GYM — Supplied Reference Analysis & Member Intelligence Integration
**Date:** 2026-11-29  
**Target:** Flutter Member Intelligence dashboard  
**Reference set:** Owner-uploaded images from this conversation

## Decision
Use the supplied references as a composition and interaction library, not as a literal brand reskin. Preserve the already owner-approved Emerald + Pearl product system in \`DESIGN.md\` and \`docs/BADGYM_EMERALD_PEARL_VISUAL_MASTER_SPEC_2026-11-28.md\`. The new references reinforce its light, tactile, emerald/green direction while adding commerce discovery and campaign storytelling to the member experience.

No screenshot is a runtime background. No uploaded reference screenshot, flattened UI, product photo or generated concept preview is committed as app artwork. Existing PulseVault art remains the only approved runtime visual source unless a separately documented gap and asset QA process approves something new.

## Image-by-image reading

| Uploaded file | Observed subject | Useful design information | BAD GYM decision |
|---|---|---|---|
| \`1000323380.jpg\` | Swadeshi shopping app on a phone with a hand presenting a packaged snack | A strong product-as-hero composition, clear foreground/background separation, device-to-product storytelling | Borrow product presentation and foreground hierarchy only; no shopping-phone hero on the member card |
| \`1000323382.png\` | Isolated packaged brown egg product | Product cut-out, clean silhouette and strong label contrast | Reference for product-card composition only; not a gym product or approved runtime asset |
| \`1000323302.jpg\` | Blue DigiHaat social promotion using the phone/product composition | Large offer hierarchy, clear price anchor, discount burst, sponsor identity | Use restrained campaign hierarchy; do not add unsupported prices, discounts or social UI |
| \`1000323296.jpg\` | Licious red storefront home screen | Delivery/location header, dual brand switch, search, category tabs, hero campaign, welcome reward banner, current-hit product cards, persistent cart and bottom navigation | Borrow search, categories, campaign banner and product-card patterns inside contextual modules; exclude delivery, cart, grocery checkout and separate bottom navigation |
| \`1000323297.jpg\` | Licious category/catalogue view | Two-row category discovery, circular category photography, concise labels, product price/discount/delivery metadata and persistent cart | Use compact category filtering and horizontally browsable partner cards; no fake stock, delivery estimates, prices or checkout |
| \`1000323299.jpg\` | Flipkart Minutes social carousel promotion | Campaign frame, product focus, price/discount callout, sponsor CTA and carousel pagination | Keep one paired campaign creative per slot; no social likes/comments/follow UI |
| \`1000323291.jpg\` | Alternate Licious storefront and welcome reward presentation | High-contrast brand header, search, category row, food hero, reward/gift banner and current hits | Translate the reward banner into a member rewards preview, not a food-delivery clone |
| \`1000320837.png\` | BAD GYM 3D white/green dashboard concept | Pearl-white raised panels, subtle neumorphism, bright lime/emerald progress, member portrait, membership, four KPI tiles, gym-equipment hero, contextual rail and attendance intelligence | Strongest dashboard composition reference. Retain the approved current geometry and real activity strip; reuse the tactile pearl/emerald material cues without adding a large scene that breaks the 360dp no-scroll budget |
| \`1000320631.png\` | Eight BAD GYM dashboard theme directions | Natural fresh, futuristic neon, minimal dark, glassmorphism, premium 3D, vibrant gradient, beast mode and purple royal variations | Confirms multiple possible skins, but does not supersede the owner-approved Emerald + Pearl direction. Do not mix neon/dark/purple/gold shells into this build |
| \`1000320468.jpg\` | Pink beauty and makeup advertising poster | Strong headline hierarchy, product grouping, gift/reward storytelling, editorial composition and a clear campaign footer | Borrow campaign storytelling and reward hierarchy only; pink beauty palette, beauty products and poster density are not BAD GYM identity |

## Visual system to retain

The current approved token authority remains:

| Role | Token | Use |
|---|---|---|
| Outer frame | \`#012022\` / \`#01493C\` | Deep forest-emerald shell and contextual rail |
| Primary action | \`#0F8457\` | Selected states, progress and key actions |
| Deep card | \`#07533E\` | Check-in/event and paired partner campaign surfaces |
| Canvas | \`#F6FAFA\` | Pearl workspace |
| Main card | \`#FCFDFD\` | Raised data panels |
| Inset surface | \`#F0F6F7\` | Search, filters and quiet secondary surfaces |
| Mint | \`#E0F6E7\` | Attendance/body positive state |
| Champagne | \`#D6AA3C\` | Gold Plan only |
| Sky | \`#E3F2FA\` | Payment module |
| Muted lavender | \`#EEEAF6\` | Workout module only |
| Rose | \`#D94B5D\` | Due/absent |
| Amber | \`#D69A2D\` | Late/caution |
| Muted violet | \`#766899\` | Holiday state only |
| Off neutral | \`#E4E8E7\` | Off day |

### Material and geometry
- Pearl-dominant surfaces, thin neutral/green hairlines, restrained contact shadows and small raised/inset surface steps.
- Rounded outer shell and 14–18dp data cards; 8–12dp controls; consistent 4dp spacing rhythm.
- Use green/lime for selected/progress states, not for every icon, border, label or shadow.
- Rich campaign art stays inside its own card bounds. It must not recolor the app shell.
- Existing system typography remains Roboto; hierarchy comes from size and semantic color. Avoid blanket w800/w900, tracked uppercase microcopy and gradient text.
- Product cut-outs use the existing verified PulseVault sources unchanged with \`BoxFit.contain\`; no image stretch or baked UI text.

## How the commerce patterns map to member intelligence

### Main Member Intelligence card
Keep the approved one-screen hierarchy and its current section order:
1. Gym Intelligence Strip: Event + Smart Context, fixed geometry, no duplicated member identity.
2. Member identity: avatar, name, member ID, age/gender, Gold Plan and Active.
3. Payment Due + one paired product campaign.
4. Membership days, one Days Left chip, percentage and progress.
5. Four KPI tiles: Attendance, Workout, Payment, Body.
6. Contextual workspace with six destinations and analytics/calendar.

The 3D dashboard reference informs the tactile pearl surface and emerald/lime feedback. The existing master spec remains the source for event behavior, 360dp geometry, no-scroll constraints and semantic color rules.

### Body → Nutrition: Partner Discovery
The shopping references map to a compact partner discovery surface:
- Search field filters local preview campaigns by advertiser, headline or offer.
- Four category filters: Protein, Strength, Nutrition and Wellness.
- One featured campaign banner keeps its artwork, advertiser, offer and preview action paired.
- A horizontal product/promotion row uses compact cards.
- Empty search has an explicit no-results state and clear-search action.
- Every campaign opens a local preview. There is no purchase, checkout, external redirect, verified stock, delivery promise or live pricing.

### Payment → Rewards: Member Rewards preview
The gift/reward references map to:
- A tappable member-rewards banner.
- Visit, training and renewal milestone cards.
- Explicit not-connected status for points/cashback and eligibility.
- A preview sheet explaining that rewards are not live.
- No fabricated points balance, redemption, cashback or eligibility.

### Existing KPI campaign slots
The Protinex, Creatine, SBI and Fat Loss campaign art remains paired to its relevant KPI and labelled Demo/Preview where appropriate. An offer never inherits another advertiser's image or copy.

## Implementation boundaries
- Native Flutter/Dart only. No React, web runtime, Three.js, GSAP or additional rendering engine.
- No new raster asset is required for the current commerce discovery/rewards integration. Existing PulseVault artwork and native Flutter surfaces are sufficient.
- The generated concept preview produced during this task is design exploration only; it is not a production asset and its illustrative products, prices, points and claims must not be copied into the app.
- The uploaded references do not establish live sponsor agreements, purchase URLs, reward balances, checkout, inventory, payment status or health metrics.
- Preserve accessibility semantics, reduced-motion behavior, finite transitions and compact-phone constraints.
- Do not add a second bottom navigation bar or turn the dashboard into a vertically scrolling storefront.

## Validation and completion definition
- Format, analyzer and widget tests must pass on the latest branch head.
- Exercise Body → Nutrition search, category filtering, no-results/clear-search and preview actions.
- Exercise Payment → Rewards banner and preview action.
- Validate 320/360/390dp and the approved usable-height range.
- A CI/widget pass is not a visual certification. A real 360dp Flutter capture, aligned overlay/diff and physical-device interaction are still required before claiming pixel-perfect or 100% visual parity.
