# Live multi-device architecture

## Delivery contract

A device is considered LIVE only when all of these are true:

1. Supabase is configured and a user has authenticated by phone OTP.
2. The authenticated user has an active profiles row with an organization and role.
3. The organization-scoped sale_events Realtime stream has subscribed successfully.
4. The organization product catalogue and stock balances have loaded from Postgres.

Without those conditions the app stays in DEMO mode. Demo sales are local to that device and never pretend to be shared.

## Sale transaction flow

A sale is posted through the database RPC post_sale, not by inserting several rows from the client:

1. Flutter submits the product SKU, quantity, displayed rate, payment received, customer and an idempotency key.
2. The RPC resolves the user's organization and role from profiles; the client cannot supply an organization ID.
3. It obtains an organization/idempotency advisory lock.
4. It locks each affected inventory balance, verifies the server-owned selling rate and available quantity, and rejects duplicate SKU lines.
5. In one Postgres transaction it writes the invoice, invoice lines, stock movements, new inventory balances and a sale.created event.
6. The committed sale_events row streams to every authenticated app session with the same organization.
7. Each foreground app refreshes stock and updates its activity, sales totals and hourly chart.
8. A database webhook calls the notify-sale Edge Function, which sends an FCM HTTP v1 notification to registered device tokens for that organization. This covers backgrounded/closed app sessions when Android/iOS notification delivery is available.

A sale that fails validation or stock locking does not create an invoice, movement or event. The idempotency key makes a retry return the original sale rather than create a duplicate invoice.

## Flutter services

- Supabase Auth phone OTP: authenticated user and organization membership.
- Supabase Postgres: authoritative invoices, rates, inventory and ledgers.
- Supabase Realtime: foreground event feed; sale_events is added to supabase_realtime in the migration.
- Firebase Cloud Messaging: background push alerts and device-token registration.
- No service-role key or Firebase service-account key is included in the app binary.

The Flutter client uses compile-time Dart defines. Example:

    flutter run \
      --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co \
      --dart-define=SUPABASE_ANON_KEY=YOUR_SUPABASE_PUBLISHABLE_OR_ANON_KEY \
      --dart-define=FIREBASE_API_KEY=YOUR_FIREBASE_API_KEY \
      --dart-define=FIREBASE_APP_ID=YOUR_FIREBASE_ANDROID_APP_ID \
      --dart-define=FIREBASE_SENDER_ID=YOUR_FIREBASE_SENDER_ID \
      --dart-define=FIREBASE_PROJECT_ID=YOUR_FIREBASE_PROJECT_ID

Do not place secret keys in Dart defines. The Supabase publishable/anon key is a client key and is protected by RLS; the service-role key belongs only in a trusted server/Edge Function environment.

## First-time organization provisioning

The migration does not create a pretend company, user or opening stock balance. Provision real data after the project is created:

1. Apply supabase/migrations/202611300001_plant_core.sql.
2. Enable Phone Auth and configure an SMS provider in Supabase Auth.
3. Sign in once from the app so the user's auth.users identity is created.
4. In the Supabase SQL editor (admin context), insert one organizations row and an owner profiles row using that auth user's UUID and verified phone number.
5. Create each product in products with a stable SKU, selling price in paise, sale unit, stock unit and optional verified cost basis.
6. Insert the matching inventory_balances row with the physically counted opening quantity and unit. Record the corresponding opening stock_movements row.
7. Add every staff member through Supabase Auth, then assign their organization and least-privilege role in profiles.
8. For production, provision non-saleable inventory SKUs exactly as the RPC expects: mustard-seed-raw (kg), bulk-oil-litre (litre, not POS saleable), and mustard-khali-kg (kg; separate khali category). Create their inventory_balances rows with verified physical quantities. The customer POS catalogue loads only products marked is_saleable=true.
9. Verify rates, stock and role access on two physical devices before live sales.

The dashboard intentionally refuses to invent organization membership or stock. Initial balances and selling rates are owner-approved configuration, not imported from screenshot examples.


## Transactional operations now routed through RPCs

- Sales: `post_sale` — invoice, line rows, stock decrement, stock movement and sale event in one transaction.
- Production: `post_production_batch` — consumes mustard seed in kg and produces bulk oil in litres plus khali in kg, while separately retaining oil-output weight in the batch record. Quantity mass balance is validated; kg-to-litre conversion is not assumed.
- Collections: `record_sale_payment` — appends a receipt and payment event, then updates the invoice's received/outstanding balance under a row lock.
- Expenses: `record_expense` — idempotent finance transaction.

Direct client writes to high-impact ledger tables are revoked in migration 003. The app uses RPCs for those mutations.

## FCM background notifications

Deploy the Edge Function and set secrets in the Supabase project:

    supabase secrets set \
      FIREBASE_PROJECT_ID=YOUR_FIREBASE_PROJECT_ID \
      FIREBASE_SERVICE_ACCOUNT_JSON='{"type":"service_account",...}' \
      BPG_WEBHOOK_SECRET='A_LONG_RANDOM_WEBHOOK_SECRET'

    supabase functions deploy notify-sale --no-verify-jwt

Create a Supabase Database Webhook:
- Table: public.sale_events
- Event: INSERT
- Method: POST
- URL: https://YOUR_PROJECT.supabase.co/functions/v1/notify-sale
- Header: x-bpg-webhook-secret: <same BPG_WEBHOOK_SECRET>
- Body: default Postgres webhook payload

The service account JSON is a server-side secret. Never commit it, paste it into Dart defines or store it in the Flutter project.

## Roles

- owner: all business settings, users and approvals.
- admin: delegated business configuration.
- accounts_operator: invoices, collections, expenses and market-rate entries.
- sales_operator: sale posting only.
- production_supervisor: production batches.
- store_operator: stock operations (adjustment RPC to be enabled in the next ledger pass).
- payroll_manager: payroll and eligible expense entry.

RLS policies are organization-scoped. Direct client writes are intentionally not allowed for invoices, stock balances or stock movements; those must go through validated transactional functions.

## Current implementation boundary

Implemented in the app/repository:
- Optional Supabase initialization via Dart defines.
- Phone OTP sign-in and organization-profile gate.
- Organization-scoped product and balance loading.
- Foreground sale_events subscription and dashboard event aggregation.
- Atomic post_sale RPC call from the configured POS.
- FCM initialization and device-token upsert.
- Server Edge Function for background sale notifications.
- Demo-mode fallback with a visible status label.

Not yet configured or verified in a live cloud project:
- Supabase project URL / publishable key / phone SMS provider.
- Owner and staff profiles, approved products, rates and physical opening balances.
- Firebase app registration and service account.
- Supabase Database Webhook and deployed Edge Function.
- Two-device end-to-end push verification, Android background restrictions and iOS APNs delivery.
- Purchase posting, payroll, full P&L close, sale returns/reversals and admin stock-adjustment RPCs.

A green CI build does not prove the remote services are connected. Record live verification separately from compile/test success.
