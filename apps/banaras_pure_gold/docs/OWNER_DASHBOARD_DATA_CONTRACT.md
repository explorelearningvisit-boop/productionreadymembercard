# Owner Dashboard — Data Contract

## Visual reference

The user-approved reference is the portrait screenshot supplied on 1 December 2026. The UI follows its hierarchy: branded factory header; date and sync state; sales/profit/production/stock KPIs; credit and collections; product-wise sales; sales distribution; sales/collection/outstanding trend; market rates; quick actions; promotional banner; bottom navigation.

The Flutter screen reflows panels vertically at phone width. It does not require horizontal swipes to discover important data.

## Live source mapping

- Daily sales value: committed sales and their invoice totals.
- Daily collected: sale receipts / committed invoice received amount.
- Daily outstanding: invoice total less received amount.
- Product-wise sales: sales joined to sale_lines for the selected organization and date range.
- Invoice-level discount: allocated to sale lines proportionally by pre-discount line value.
- Product-level received and outstanding: invoice-level received amount allocated proportionally to each discounted line's net value; the UI labels this as allocated.
- Finished goods stock: product catalog and inventory balance snapshot.
- Production outputs: production register values; oil remains in litres and weight remains in kg.
- Customer receivables: posted outstanding sales invoices.

## Explicitly unavailable / not fabricated

- Return / refund value is not included in product mix until return records are linked to original invoice and SKU.
- Live product profit is not shown as realized profit until immutable per-line cost snapshots or a validated cost ledger are available.
- Supplier payables, cash/bank balances, full packaging inventory and bag counts are not inferred from finished-goods stock.
- Market prices are not guessed from retail selling prices; the mustard-seed / oil / khali market rate register must be configured and dated.
- The current local-only demo store must not be presented as organization-wide live data.

## Chart semantics

- Product card image appears before its vertical value bar.
- Green segment: amount received (allocated).
- Mustard/amber segment: invoice outstanding (allocated).
- Discount is shown as a separate amount after proportional invoice-level allocation.
- Returns are not represented as zero; they are explicitly marked unavailable until return-ledger integration.
- Product ordering defaults to highest net sales value.
- Sales trend supports 7, 30, 90, 180 and 365 day views; long ranges are bucketed to remain legible on small phones.
- Each summary is a tap target for its detail route / module.

## Profit integrity

Gross sales, discounts, returns, net sales, receipts, credit and expenses are distinct measures. Cash received is not profit. Stock valuation is not revenue. Final operating profit requires COGS based on consumed input and inventory valuation, packaging, conversion, labour, power and overhead expenses.

The Owner Dashboard shows a provisional / pending state when those costs are not verified.
