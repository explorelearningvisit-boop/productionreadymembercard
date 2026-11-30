# Banaras Pure Gold — app-specific agent contract

This nested Flutter app is isolated inside the shared BAD GYM repository. Keep all product changes inside apps/banaras_pure_gold/ unless a reviewed shared workflow/documentation change is required. Never modify BAD GYM screens, data, assets, package identity or tests for this product.

## Product truth
- Regional Kachi Ghani mustard oil plant operations and business intelligence.
- Brand source: owner-supplied pouch, rate-list, jar and carton photos. Golden yellow, deep maroon, warm ivory, mustard flowers/seeds and Banaras heritage.
- Users: owner, accounts/computer operator, production supervisor, sales/store operator and payroll manager.
- India locale, INR, Asia/Kolkata. Hindi-friendly language with familiar English operational labels.
- Mobile-first portrait, reference canvas 691×1536 (9:20), usable at 360dp. Responsive at 320/360/390dp; never tablet-first.
- All initial figures are DEMO. Never invent actual company history, production, market prices, staff or financial data.

## Required inherited skills
- .agents/skills/unslop/SKILL.md — visual craft, audit and nine passes; preserve this product's own brand direction.
- .agents/skills/flutter-motion-engineering/SKILL.md — motion lifecycle, gestures, reduced motion and widget tests.
- .agents/skills/flutter-ui-performance-engineering/SKILL.md — frame pipeline, profiling, low-end Android and release gates.
- .agents/skills/animmaster-lib, skiper-ui and vengeance-ui — reference only; translate patterns to native Flutter. No React/Next/Tailwind/shadcn/Framer/GSAP/Three.js/Vite/npm runtime.
- Google Stitch project integration and plugins are inherited from .agents/plugins and docs/GOOGLE_STITCH_INTEGRATION.md. Use Stitch for design references only, then implement native Flutter. Never copy BAD GYM Pink/Pearl tokens.
- Mobbin MCP is plan-gated in the connected account; do not claim retrieval if denied.

## Domain invariants
- Oil and khali are separate outputs, stock ledgers and revenue streams.
- Yield profiles are configurable and effective-dated; never hardcode universal seed-to-oil or oil-to-khali ratios.
- Weight and volume are distinct; conversion requires a recorded density/conversion rule. Loose oil by kg and litre remain separate units.
- Sales invoices and cash receipts are different events; support credit and part payment.
- Cash flow is not accrual profit. P&L requires COGS and inventory valuation.
- Khali sales are revenue; do not double-count khali inventory value and sale revenue.
- Reconcile opening + inward + production - consumption - sales - adjustments = closing.
- Financial corrections use reversals/audit history; never silently overwrite.
- Persisted money uses integer paise or a documented decimal-safe type, never binary floating point.

## Engineering
- Offline-capable domain/repository boundary first; do not hardwire demo data into calculations.
- No secrets, API keys, signing keys or production data in Git.
- Format, analyze, widget/domain tests and ARM64 release build. Physical-device screenshot/overlay is required before claiming pixel-perfect.
