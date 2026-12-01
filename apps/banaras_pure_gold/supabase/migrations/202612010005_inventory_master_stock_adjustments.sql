-- Inventory master and auditable manual stock movements.
-- No direct balance editing is exposed to clients. All changes pass through these RPCs.

create or replace function public.create_inventory_product(
  p_sku text,
  p_name text,
  p_category text,
  p_selling_rate_paise bigint,
  p_cost_basis_paise bigint,
  p_sale_unit text,
  p_stock_unit text,
  p_opening_qty numeric,
  p_reorder_threshold numeric,
  p_is_saleable boolean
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
  v_product_id uuid := gen_random_uuid();
  v_existing public.products%rowtype;
begin
  select organization_id, role into v_org, v_role
  from public.profiles
  where id = v_user and is_active = true;

  if v_user is null or v_org is null then
    raise exception 'Authenticated organization membership required';
  end if;
  if v_role not in ('owner', 'admin') then
    raise exception 'Only owner/admin can create inventory master items';
  end if;
  if nullif(trim(p_sku), '') is null or nullif(trim(p_name), '') is null
     or nullif(trim(p_category), '') is null
     or nullif(trim(p_sale_unit), '') is null
     or nullif(trim(p_stock_unit), '') is null then
    raise exception 'SKU, name, category and units are required';
  end if;
  if p_selling_rate_paise is null or p_selling_rate_paise < 0
     or (p_cost_basis_paise is not null and p_cost_basis_paise < 0)
     or p_opening_qty is null or p_opening_qty < 0
     or p_reorder_threshold is null or p_reorder_threshold < 0 then
    raise exception 'Inventory quantities and rates must be non-negative';
  end if;

  perform pg_advisory_xact_lock(
    hashtextextended(v_org::text || ':product:' || upper(trim(p_sku)), 0)
  );

  select * into v_existing
  from public.products
  where organization_id = v_org and sku = upper(trim(p_sku));

  if found then
    raise exception 'SKU % already exists', upper(trim(p_sku));
  end if;

  insert into public.products (
    id, organization_id, sku, name, category, selling_rate_paise,
    cost_basis_paise, sale_unit, stock_unit, reorder_threshold,
    is_active, is_saleable
  ) values (
    v_product_id, v_org, upper(trim(p_sku)), trim(p_name), trim(p_category),
    p_selling_rate_paise, p_cost_basis_paise, trim(p_sale_unit),
    trim(p_stock_unit), p_reorder_threshold, true, coalesce(p_is_saleable, false)
  );

  insert into public.inventory_balances (
    organization_id, product_id, available_qty, unit
  ) values (
    v_org, v_product_id, p_opening_qty, trim(p_stock_unit)
  );

  if p_opening_qty > 0 then
    insert into public.stock_movements (
      organization_id, product_id, movement_type, quantity_delta, unit,
      reference_type, reference_id, note, created_by, idempotency_key
    ) values (
      v_org, v_product_id, 'opening', p_opening_qty, trim(p_stock_unit),
      'product_opening', v_product_id, 'Opening quantity captured at item creation',
      v_user, 'opening-' || v_product_id::text
    );
  end if;

  return jsonb_build_object(
    'product_id', v_product_id,
    'sku', upper(trim(p_sku)),
    'available_qty', p_opening_qty,
    'unit', trim(p_stock_unit),
    'duplicate', false
  );
end;
$$;

revoke all on function public.create_inventory_product(
  text, text, text, bigint, bigint, text, text, numeric, numeric, boolean
) from public;
grant execute on function public.create_inventory_product(
  text, text, text, bigint, bigint, text, text, numeric, numeric, boolean
) to authenticated;

create or replace function public.adjust_inventory_stock(
  p_product_sku text,
  p_quantity_delta numeric,
  p_reason text,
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
  v_product public.products%rowtype;
  v_balance public.inventory_balances%rowtype;
  v_movement_id uuid;
  v_new_qty numeric(18,3);
begin
  select organization_id, role into v_org, v_role
  from public.profiles
  where id = v_user and is_active = true;

  if v_user is null or v_org is null then
    raise exception 'Authenticated organization membership required';
  end if;
  if v_role not in ('owner', 'admin', 'store_operator', 'production_supervisor') then
    raise exception 'Your role cannot adjust stock';
  end if;
  if nullif(trim(p_product_sku), '') is null
     or p_quantity_delta is null or p_quantity_delta = 0
     or length(trim(coalesce(p_reason, ''))) < 4 then
    raise exception 'SKU, non-zero quantity and a reason are required';
  end if;
  if nullif(trim(p_idempotency_key), '') is null
     or length(trim(p_idempotency_key)) < 8 then
    raise exception 'A valid idempotency key is required';
  end if;

  perform pg_advisory_xact_lock(
    hashtextextended(v_org::text || ':stock:' || p_idempotency_key, 0)
  );

  select id into v_movement_id
  from public.stock_movements
  where organization_id = v_org
    and idempotency_key = p_idempotency_key;

  if v_movement_id is not null then
    select ib.* into v_balance
    from public.inventory_balances ib
    join public.products p on p.id = ib.product_id
    where ib.organization_id = v_org
      and p.sku = upper(trim(p_product_sku));
    return jsonb_build_object(
      'movement_id', v_movement_id,
      'available_qty', coalesce(v_balance.available_qty, 0),
      'duplicate', true
    );
  end if;

  select * into v_product
  from public.products
  where organization_id = v_org
    and sku = upper(trim(p_product_sku))
    and is_active = true
  for update;

  if not found then raise exception 'Inventory item not found'; end if;

  select * into v_balance
  from public.inventory_balances
  where organization_id = v_org and product_id = v_product.id
  for update;

  if not found then
    raise exception 'Inventory balance is not initialized for this SKU';
  end if;

  v_new_qty := v_balance.available_qty + p_quantity_delta;
  if v_new_qty < 0 then
    raise exception 'Stock cannot become negative. Current %, requested delta %',
      v_balance.available_qty, p_quantity_delta;
  end if;

  update public.inventory_balances
  set available_qty = v_new_qty, updated_at = now()
  where organization_id = v_org and product_id = v_product.id;

  insert into public.stock_movements (
    organization_id, product_id, movement_type, quantity_delta, unit,
    reference_type, reference_id, note, created_by, idempotency_key
  ) values (
    v_org, v_product.id, 'adjustment', p_quantity_delta, v_balance.unit,
    'manual_adjustment', v_product.id, trim(p_reason), v_user, p_idempotency_key
  ) returning id into v_movement_id;

  return jsonb_build_object(
    'movement_id', v_movement_id,
    'sku', v_product.sku,
    'previous_qty', v_balance.available_qty,
    'quantity_delta', p_quantity_delta,
    'available_qty', v_new_qty,
    'duplicate', false
  );
end;
$$;

revoke all on function public.adjust_inventory_stock(text, numeric, text, text) from public;
grant execute on function public.adjust_inventory_stock(text, numeric, text, text) to authenticated;
