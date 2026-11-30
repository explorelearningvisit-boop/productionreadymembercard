-- Append-only collection receipts, production posting and expense posting.
alter table public.stock_movements
  add column if not exists idempotency_key text;

create unique index if not exists stock_movements_org_idempotency_idx
  on public.stock_movements(organization_id, idempotency_key)
  where idempotency_key is not null;

alter table public.expenses
  add column if not exists idempotency_key text;

create unique index if not exists expenses_org_idempotency_idx
  on public.expenses(organization_id, idempotency_key)
  where idempotency_key is not null;

create table if not exists public.sale_payments (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id),
  sale_id uuid not null,
  amount_paise bigint not null check (amount_paise > 0),
  payment_mode text not null check (payment_mode in ('cash', 'upi', 'bank', 'cheque', 'other')),
  reference_note text not null default '',
  idempotency_key text not null,
  received_by uuid not null references auth.users(id),
  received_at timestamptz not null default now(),
  unique (organization_id, idempotency_key),
  foreign key (organization_id, sale_id)
    references public.sales(organization_id, id)
);

create table if not exists public.payment_events (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id),
  sale_id uuid not null,
  amount_paise bigint not null,
  outstanding_paise bigint not null,
  actor_user_id uuid not null references auth.users(id),
  created_at timestamptz not null default now(),
  foreign key (organization_id, sale_id)
    references public.sales(organization_id, id)
);

alter table public.sale_payments enable row level security;
alter table public.payment_events enable row level security;

create policy "members read sale payments"
  on public.sale_payments for select to authenticated
  using (organization_id = public.current_organization_id());

create policy "members read payment events"
  on public.payment_events for select to authenticated
  using (organization_id = public.current_organization_id());

create or replace function public.record_sale_payment(
  p_sale_id uuid,
  p_amount_paise bigint,
  p_payment_mode text,
  p_reference_note text,
  p_idempotency_key text
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user uuid := auth.uid();
  v_org uuid;
  v_role text;
  v_sale public.sales%rowtype;
  v_new_received bigint;
  v_new_outstanding bigint;
  v_receipt_id uuid;
begin
  select organization_id, role into v_org, v_role
  from public.profiles
  where id = v_user and is_active = true;

  if v_user is null or v_org is null then
    raise exception 'Authenticated organization membership required';
  end if;
  if v_role not in ('owner', 'admin', 'accounts_operator') then
    raise exception 'Your role cannot post customer collections';
  end if;
  if p_amount_paise is null or p_amount_paise <= 0 then
    raise exception 'Collection amount must be positive';
  end if;
  if p_payment_mode not in ('cash', 'upi', 'bank', 'cheque', 'other') then
    raise exception 'Unsupported payment mode';
  end if;
  if p_idempotency_key is null or length(trim(p_idempotency_key)) < 8 then
    raise exception 'A valid idempotency key is required';
  end if;

  perform pg_advisory_xact_lock(
    hashtextextended(v_org::text || ':receipt:' || p_idempotency_key, 0)
  );

  select * into v_sale
  from public.sales
  where organization_id = v_org and id = p_sale_id
  for update;

  if not found then raise exception 'Invoice not found'; end if;

  if exists (
    select 1 from public.sale_payments
    where organization_id = v_org and idempotency_key = p_idempotency_key
  ) then
    select id into v_receipt_id
    from public.sale_payments
    where organization_id = v_org and idempotency_key = p_idempotency_key;
    return jsonb_build_object(
      'receipt_id', v_receipt_id,
      'sale_id', p_sale_id,
      'outstanding_paise', v_sale.outstanding_paise,
      'duplicate', true
    );
  end if;

  if p_amount_paise > v_sale.outstanding_paise then
    raise exception 'Collection exceeds invoice outstanding amount';
  end if;

  insert into public.sale_payments (
    organization_id, sale_id, amount_paise, payment_mode,
    reference_note, idempotency_key, received_by
  ) values (
    v_org, p_sale_id, p_amount_paise, p_payment_mode,
    coalesce(p_reference_note, ''), p_idempotency_key, v_user
  ) returning id into v_receipt_id;

  v_new_received := v_sale.received_paise + p_amount_paise;
  v_new_outstanding := v_sale.total_paise - v_new_received;

  update public.sales
  set received_paise = v_new_received,
      payment_status = case
        when v_new_outstanding = 0 then 'paid'
        when v_new_received = 0 then 'credit'
        else 'part_paid'
      end
  where organization_id = v_org and id = p_sale_id;

  insert into public.payment_events (
    organization_id, sale_id, amount_paise, outstanding_paise, actor_user_id
  ) values (
    v_org, p_sale_id, p_amount_paise, v_new_outstanding, v_user
  );

  return jsonb_build_object(
    'receipt_id', v_receipt_id,
    'sale_id', p_sale_id,
    'received_paise', v_new_received,
    'outstanding_paise', v_new_outstanding,
    'duplicate', false
  );
end;
$$;

revoke all on function public.record_sale_payment(uuid, bigint, text, text, text) from public;
grant execute on function public.record_sale_payment(uuid, bigint, text, text, text) to authenticated;

create or replace function public.post_production_batch(
  p_batch_number text,
  p_seed_sku text,
  p_oil_sku text,
  p_khali_sku text,
  p_seed_input_kg numeric,
  p_oil_output_kg numeric,
  p_oil_output_litres numeric,
  p_khali_output_kg numeric,
  p_process_loss_kg numeric,
  p_notes text
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user uuid := auth.uid();
  v_org uuid;
  v_role text;
  v_seed_id uuid;
  v_oil_id uuid;
  v_khali_id uuid;
  v_seed_qty numeric(18,3);
  v_batch_id uuid := gen_random_uuid();
begin
  select organization_id, role into v_org, v_role
  from public.profiles
  where id = v_user and is_active = true;

  if v_user is null or v_org is null then
    raise exception 'Authenticated organization membership required';
  end if;
  if v_role not in ('owner', 'admin', 'production_supervisor') then
    raise exception 'Your role cannot post production batches';
  end if;
  if p_batch_number is null or length(trim(p_batch_number)) < 4 then
    raise exception 'A batch number is required';
  end if;
  if p_seed_input_kg is null or p_seed_input_kg <= 0 or
     p_oil_output_kg is null or p_oil_output_kg < 0 or
     p_oil_output_litres is null or p_oil_output_litres < 0 or
     p_khali_output_kg is null or p_khali_output_kg < 0 or
     p_process_loss_kg is null or p_process_loss_kg < 0 then
    raise exception 'Production quantities are invalid';
  end if;
  if abs(
    p_seed_input_kg -
    p_oil_output_kg -
    p_khali_output_kg -
    p_process_loss_kg
  ) > 0.005 then
    raise exception 'Seed input must reconcile to oil weight + khali weight + recorded process loss';
  end if;
  if p_seed_sku = p_oil_sku or p_seed_sku = p_khali_sku or p_oil_sku = p_khali_sku then
    raise exception 'Seed, oil and khali SKUs must be different';
  end if;

  perform pg_advisory_xact_lock(
    hashtextextended(v_org::text || ':batch:' || p_batch_number, 0)
  );

  if exists (
    select 1 from public.production_batches
    where organization_id = v_org and batch_number = p_batch_number
  ) then
    select id into v_batch_id
    from public.production_batches
    where organization_id = v_org and batch_number = p_batch_number;
    return jsonb_build_object('batch_id', v_batch_id, 'duplicate', true);
  end if;

  select p.id, b.available_qty into v_seed_id, v_seed_qty
  from public.products p
  join public.inventory_balances b
    on b.organization_id = p.organization_id and b.product_id = p.id
  where p.organization_id = v_org and p.sku = p_seed_sku and p.is_active
  for update of b;

  if v_seed_id is null then raise exception 'Seed inventory SKU is not configured'; end if;
  if v_seed_qty < p_seed_input_kg then
    raise exception 'Insufficient mustard seed stock';
  end if;

  select p.id into v_oil_id
  from public.products p
  join public.inventory_balances b
    on b.organization_id = p.organization_id and b.product_id = p.id
  where p.organization_id = v_org and p.sku = p_oil_sku and p.is_active
  for update of b;
  if v_oil_id is null then raise exception 'Bulk oil inventory SKU is not configured'; end if;

  select p.id into v_khali_id
  from public.products p
  join public.inventory_balances b
    on b.organization_id = p.organization_id and b.product_id = p.id
  where p.organization_id = v_org and p.sku = p_khali_sku and p.is_active
  for update of b;
  if v_khali_id is null then raise exception 'Khali inventory SKU is not configured'; end if;

  insert into public.production_batches (
    id, organization_id, batch_number, seed_input_kg, oil_output_kg,
    oil_output_litres, khali_output_kg, process_loss_kg, notes, created_by
  ) values (
    v_batch_id, v_org, p_batch_number, p_seed_input_kg, p_oil_output_kg,
    p_oil_output_litres, p_khali_output_kg, p_process_loss_kg,
    coalesce(p_notes, ''), v_user
  );

  update public.inventory_balances
  set available_qty = available_qty - p_seed_input_kg, updated_at = now()
  where organization_id = v_org and product_id = v_seed_id;

  update public.inventory_balances
  set available_qty = available_qty + p_oil_output_litres, updated_at = now()
  where organization_id = v_org and product_id = v_oil_id;

  update public.inventory_balances
  set available_qty = available_qty + p_khali_output_kg, updated_at = now()
  where organization_id = v_org and product_id = v_khali_id;

  insert into public.stock_movements (
    organization_id, product_id, movement_type, quantity_delta, unit,
    reference_type, reference_id, note, created_by, idempotency_key
  )
  select v_org, p.id, x.movement_type, x.quantity_delta, x.unit,
         'production_batch', v_batch_id, x.note, v_user,
         'batch:' || p_batch_number || ':' || x.movement_type
  from (
    values
      (p_seed_sku, 'production_use', -p_seed_input_kg, 'kg'::text, 'Seed consumed by production'),
      (p_oil_sku, 'production_in', p_oil_output_litres, 'litre'::text, 'Bulk oil output'),
      (p_khali_sku, 'production_in', p_khali_output_kg, 'kg'::text, 'Khali output')
  ) as x(sku, movement_type, quantity_delta, unit, note)
  join public.products p
    on p.organization_id = v_org and p.sku = x.sku;

  return jsonb_build_object(
    'batch_id', v_batch_id,
    'seed_input_kg', p_seed_input_kg,
    'oil_output_kg', p_oil_output_kg,
    'oil_output_litres', p_oil_output_litres,
    'khali_output_kg', p_khali_output_kg,
    'duplicate', false
  );
end;
$$;

revoke all on function public.post_production_batch(
  text, text, text, text, numeric, numeric, numeric, numeric, numeric, text
) from public;
grant execute on function public.post_production_batch(
  text, text, text, text, numeric, numeric, numeric, numeric, numeric, text
) to authenticated;

create or replace function public.record_expense(
  p_category text,
  p_description text,
  p_amount_paise bigint,
  p_paid_paise bigint,
  p_incurred_on date,
  p_idempotency_key text
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user uuid := auth.uid();
  v_org uuid;
  v_role text;
  v_expense_id uuid;
begin
  select organization_id, role into v_org, v_role
  from public.profiles
  where id = v_user and is_active = true;

  if v_user is null or v_org is null then
    raise exception 'Authenticated organization membership required';
  end if;
  if v_role not in ('owner', 'admin', 'accounts_operator', 'payroll_manager') then
    raise exception 'Your role cannot record this expense';
  end if;
  if p_amount_paise is null or p_amount_paise <= 0 or
     p_paid_paise is null or p_paid_paise < 0 or p_paid_paise > p_amount_paise then
    raise exception 'Expense and paid amounts are invalid';
  end if;
  if p_category is null or trim(p_category) = '' or
     p_description is null or trim(p_description) = '' then
    raise exception 'Expense category and description are required';
  end if;
  if p_idempotency_key is null or length(trim(p_idempotency_key)) < 8 then
    raise exception 'A valid idempotency key is required';
  end if;

  perform pg_advisory_xact_lock(
    hashtextextended(v_org::text || ':expense:' || p_idempotency_key, 0)
  );

  select id into v_expense_id
  from public.expenses
  where organization_id = v_org
    and idempotency_key = p_idempotency_key;

  if v_expense_id is not null then
    return jsonb_build_object(
      'expense_id', v_expense_id,
      'duplicate', true
    );
  end if;

  insert into public.expenses (
    organization_id, category, description, amount_paise,
    incurred_on, paid_paise, created_by, idempotency_key
  ) values (
    v_org, p_category, p_description, p_amount_paise,
    coalesce(p_incurred_on, current_date), p_paid_paise, v_user,
    p_idempotency_key
  ) returning id into v_expense_id;

  return jsonb_build_object('expense_id', v_expense_id, 'duplicate', false);
end;
$$;

revoke all on function public.record_expense(text, text, bigint, bigint, date, text) from public;
grant execute on function public.record_expense(text, text, bigint, bigint, date, text) to authenticated;

-- Device dashboards must refresh product balances immediately on production
-- and other stock movement commits, not only on sale events.
do $$
begin
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'stock_movements'
  ) then
    alter publication supabase_realtime add table public.stock_movements;
  end if;
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'payment_events'
  ) then
    alter publication supabase_realtime add table public.payment_events;
  end if;
end
$$;
