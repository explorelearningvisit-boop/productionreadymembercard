-- Banaras Pure Gold plant core schema.
-- Run with Supabase CLI against a new project before enabling live mode.
create extension if not exists pgcrypto;

create table if not exists public.organizations (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  timezone text not null default 'Asia/Kolkata',
  currency_code text not null default 'INR',
  created_at timestamptz not null default now()
);

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  organization_id uuid not null references public.organizations(id),
  display_name text not null default '',
  role text not null check (role in (
    'owner', 'admin', 'accounts_operator', 'sales_operator',
    'production_supervisor', 'store_operator', 'payroll_manager'
  )),
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

create table if not exists public.products (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id),
  sku text not null,
  name text not null,
  category text not null,
  selling_rate_paise bigint not null check (selling_rate_paise >= 0),
  cost_basis_paise bigint check (cost_basis_paise is null or cost_basis_paise >= 0),
  sale_unit text not null,
  stock_unit text not null,
  reorder_threshold numeric(18,3) not null default 0 check (reorder_threshold >= 0),
  is_active boolean not null default true,
  is_saleable boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (organization_id, sku),
  unique (organization_id, id)
);

create table if not exists public.inventory_balances (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id),
  product_id uuid not null,
  available_qty numeric(18,3) not null default 0 check (available_qty >= 0),
  unit text not null,
  updated_at timestamptz not null default now(),
  unique (organization_id, product_id),
  foreign key (organization_id, product_id)
    references public.products(organization_id, id)
);

create table if not exists public.sales (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id),
  invoice_number text not null,
  customer_name text not null default 'Walk-in customer',
  subtotal_paise bigint not null check (subtotal_paise >= 0),
  discount_paise bigint not null default 0 check (discount_paise >= 0),
  total_paise bigint not null check (total_paise > 0),
  received_paise bigint not null check (received_paise >= 0),
  outstanding_paise bigint generated always as (total_paise - received_paise) stored,
  payment_status text not null check (payment_status in ('paid', 'part_paid', 'credit')),
  created_by uuid not null references auth.users(id),
  idempotency_key text not null,
  created_at timestamptz not null default now(),
  unique (organization_id, id),
  unique (organization_id, idempotency_key),
  check (received_paise <= total_paise)
);

create table if not exists public.sale_lines (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id),
  sale_id uuid not null,
  product_id uuid not null,
  product_sku text not null,
  product_name text not null,
  quantity numeric(18,3) not null check (quantity > 0),
  unit text not null,
  unit_price_paise bigint not null check (unit_price_paise >= 0),
  line_total_paise bigint not null check (line_total_paise >= 0),
  created_at timestamptz not null default now(),
  foreign key (organization_id, sale_id)
    references public.sales(organization_id, id),
  foreign key (organization_id, product_id)
    references public.products(organization_id, id)
);

create table if not exists public.stock_movements (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id),
  product_id uuid not null,
  movement_type text not null check (movement_type in (
    'opening', 'purchase_in', 'production_in', 'production_use',
    'sale_out', 'sale_return', 'adjustment', 'transfer_in', 'transfer_out'
  )),
  quantity_delta numeric(18,3) not null,
  unit text not null,
  reference_type text not null,
  reference_id uuid,
  note text not null default '',
  created_by uuid references auth.users(id),
  created_at timestamptz not null default now(),
  foreign key (organization_id, product_id)
    references public.products(organization_id, id)
);

create table if not exists public.sale_events (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id),
  sale_id uuid not null,
  event_type text not null check (event_type = 'sale.created'),
  customer_name text not null,
  total_paise bigint not null,
  received_paise bigint not null,
  actor_user_id uuid not null references auth.users(id),
  created_at timestamptz not null default now(),
  foreign key (organization_id, sale_id)
    references public.sales(organization_id, id)
);

create table if not exists public.devices (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id),
  user_id uuid not null references auth.users(id),
  fcm_token text not null unique,
  platform text not null default 'flutter',
  last_seen_at timestamptz not null default now(),
  created_at timestamptz not null default now()
);

create table if not exists public.production_batches (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id),
  batch_number text not null,
  seed_input_kg numeric(18,3) not null check (seed_input_kg > 0),
  oil_output_kg numeric(18,3) not null check (oil_output_kg >= 0),
  oil_output_litres numeric(18,3) not null check (oil_output_litres >= 0),
  khali_output_kg numeric(18,3) not null check (khali_output_kg >= 0),
  process_loss_kg numeric(18,3) not null default 0 check (process_loss_kg >= 0),
  yield_profile_id uuid,
  notes text not null default '',
  created_by uuid not null references auth.users(id),
  created_at timestamptz not null default now(),
  unique (organization_id, batch_number),
  check (oil_output_kg + khali_output_kg + process_loss_kg <= seed_input_kg + 0.005)
);

create table if not exists public.expenses (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id),
  category text not null,
  description text not null,
  amount_paise bigint not null check (amount_paise > 0),
  incurred_on date not null default current_date,
  paid_paise bigint not null default 0 check (paid_paise >= 0),
  created_by uuid not null references auth.users(id),
  created_at timestamptz not null default now(),
  check (paid_paise <= amount_paise)
);

create table if not exists public.market_rates (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id),
  material text not null,
  rate_paise bigint not null check (rate_paise >= 0),
  unit text not null,
  effective_at timestamptz not null,
  source text not null default 'owner_entry',
  is_verified boolean not null default false,
  created_by uuid not null references auth.users(id),
  created_at timestamptz not null default now()
);

create index if not exists sales_org_created_idx
  on public.sales(organization_id, created_at desc);
create index if not exists sale_events_org_created_idx
  on public.sale_events(organization_id, created_at desc);
create index if not exists stock_movements_org_created_idx
  on public.stock_movements(organization_id, created_at desc);
create index if not exists production_batches_org_created_idx
  on public.production_batches(organization_id, created_at desc);
create index if not exists expenses_org_date_idx
  on public.expenses(organization_id, incurred_on desc);

create or replace function public.current_organization_id()
returns uuid
language sql
stable
security definer
set search_path = public
as $$
  select p.organization_id
  from public.profiles p
  where p.id = auth.uid()
    and p.is_active = true
  limit 1
$$;

create or replace function public.current_user_role()
returns text
language sql
stable
security definer
set search_path = public
as $$
  select p.role
  from public.profiles p
  where p.id = auth.uid()
    and p.is_active = true
  limit 1
$$;

alter table public.organizations enable row level security;
alter table public.profiles enable row level security;
alter table public.products enable row level security;
alter table public.inventory_balances enable row level security;
alter table public.sales enable row level security;
alter table public.sale_lines enable row level security;
alter table public.stock_movements enable row level security;
alter table public.sale_events enable row level security;
alter table public.devices enable row level security;
alter table public.production_batches enable row level security;
alter table public.expenses enable row level security;
alter table public.market_rates enable row level security;

create policy "org members can read their organization"
  on public.organizations for select to authenticated
  using (id = public.current_organization_id());

create policy "users can read their own profile"
  on public.profiles for select to authenticated
  using (id = auth.uid() or organization_id = public.current_organization_id());

create policy "members can read products"
  on public.products for select to authenticated
  using (organization_id = public.current_organization_id());

create policy "owners manage product master"
  on public.products for all to authenticated
  using (
    organization_id = public.current_organization_id()
    and public.current_user_role() in ('owner', 'admin')
  )
  with check (
    organization_id = public.current_organization_id()
    and public.current_user_role() in ('owner', 'admin')
  );

create policy "members can read inventory balances"
  on public.inventory_balances for select to authenticated
  using (organization_id = public.current_organization_id());

create policy "members can read sales"
  on public.sales for select to authenticated
  using (organization_id = public.current_organization_id());

create policy "members can read sale lines"
  on public.sale_lines for select to authenticated
  using (organization_id = public.current_organization_id());

create policy "members can read stock movements"
  on public.stock_movements for select to authenticated
  using (organization_id = public.current_organization_id());

create policy "members can read sale events"
  on public.sale_events for select to authenticated
  using (organization_id = public.current_organization_id());

create policy "users manage their own device tokens"
  on public.devices for all to authenticated
  using (
    organization_id = public.current_organization_id()
    and user_id = auth.uid()
  )
  with check (
    organization_id = public.current_organization_id()
    and user_id = auth.uid()
  );

create policy "members read production batches"
  on public.production_batches for select to authenticated
  using (organization_id = public.current_organization_id());

create policy "production roles record batches"
  on public.production_batches for insert to authenticated
  with check (
    organization_id = public.current_organization_id()
    and created_by = auth.uid()
    and public.current_user_role() in (
      'owner', 'admin', 'production_supervisor'
    )
  );

create policy "finance roles read expenses"
  on public.expenses for select to authenticated
  using (organization_id = public.current_organization_id());

create policy "finance roles record expenses"
  on public.expenses for insert to authenticated
  with check (
    organization_id = public.current_organization_id()
    and created_by = auth.uid()
    and public.current_user_role() in (
      'owner', 'admin', 'accounts_operator', 'payroll_manager'
    )
  );

create policy "members read market rates"
  on public.market_rates for select to authenticated
  using (organization_id = public.current_organization_id());

create policy "owners record market rates"
  on public.market_rates for insert to authenticated
  with check (
    organization_id = public.current_organization_id()
    and created_by = auth.uid()
    and public.current_user_role() in ('owner', 'admin', 'accounts_operator')
  );

create or replace function public.post_sale(
  p_customer_name text,
  p_received_amount_paise bigint,
  p_lines jsonb,
  p_idempotency_key text
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user_id uuid := auth.uid();
  v_organization_id uuid;
  v_role text;
  v_sale_id uuid := gen_random_uuid();
  v_total_paise bigint := 0;
  v_line record;
  v_product_id uuid;
  v_product_name text;
  v_unit text;
  v_stock_unit text;
  v_balance_unit text;
  v_server_rate bigint;
  v_available numeric(18,3);
  v_line_total bigint;
  v_lines jsonb := '[]'::jsonb;
  v_existing public.sales%rowtype;
  v_customer_name text := coalesce(nullif(trim(p_customer_name), ''), 'Walk-in customer');
  v_payment_status text;
begin
  if v_user_id is null then
    raise exception 'Authentication required';
  end if;

  select p.organization_id, p.role
    into v_organization_id, v_role
  from public.profiles p
  where p.id = v_user_id and p.is_active = true;

  if v_organization_id is null then
    raise exception 'No active organization profile is assigned to this user';
  end if;

  if v_role not in ('owner', 'admin', 'accounts_operator', 'sales_operator') then
    raise exception 'Your role cannot create sales';
  end if;

  if p_idempotency_key is null or length(trim(p_idempotency_key)) < 8 then
    raise exception 'A valid idempotency key is required';
  end if;

  perform pg_advisory_xact_lock(
    hashtextextended(v_organization_id::text || ':' || p_idempotency_key, 0)
  );

  select * into v_existing
  from public.sales s
  where s.organization_id = v_organization_id
    and s.idempotency_key = p_idempotency_key;

  if found then
    return jsonb_build_object(
      'sale_id', v_existing.id,
      'total_paise', v_existing.total_paise,
      'received_paise', v_existing.received_paise,
      'outstanding_paise', v_existing.outstanding_paise,
      'duplicate', true
    );
  end if;

  if jsonb_typeof(p_lines) <> 'array' or jsonb_array_length(p_lines) = 0 then
    raise exception 'Sale must contain at least one line';
  end if;

  -- Lock every stock balance before changing any balance. Duplicate SKUs are
  -- rejected so a duplicated cart row cannot bypass the availability check.
  for v_line in
    select *
    from jsonb_to_recordset(p_lines) as x(
      product_sku text,
      quantity numeric,
      unit_price_paise bigint
    )
    order by x.product_sku
  loop
    if v_line.product_sku is null or
       v_line.quantity is null or v_line.quantity <= 0 or
       v_line.unit_price_paise is null then
      raise exception 'A sale line is missing a valid SKU, quantity or rate';
    end if;

    if exists (
      select 1
      from jsonb_array_elements(v_lines) e
      where e->>'product_sku' = v_line.product_sku
    ) then
      raise exception 'Duplicate product SKU in one invoice: %', v_line.product_sku;
    end if;

    select p.id, p.name, p.sale_unit, p.stock_unit,
           p.selling_rate_paise, b.available_qty, b.unit
      into v_product_id, v_product_name, v_unit, v_stock_unit,
           v_server_rate, v_available, v_balance_unit
    from public.products p
    join public.inventory_balances b
      on b.organization_id = p.organization_id
     and b.product_id = p.id
    where p.organization_id = v_organization_id
      and p.sku = v_line.product_sku
      and p.is_active = true
      and p.is_saleable = true
    for update of b;

    if v_product_id is null then
      raise exception 'Product or stock balance was not found: %', v_line.product_sku;
    end if;

    if v_unit <> v_stock_unit or v_balance_unit <> v_stock_unit then
      raise exception 'Sale unit and stock unit must match. Use a separate assembly SKU for packs/cartons: %', v_line.product_sku;
    end if;

    if v_line.unit_price_paise <> v_server_rate then
      raise exception 'Product rate changed. Refresh the product list and retry: %', v_line.product_sku;
    end if;

    if v_available < v_line.quantity then
      raise exception 'Insufficient stock for % (available %, requested %)',
        v_line.product_sku, v_available, v_line.quantity;
    end if;

    v_line_total := round(v_server_rate * v_line.quantity)::bigint;
    v_total_paise := v_total_paise + v_line_total;
    v_lines := v_lines || jsonb_build_array(jsonb_build_object(
      'product_id', v_product_id,
      'product_sku', v_line.product_sku,
      'product_name', v_product_name,
      'quantity', v_line.quantity,
      'unit', v_unit,
      'unit_price_paise', v_server_rate,
      'line_total_paise', v_line_total
    ));
    v_product_id := null;
  end loop;

  if v_total_paise <= 0 then
    raise exception 'Invoice total must be greater than zero';
  end if;

  if p_received_amount_paise is null or
     p_received_amount_paise < 0 or
     p_received_amount_paise > v_total_paise then
    raise exception 'Received payment must be between zero and invoice total';
  end if;

  v_payment_status := case
    when p_received_amount_paise = v_total_paise then 'paid'
    when p_received_amount_paise = 0 then 'credit'
    else 'part_paid'
  end;

  insert into public.sales (
    id, organization_id, invoice_number, customer_name,
    subtotal_paise, discount_paise, total_paise, received_paise,
    payment_status, created_by, idempotency_key
  ) values (
    v_sale_id, v_organization_id,
    'BPG-' || to_char(now() at time zone 'Asia/Kolkata', 'YYMMDD-HH24MISS') ||
      '-' || upper(substr(replace(v_sale_id::text, '-', ''), 1, 6)),
    v_customer_name, v_total_paise, 0, v_total_paise,
    p_received_amount_paise, v_payment_status, v_user_id, p_idempotency_key
  );

  for v_line in
    select *
    from jsonb_to_recordset(v_lines) as x(
      product_id uuid,
      product_sku text,
      product_name text,
      quantity numeric,
      unit text,
      unit_price_paise bigint,
      line_total_paise bigint
    )
  loop
    insert into public.sale_lines (
      organization_id, sale_id, product_id, product_sku,
      product_name, quantity, unit, unit_price_paise, line_total_paise
    ) values (
      v_organization_id, v_sale_id, v_line.product_id, v_line.product_sku,
      v_line.product_name, v_line.quantity, v_line.unit,
      v_line.unit_price_paise, v_line.line_total_paise
    );

    update public.inventory_balances
      set available_qty = available_qty - v_line.quantity,
          updated_at = now()
    where organization_id = v_organization_id
      and product_id = v_line.product_id;

    insert into public.stock_movements (
      organization_id, product_id, movement_type, quantity_delta,
      unit, reference_type, reference_id, note, created_by
    ) values (
      v_organization_id, v_line.product_id, 'sale_out',
      -v_line.quantity, v_line.unit, 'sale', v_sale_id,
      'Stock reduced by posted sale', v_user_id
    );
  end loop;

  insert into public.sale_events (
    organization_id, sale_id, event_type, customer_name,
    total_paise, received_paise, actor_user_id
  ) values (
    v_organization_id, v_sale_id, 'sale.created', v_customer_name,
    v_total_paise, p_received_amount_paise, v_user_id
  );

  return jsonb_build_object(
    'sale_id', v_sale_id,
    'total_paise', v_total_paise,
    'received_paise', p_received_amount_paise,
    'outstanding_paise', v_total_paise - p_received_amount_paise,
    'duplicate', false
  );
end;
$$;

revoke all on function public.post_sale(text, bigint, jsonb, text) from public;
grant execute on function public.post_sale(text, bigint, jsonb, text) to authenticated;

-- Realtime is required for foreground cross-device dashboards and alerts.
do $$
begin
  if not exists (
    select 1
    from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'sale_events'
  ) then
    alter publication supabase_realtime add table public.sale_events;
  end if;
end
$$;
