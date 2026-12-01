-- Supplier master, purchase invoices, inward stock and payable receipts.
create table if not exists public.suppliers (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id),
  name text not null,
  phone text not null default '',
  address text not null default '',
  gstin text not null default '',
  is_active boolean not null default true,
  created_by uuid not null references auth.users(id),
  created_at timestamptz not null default now(),
  unique (organization_id, id)
);

create table if not exists public.purchases (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id),
  supplier_id uuid not null,
  supplier_invoice_no text not null default '',
  purchase_date date not null default current_date,
  subtotal_paise bigint not null check (subtotal_paise > 0),
  discount_paise bigint not null default 0 check (discount_paise >= 0),
  total_paise bigint not null check (total_paise > 0),
  paid_paise bigint not null default 0 check (paid_paise >= 0),
  outstanding_paise bigint generated always as (total_paise - paid_paise) stored,
  created_by uuid not null references auth.users(id),
  idempotency_key text not null,
  created_at timestamptz not null default now(),
  unique (organization_id, id),
  unique (organization_id, idempotency_key),
  foreign key (organization_id, supplier_id)
    references public.suppliers(organization_id, id),
  check (discount_paise <= subtotal_paise),
  check (paid_paise <= total_paise)
);

create table if not exists public.purchase_lines (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id),
  purchase_id uuid not null,
  product_id uuid not null,
  product_sku text not null,
  product_name text not null,
  quantity numeric(18,3) not null check (quantity > 0),
  unit text not null,
  unit_cost_paise bigint not null check (unit_cost_paise >= 0),
  line_total_paise bigint not null check (line_total_paise >= 0),
  created_at timestamptz not null default now(),
  foreign key (organization_id, purchase_id)
    references public.purchases(organization_id, id),
  foreign key (organization_id, product_id)
    references public.products(organization_id, id)
);

create table if not exists public.supplier_payments (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id),
  supplier_id uuid not null,
  purchase_id uuid not null,
  amount_paise bigint not null check (amount_paise > 0),
  payment_mode text not null check (payment_mode in ('cash', 'upi', 'bank', 'cheque', 'other')),
  reference_note text not null default '',
  idempotency_key text not null,
  received_by uuid not null references auth.users(id),
  received_at timestamptz not null default now(),
  unique (organization_id, idempotency_key),
  foreign key (organization_id, supplier_id)
    references public.suppliers(organization_id, id),
  foreign key (organization_id, purchase_id)
    references public.purchases(organization_id, id)
);

create index if not exists suppliers_org_name_idx
  on public.suppliers(organization_id, name);
create index if not exists purchases_org_date_idx
  on public.purchases(organization_id, purchase_date desc);
create index if not exists purchases_org_supplier_idx
  on public.purchases(organization_id, supplier_id, purchase_date desc);
create index if not exists purchase_lines_org_purchase_idx
  on public.purchase_lines(organization_id, purchase_id);
create index if not exists supplier_payments_org_date_idx
  on public.supplier_payments(organization_id, received_at desc);

alter table public.suppliers enable row level security;
alter table public.purchases enable row level security;
alter table public.purchase_lines enable row level security;
alter table public.supplier_payments enable row level security;

create policy "finance and store roles read suppliers"
  on public.suppliers for select to authenticated
  using (
    organization_id = public.current_organization_id()
    and public.current_user_role() in (
      'owner', 'admin', 'accounts_operator', 'store_operator'
    )
  );

create policy "finance roles read purchases"
  on public.purchases for select to authenticated
  using (
    organization_id = public.current_organization_id()
    and public.current_user_role() in (
      'owner', 'admin', 'accounts_operator', 'store_operator'
    )
  );

create policy "finance roles read purchase lines"
  on public.purchase_lines for select to authenticated
  using (
    organization_id = public.current_organization_id()
    and public.current_user_role() in (
      'owner', 'admin', 'accounts_operator', 'store_operator'
    )
  );

create policy "finance roles read supplier payments"
  on public.supplier_payments for select to authenticated
  using (
    organization_id = public.current_organization_id()
    and public.current_user_role() in ('owner', 'admin', 'accounts_operator')
  );

create or replace function public.create_supplier(
  p_name text,
  p_phone text,
  p_address text,
  p_gstin text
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
  v_id uuid := gen_random_uuid();
begin
  select organization_id, role into v_org, v_role
  from public.profiles where id = v_user and is_active = true;
  if v_user is null or v_org is null then
    raise exception 'Authenticated organization membership required';
  end if;
  if v_role not in ('owner', 'admin', 'accounts_operator', 'store_operator') then
    raise exception 'Your role cannot create suppliers';
  end if;
  if length(trim(coalesce(p_name, ''))) < 2 then
    raise exception 'Supplier name is required';
  end if;

  insert into public.suppliers (
    id, organization_id, name, phone, address, gstin, created_by
  ) values (
    v_id, v_org, trim(p_name), coalesce(trim(p_phone), ''),
    coalesce(trim(p_address), ''), coalesce(trim(p_gstin), ''), v_user
  );

  return jsonb_build_object('supplier_id', v_id, 'name', trim(p_name));
end;
$$;

revoke all on function public.create_supplier(text, text, text, text) from public;
grant execute on function public.create_supplier(text, text, text, text) to authenticated;

create or replace function public.post_purchase(
  p_supplier_id uuid,
  p_supplier_invoice_no text,
  p_purchase_date date,
  p_discount_paise bigint,
  p_paid_paise bigint,
  p_lines jsonb,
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
  v_purchase_id uuid := gen_random_uuid();
  v_line record;
  v_product public.products%rowtype;
  v_balance public.inventory_balances%rowtype;
  v_line_total bigint;
  v_subtotal bigint := 0;
  v_total bigint;
  v_supplier_name text;
  v_line_number integer := 0;
  v_existing public.purchases%rowtype;
begin
  select organization_id, role into v_org, v_role
  from public.profiles where id = v_user and is_active = true;
  if v_user is null or v_org is null then
    raise exception 'Authenticated organization membership required';
  end if;
  if v_role not in ('owner', 'admin', 'accounts_operator', 'store_operator') then
    raise exception 'Your role cannot post purchases';
  end if;
  if p_idempotency_key is null or length(trim(p_idempotency_key)) < 8 then
    raise exception 'A valid idempotency key is required';
  end if;
  if p_discount_paise is null or p_discount_paise < 0 or
     p_paid_paise is null or p_paid_paise < 0 then
    raise exception 'Purchase discount and paid amount must be non-negative';
  end if;
  if jsonb_typeof(p_lines) <> 'array' or jsonb_array_length(p_lines) = 0 then
    raise exception 'Purchase must contain at least one item';
  end if;

  perform pg_advisory_xact_lock(
    hashtextextended(v_org::text || ':purchase:' || p_idempotency_key, 0)
  );

  select * into v_existing from public.purchases
  where organization_id = v_org and idempotency_key = p_idempotency_key;
  if found then
    return jsonb_build_object(
      'purchase_id', v_existing.id,
      'total_paise', v_existing.total_paise,
      'outstanding_paise', v_existing.outstanding_paise,
      'duplicate', true
    );
  end if;

  select name into v_supplier_name
  from public.suppliers
  where organization_id = v_org and id = p_supplier_id and is_active = true;
  if v_supplier_name is null then raise exception 'Supplier not found or inactive'; end if;

  for v_line in
    select *
    from jsonb_to_recordset(p_lines) as x(
      product_sku text,
      quantity numeric,
      unit_cost_paise bigint,
      unit text
    )
    order by x.product_sku
  loop
    if nullif(trim(v_line.product_sku), '') is null or
       v_line.quantity is null or v_line.quantity <= 0 or
       v_line.unit_cost_paise is null or v_line.unit_cost_paise < 0 then
      raise exception 'A purchase line has invalid SKU, quantity or cost';
    end if;

    select * into v_product
    from public.products
    where organization_id = v_org
      and sku = upper(trim(v_line.product_sku))
      and is_active = true
    for update;
    if not found then raise exception 'Unknown inventory SKU: %', v_line.product_sku; end if;

    select * into v_balance
    from public.inventory_balances
    where organization_id = v_org and product_id = v_product.id
    for update;
    if not found then raise exception 'Inventory balance missing for SKU: %', v_line.product_sku; end if;

    if v_line.unit <> v_product.stock_unit or v_balance.unit <> v_product.stock_unit then
      raise exception 'Purchase unit must match stock unit for SKU %', v_line.product_sku;
    end if;

    v_line_total := round(v_line.quantity * v_line.unit_cost_paise)::bigint;
    v_subtotal := v_subtotal + v_line_total;
  end loop;

  v_total := v_subtotal - p_discount_paise;
  if v_total <= 0 then raise exception 'Purchase total must be positive'; end if;
  if p_paid_paise > v_total then raise exception 'Payment cannot exceed purchase total'; end if;

  insert into public.purchases (
    id, organization_id, supplier_id, supplier_invoice_no, purchase_date,
    subtotal_paise, discount_paise, total_paise, paid_paise,
    created_by, idempotency_key
  ) values (
    v_purchase_id, v_org, p_supplier_id, coalesce(trim(p_supplier_invoice_no), ''),
    coalesce(p_purchase_date, current_date), v_subtotal, p_discount_paise,
    v_total, p_paid_paise, v_user, p_idempotency_key
  );

  v_line_number := 0;
  for v_line in
    select *
    from jsonb_to_recordset(p_lines) as x(
      product_sku text,
      quantity numeric,
      unit_cost_paise bigint,
      unit text
    )
    order by x.product_sku
  loop
    v_line_number := v_line_number + 1;
    select * into v_product
    from public.products
    where organization_id = v_org and sku = upper(trim(v_line.product_sku))
    for update;

    v_line_total := round(v_line.quantity * v_line.unit_cost_paise)::bigint;

    insert into public.purchase_lines (
      organization_id, purchase_id, product_id, product_sku, product_name,
      quantity, unit, unit_cost_paise, line_total_paise
    ) values (
      v_org, v_purchase_id, v_product.id, v_product.sku, v_product.name,
      v_line.quantity, v_product.stock_unit, v_line.unit_cost_paise, v_line_total
    );

    update public.inventory_balances
    set available_qty = available_qty + v_line.quantity,
        updated_at = now()
    where organization_id = v_org and product_id = v_product.id;

    insert into public.stock_movements (
      organization_id, product_id, movement_type, quantity_delta, unit,
      reference_type, reference_id, note, created_by, idempotency_key
    ) values (
      v_org, v_product.id, 'purchase_in', v_line.quantity, v_product.stock_unit,
      'purchase', v_purchase_id, 'Purchase inward · ' || v_supplier_name,
      v_user, 'purchase-' || v_purchase_id::text || '-' || v_product.sku || '-' || v_line_number::text
    );
  end loop;

  if p_paid_paise > 0 then
    insert into public.supplier_payments (
      organization_id, supplier_id, purchase_id, amount_paise,
      payment_mode, reference_note, idempotency_key, received_by
    ) values (
      v_org, p_supplier_id, v_purchase_id, p_paid_paise,
      'other', 'Paid at purchase posting', 'purchase-paid-' || v_purchase_id::text, v_user
    );
  end if;

  return jsonb_build_object(
    'purchase_id', v_purchase_id,
    'supplier_name', v_supplier_name,
    'total_paise', v_total,
    'paid_paise', p_paid_paise,
    'outstanding_paise', v_total - p_paid_paise,
    'duplicate', false
  );
end;
$$;

revoke all on function public.post_purchase(uuid, text, date, bigint, bigint, jsonb, text) from public;
grant execute on function public.post_purchase(uuid, text, date, bigint, bigint, jsonb, text) to authenticated;

create or replace function public.record_supplier_payment(
  p_purchase_id uuid,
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
  v_purchase public.purchases%rowtype;
  v_payment_id uuid;
  v_new_paid bigint;
begin
  select organization_id, role into v_org, v_role
  from public.profiles where id = v_user and is_active = true;
  if v_user is null or v_org is null then raise exception 'Authenticated organization membership required'; end if;
  if v_role not in ('owner', 'admin', 'accounts_operator') then
    raise exception 'Your role cannot record supplier payments';
  end if;
  if p_amount_paise is null or p_amount_paise <= 0 then raise exception 'Payment must be positive'; end if;
  if p_payment_mode not in ('cash', 'upi', 'bank', 'cheque', 'other') then raise exception 'Unsupported payment mode'; end if;
  if p_idempotency_key is null or length(trim(p_idempotency_key)) < 8 then raise exception 'A valid idempotency key is required'; end if;

  perform pg_advisory_xact_lock(hashtextextended(v_org::text || ':supplier-payment:' || p_idempotency_key, 0));

  select id into v_payment_id
  from public.supplier_payments
  where organization_id = v_org and idempotency_key = p_idempotency_key;
  if v_payment_id is not null then
    return jsonb_build_object('payment_id', v_payment_id, 'duplicate', true);
  end if;

  select * into v_purchase
  from public.purchases
  where organization_id = v_org and id = p_purchase_id
  for update;
  if not found then raise exception 'Purchase invoice not found'; end if;
  if p_amount_paise > v_purchase.outstanding_paise then raise exception 'Payment exceeds supplier outstanding'; end if;

  update public.purchases
  set paid_paise = paid_paise + p_amount_paise
  where organization_id = v_org and id = p_purchase_id
  returning * into v_purchase;

  insert into public.supplier_payments (
    organization_id, supplier_id, purchase_id, amount_paise,
    payment_mode, reference_note, idempotency_key, received_by
  ) values (
    v_org, v_purchase.supplier_id, p_purchase_id, p_amount_paise,
    p_payment_mode, coalesce(p_reference_note, ''), p_idempotency_key, v_user
  ) returning id into v_payment_id;

  return jsonb_build_object(
    'payment_id', v_payment_id,
    'purchase_id', p_purchase_id,
    'paid_paise', v_purchase.paid_paise,
    'outstanding_paise', v_purchase.outstanding_paise,
    'duplicate', false
  );
end;
$$;

revoke all on function public.record_supplier_payment(uuid, bigint, text, text, text) from public;
grant execute on function public.record_supplier_payment(uuid, bigint, text, text, text) to authenticated;
