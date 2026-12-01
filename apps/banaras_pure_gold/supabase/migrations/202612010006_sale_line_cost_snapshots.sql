-- Immutable sale-time cost snapshot for SKU-level gross contribution.
-- Existing invoices remain NULL: their historical consumed cost is not reconstructable.

alter table public.sale_lines
  add column if not exists unit_cost_paise_at_sale bigint
    check (unit_cost_paise_at_sale is null or unit_cost_paise_at_sale >= 0),
  add column if not exists cost_snapshot_at timestamptz;

create or replace function public.capture_sale_line_cost_snapshot()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_cost bigint;
begin
  if new.unit_cost_paise_at_sale is null then
    select p.cost_basis_paise into v_cost
    from public.products p
    where p.organization_id = new.organization_id
      and p.id = new.product_id;

    new.unit_cost_paise_at_sale := v_cost;
    if v_cost is not null then
      new.cost_snapshot_at := now();
    end if;
  end if;
  return new;
end;
$$;

drop trigger if exists sale_line_cost_snapshot_before_insert on public.sale_lines;
create trigger sale_line_cost_snapshot_before_insert
before insert on public.sale_lines
for each row execute function public.capture_sale_line_cost_snapshot();

comment on column public.products.cost_basis_paise is
  'Current cost per sale_unit, in paise. Configure only from verified cost master.';
comment on column public.sale_lines.unit_cost_paise_at_sale is
  'Immutable product cost per sale unit captured at invoice posting. NULL means historical cost is unknown.';
comment on column public.sale_lines.cost_snapshot_at is
  'Time at which the sale-time unit cost was captured. Never backfilled from current rates.';
