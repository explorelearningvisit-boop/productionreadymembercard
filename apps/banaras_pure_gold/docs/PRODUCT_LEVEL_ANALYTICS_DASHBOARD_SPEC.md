# Product-Level Sales & Business Intelligence Dashboard Specification

**Product:** Banaras Pure Gold — Plant Intelligence  
**Target:** 360dp Android phones, portrait-first, Hindi-first, owner dashboard  
**Status:** Design and data-contract specification; not a claim of completed UI implementation.

## 1. Core interaction rule

Every important dashboard summary is a compact preview of a complete drill-down screen. Tapping a chart, KPI, product tile, alert, or financial figure opens the corresponding detail view with the same date range and filters preserved.

Do not hide essential information behind horizontal carousels or swipe-only interactions. Product analytics are vertically stacked and ordered by the selected ranking (default: highest net sales value).

## 2. Product-wise sales section

For every saleable SKU, render a vertical product block in this order:

1. Product photo / approved product artwork.
2. Product name, pack size, SKU and selling unit.
3. Quantity sold in the selected period.
4. A vertical stacked column showing the monetary value split into:
   - Green: amount received / collected.
   - Amber: outstanding / credit balance.
   - Red: returned or reversed value, shown separately and never treated as a collection.
5. Net sales value and collection / outstanding amounts as readable numeric labels.
6. Discount value, return quantity/value, and profit status (only when cost data is verified).
7. Tap target: opens SKU detail.

Product ordering options: highest net sales value, highest quantity, highest outstanding, highest discount, highest gross contribution, lowest stock. Keep units separate: bottle, pouch, jar, litre, kg, carton and bag are not interchangeable.

The photo must appear before the chart, as requested. The chart is vertical and readable without horizontal scrolling.

## 3. Example product breakdown (illustrative structure only)

- 5 Litre Jar
- 1 Litre Pouch
- 500 ml Bottle
- Loose Mustard Oil
- Mustard Khali

Each SKU shows: sold quantity, gross line value, allocated discount, returns, net sales, collected amount, outstanding amount, and cost/profit state.

All displayed figures in design mockups are fictional placeholders. Production screens must use ledger-derived values or show “Not available / pending verification”.

## 4. Financial definitions

- Gross sales: sum of posted invoice line values before invoice-level discount and returns.
- Discount: invoice discount allocated proportionally to sale lines by pre-discount line value unless an explicit line-level discount exists.
- Returns: posted sale-return / credit-note value, linked to the original SKU and invoice.
- Net sales: gross sales minus discounts minus valid returns.
- Invoice outstanding: invoice net payable less all receipts posted against that invoice.
- Collections: receipts posted in the selected date range, separate from sales created in that range.
- Product-level outstanding: if a receipt is only recorded at invoice level, allocate it to sale lines pro-rata by each line's net payable value and label the result “allocated outstanding”. Do not imply that a customer explicitly paid for a particular SKU unless line-level allocation was recorded.
- Gross contribution / product profit: net sales less the cost snapshot for the quantities sold. If cost snapshots are absent or unverified, show “Cost pending” and do not fabricate profit or loss.
- Operating profit: gross contribution less relevant operating expenses, with expense allocation method disclosed.
- Cash received is not profit. Stock valuation is not sales revenue.

## 5. Required analytics across the dashboard

### A. Owner overview
- Today's gross sales, discounts, returns, net sales, invoices and units.
- Collections today, credit sales today, total customer outstanding and overdue ageing.
- Product-wise best seller by quantity and by net sales value.
- Product-wise received vs outstanding vertical stacked bars.
- Gross contribution / loss only where verified cost snapshots exist.
- Today's production: seed input, oil output kg/litre, khali output, process loss, batch count and yield.
- Finished goods, raw seed, khali and packaging inventory as separate groups.
- Expenses by category, cash/bank balance and supplier payable.
- Alerts: low stock, overdue customers, pending supplier bills, negative/abnormal margin, production reconciliation variance.

### B. Sales analytics
- Hourly, daily, weekly, monthly, 3-month, 6-month and yearly ranges.
- Product mix by quantity and by net sales value (separate charts).
- Invoice count, average invoice value, discount rate, return rate and collection ratio.
- Payment modes: cash, UPI, bank, cheque and credit.
- Product-wise outstanding and top customers by due amount.
- Drill-down to invoice, customer, SKU and payment receipt.

### C. Profit / loss analytics
- Net sales, COGS, gross contribution, operating expenses and operating profit.
- Per-SKU contribution and margin where cost snapshots are verified.
- Discounts and returns as explicit deductions.
- Loss-making SKU and negative-margin alerts.
- Show “provisional” when inventory valuation, seed cost, packaging or conversion costs are incomplete.

### D. Production analytics
- Batch-by-batch seed input, oil output kg and litre, khali output, process loss and yield.
- Daily / weekly / monthly output trends.
- Input-output reconciliation and production target attainment.
- No automatic kg-to-litre conversion without an approved density/conversion rule.

### E. Inventory analytics
- Opening + inward + production − consumption − sales ± adjustments = closing.
- SKU stock, packaging stock, raw material, khali and by-product stock.
- Stock cover, reorder threshold, ageing, damaged stock and stock movement history.
- Tap to see every movement with actor, timestamp and reference.

### F. Discount and promotion analytics
- Total discounts given today and over selected period.
- Number of discounted invoices and customers.
- Discount by SKU, operator, customer segment and campaign.
- Campaign redemption, incremental sales and margin impact.
- Show discount separately from price override; preserve standard rate master.

## 6. Drill-down behaviour

Every summary opens a full detail page:
- 7 days → 30 days → 90 days → 6 months → 1 year.
- Date filters preserve local plant timezone (Asia/Kolkata).
- Tap a product to see its image, SKU, units, daily bars, invoice list, customer list, discounts, returns, receipts, outstanding and verified cost.
- Tap an outstanding figure to see invoice ageing and collection history.
- Tap a profit/loss figure to see the calculation bridge and source transactions.
- Tap a stock quantity to see opening, inward, production, consumption, sales, returns and adjustments.

## 7. Data model requirements / gaps to close

Existing schema already has sales, sale_lines, sale_payments, payment_events, stock_movements, production_batches, expenses, products and inventory_balances.

Before enabling cross-device product analytics:
- Query sale lines joined to sales for the full organization and date range; do not derive product mix from invoice totals alone.
- Use posted receipt records / invoice received totals for collection and outstanding calculations.
- Add immutable per-line cost snapshots at posting time (or a rigorously versioned cost ledger) before presenting realized SKU profit.
- Preserve discount allocation and return linkage to original invoice and SKU.
- Ensure realtime refresh is triggered by sale, sale-line, receipt, return and cost events.
- Add appropriate indexes and tenant-scoped RLS for any new ledger tables.
- Do not use demo/sample sales in live mode or mix device-local entries with organization-wide totals.

## 8. Visual and accessibility rules

- Portrait-first, 360dp baseline; validate 320dp, 360dp and 390dp widths.
- Vertical content flow; no critical horizontal swipe dependency.
- Product artwork first, chart directly below it.
- Green = received/positive; amber = credit/outstanding; red = loss/returns/overdue; neutral = pending/unverified.
- Do not rely on color alone: always print numeric values and labels.
- Minimum comfortable touch target 48dp; Hindi labels remain readable.
- Reduced-motion and lightweight chart fallback for low-end Android devices.
- All demo figures must be visibly marked DEMO.
