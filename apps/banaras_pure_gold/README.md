# Banaras Pure Gold — Plant Intelligence

Separate Flutter Android application in the shared repository; it does not replace BAD GYM.

## Current implementation stage

- Hindi-first, portrait-first Owner Dashboard with green/gold factory theme.
- Product-level sales summary using sale lines, invoice discount allocation, received amount and allocated outstanding.
- Interactive 7 / 30 / 90 / 180 / 365 day trend with mobile-sized aggregation.
- Stock and production summary, market selling-rate panel, quick actions, alerts and promotional banner.
- Existing POS, production, inventory, receivables and expense workflows remain in the app shell and are being brought into the approved design system incrementally.
- Transparent product PNGs are referenced in `assets/images/`; see `docs/MOBILE_ASSET_HANDOFF.md` for the exact upload pack and folder.

## Data integrity

- No synthetic sales history is inserted into demo mode.
- Invoice value, collections and outstanding are separate.
- Invoice discount is allocated proportionally to sale lines for product summaries.
- Product-level received/outstanding is labelled as allocated where the original receipt is invoice-level.
- Returns are not fabricated; return ledger linkage is still required.
- Live product profit is not shown as realized until immutable per-line cost snapshots / validated costing are available.
- Oil litres and kg, and khali kg, remain separate units.

## Build

From this directory:

```bash
flutter pub get
dart format lib test
flutter analyze --no-fatal-infos
flutter test
flutter build apk --release --target-platform android-arm64
```

## Production blockers

The app is not yet production-ready. The owner's Supabase and Firebase project credentials are not configured in this repository build, migrations must be applied to the actual workspace, roles/policies and master data must be verified, and inventory/returns/supplier/payables/cost snapshot workflows require completion and real-device QA.
