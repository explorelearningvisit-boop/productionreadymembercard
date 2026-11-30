-- Route high-impact ledger writes through validated atomic RPC functions.
-- Direct client inserts could bypass the stock/cost/audit transaction boundary.
drop policy if exists "finance roles record expenses" on public.expenses;
drop policy if exists "production roles record batches" on public.production_batches;

-- Do not allow clients to create their own sale/receipt event rows.
-- sale_events, payment_events and stock_movements remain read-only to app clients.
-- Functions run as the trusted database owner after auth.uid()/role/tenant checks.

-- Explicit database grants remain narrow even if a future permissive policy is
-- accidentally introduced.
revoke insert, update, delete on public.sales from authenticated;
revoke insert, update, delete on public.sale_lines from authenticated;
revoke insert, update, delete on public.sale_events from authenticated;
revoke insert, update, delete on public.payment_events from authenticated;
revoke insert, update, delete on public.sale_payments from authenticated;
revoke insert, update, delete on public.stock_movements from authenticated;
revoke insert, update, delete on public.inventory_balances from authenticated;
revoke insert, update, delete on public.production_batches from authenticated;
revoke insert, update, delete on public.expenses from authenticated;

grant select on public.sales to authenticated;
grant select on public.sale_lines to authenticated;
grant select on public.sale_events to authenticated;
grant select on public.payment_events to authenticated;
grant select on public.sale_payments to authenticated;
grant select on public.stock_movements to authenticated;
grant select on public.inventory_balances to authenticated;
grant select on public.production_batches to authenticated;
grant select on public.expenses to authenticated;

-- Product setup is deliberately owner/admin controlled.
revoke insert, update, delete on public.products from authenticated;
grant select on public.products to authenticated;

-- Rates may be entered by finance/owner roles only through the current role
-- policy; future rate approval workflow will replace direct writes with RPC.
