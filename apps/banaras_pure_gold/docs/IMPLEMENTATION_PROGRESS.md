# Implementation progress — Banaras Pure Gold

Updated: 30 November 2026
Branch: feature/banaras-pure-gold-plant-intelligence
Base branch: grok/purple-neon-member-dashboard

## Implemented in this branch

- Dedicated app folder under the existing repository; no Replit project.
- Mobile-first light UI: deep maroon, warm ivory and controlled mustard-gold accents.
- Navigation: Home, Sales, Plant, Stock and More.
- Owner overview with revenue snapshot, collections, receivables, hourly chart, alerts and recent activity.
- POS catalogue categories and cart; cash, partial-payment and credit flow.
- Loose oil fractional quantity quick-add (250 ml, 500 ml and 1 litre) with litre-based arithmetic.
- Separate weight/volume fields in production entry.
- Inventory list, reorder indicators and cart quantity guard.
- Paise-based invoice/receivable/contribution domain math and a stock reconciliation equation.
- Demo data is labelled and profit remains unknown when product costs are not configured.
- Optional Supabase phone OTP authentication and organization-profile gate.
- Organization-scoped product/stock loading and foreground sale-events subscription.
- Server-side atomic sale RPC: rate validation, stock row locks, stock decrement, invoice, movement and sale event in one transaction.
- Firebase Messaging initialization and device token registration.
- Secured Supabase Edge Function for FCM background sale alerts.
- Calculation and navigation widget tests.
- CI formats files before running strict format verification, analyze, tests and ARM64 QA APK build.

## Not yet production-ready

- No Supabase or Firebase project credentials are present in this branch.
- No organization, user role, catalogue, verified price list or physical opening stock has been provisioned.
- FCM webhook and Edge Function have not been deployed or tested against real devices.
- Two-device delivery and offline conflict/retry behaviour have not been verified.
- Purchase receipts, supplier settlements, payroll, customer collection postings, khali dispatch, sale returns/reversals, approved stock adjustments, complete costing/P&L and export reports still need their transactional workflows and tests.
- No final APK is declared validated until the latest CI run passes and its ARM64 artifact is downloaded and inspected.

## Verification discipline

A demo UI is not a live business ledger. A compiled APK is not proof of push delivery. A sale must be committed by the server-side RPC before it is counted as a synced event. Profit is not estimated from cash receipts; it remains unavailable until verified cost layers and inventory valuation exist.
