-- Per-invoice negotiated price overrides with immutable actor/reason snapshot.
-- Product master selling_rate_paise remains the standard/list rate.
alter table public.sale_lines
  add column if not exists standard_unit_price_paise bigint;

update public.sale_lines
set standard_unit_price_paise = unit_price_paise
where standard_unit_price_paise is null;

alter table public.sale_lines
  alter column standard_unit_price_paise set not null;

alter table public.sale_lines
  add column if not exists price_override_reason text not null default '',
  add column if not exists price_override_by uuid references auth.users(id),
  add column if not exists price_override_approved_by uuid references auth.users(id),
  add column if not exists price_override_at timestamptz;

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
  v_applied_rate bigint;
  v_available numeric(18,3);
  v_line_total bigint;
  v_override_reason text;
  v_override_by uuid;
  v_override_approved_by uuid;
  v_override_at timestamptz;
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

  -- Lock stock and validate every rate against the current product master.
  -- A negotiated rate is an invoice-only override, never a master-rate update.
  for v_line in
    select *
    from jsonb_to_recordset(p_lines) as x(
      product_sku text,
      quantity numeric,
      unit_price_paise bigint,
      price_override_reason text
    )
    order by x.product_sku
  loop
    if v_line.product_sku is null or
       v_line.quantity is null or v_line.quantity <= 0 or
       v_line.unit_price_paise is null or v_line.unit_price_paise <= 0 then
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

    v_applied_rate := v_line.unit_price_paise;
    v_override_reason := '';
    v_override_by := null;
    v_override_approved_by := null;
    v_override_at := null;

    if v_applied_rate < v_server_rate then
      if v_role not in ('owner', 'admin') then
        raise exception 'Only an owner or admin can approve a negotiated rate';
      end if;
      v_override_reason := trim(coalesce(v_line.price_override_reason, ''));
      if length(v_override_reason) < 4 then
        raise exception 'A reason is required for every negotiated rate';
      end if;
      v_override_by := v_user_id;
      v_override_approved_by := v_user_id;
      v_override_at := now();
    elsif v_applied_rate > v_server_rate then
      raise exception 'Applied rate cannot exceed the current standard rate';
    end if;

    if v_available < v_line.quantity then
      raise exception 'Insufficient stock for % (available %, requested %)',
        v_line.product_sku, v_available, v_line.quantity;
    end if;

    v_line_total := round(v_applied_rate * v_line.quantity)::bigint;
    v_total_paise := v_total_paise + v_line_total;
    v_lines := v_lines || jsonb_build_array(jsonb_build_object(
      'product_id', v_product_id,
      'product_sku', v_line.product_sku,
      'product_name', v_product_name,
      'quantity', v_line.quantity,
      'unit', v_unit,
      'unit_price_paise', v_applied_rate,
      'standard_unit_price_paise', v_server_rate,
      'price_override_reason', v_override_reason,
      'price_override_by', v_override_by,
      'price_override_approved_by', v_override_approved_by,
      'price_override_at', v_override_at,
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
      standard_unit_price_paise bigint,
      price_override_reason text,
      price_override_by uuid,
      price_override_approved_by uuid,
      price_override_at timestamptz,
      line_total_paise bigint
    )
  loop
    insert into public.sale_lines (
      organization_id, sale_id, product_id, product_sku,
      product_name, quantity, unit, unit_price_paise, line_total_paise,
      standard_unit_price_paise, price_override_reason, price_override_by,
      price_override_approved_by, price_override_at
    ) values (
      v_organization_id, v_sale_id, v_line.product_id, v_line.product_sku,
      v_line.product_name, v_line.quantity, v_line.unit,
      v_line.unit_price_paise, v_line.line_total_paise,
      v_line.standard_unit_price_paise, v_line.price_override_reason,
      v_line.price_override_by, v_line.price_override_approved_by,
      v_line.price_override_at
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
