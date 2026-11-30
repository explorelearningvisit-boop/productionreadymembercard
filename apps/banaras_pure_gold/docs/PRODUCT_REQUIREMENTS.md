# Product Requirements — Banaras Pure Gold Plant Intelligence

## Business problem
Replace fragmented manual/computer entries with one daily operational ledger for a mustard-oil plant serving Varanasi and nearby districts. Owner needs sales, oil/khali production, stock, market-rate movement, daily expenses, payroll, P&L and hourly-to-yearly trends.

## Roles
Owner; accounts operator; production supervisor; store operator; sales operator; HR/payroll manager.

## Modules
1. Overview: daily sales/collections, oil output, khali output, operating expenses, provisional contribution, alerts and activity.
2. Production: batch/shift, seed input kg, oil output kg/litre, khali output kg, process loss, yield and notes.
3. Sales: SKU/loose invoices, customer, quantity/unit/rate/discount, tax config, payment mode, returns and timestamp.
4. Khali: opening, production, adjustments, buyer, per-kg rate, sales and closing stock.
5. Market rates: dated mustard seed, oil and khali prices with source, effective date and movement.
6. Expenses: electricity, labour, engineer/technician, salaries, transport, packaging, maintenance, rent and miscellaneous.
7. P&L: oil/khali revenue, seed/packaging/conversion/power/labour/payroll/maintenance/overhead cost, stock valuation and provisional/final status.
8. Inventory: seed, crude/filtered oil, finished SKUs, khali and packaging movements.
9. Staff/payroll: roles, attendance, salary, overtime, advances, deductions and payment.
10. Analytics: hourly/daily/weekly/monthly/6-month/yearly filters and comparisons.
11. Reports: date-wise summaries, CSV/PDF/print, reconciliation and audit.
12. Settings: product/rate masters, units, yield profiles, shifts, roles and approvals.

## Domain invariants
- Oil and khali are separate outputs, stock ledgers and revenue streams.
- Yield assumptions are configurable/effective-dated by seed variety and process/batch.
- Weight and volume are not interchangeable without a recorded density/conversion rule.
- Loose oil by kg and litre are distinct units.
- Invoice != receipt; support credit, part payment and outstanding.
- Cash flow != accrual profit; COGS uses consumed seed and inventory valuation, not simply today's market rate.
- Khali revenue is counted once; never double-count stock valuation and sale revenue.
- Reconcile opening + inward + production - consumption - sales - adjustments = closing.
- Keep immutable audit history; corrections use reversals.
- Demo and unverified market rates must be labelled.
