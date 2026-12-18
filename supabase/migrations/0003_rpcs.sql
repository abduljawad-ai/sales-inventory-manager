-- ShopStock — server functions for Demo 1 (plan section 9)
-- All are security definer, set search_path = public, and check is_staff() / is_admin() first.

-- ---------------------------------------------------------------------------
-- record_sale (v1) — plan section 9 reference implementation
-- ---------------------------------------------------------------------------
create or replace function record_sale(
  p_client_ref        uuid,
  p_customer_name     text,
  p_customer_phone    text,
  p_payment_method_id uuid,
  p_note              text,
  p_items             jsonb      -- [{"product_id":"…","qty":1,"unit_price":3500}, …]
) returns uuid
language plpgsql security definer set search_path = public as $$
declare
  v_sale_id uuid;
  v_item    jsonb;
  v_prod    products%rowtype;
  v_item_id uuid;
  v_qty     int;
  v_price   numeric(12,2);
  v_total   numeric(12,2) := 0;
begin
  if not is_staff() then raise exception 'not allowed'; end if;

  -- Idempotency: same client_ref → return the existing sale (safe retries)
  select id into v_sale_id from sales where client_ref = p_client_ref;
  if v_sale_id is not null then return v_sale_id; end if;

  if p_items is null or jsonb_array_length(p_items) = 0 then
    raise exception 'sale needs at least one item';
  end if;

  -- Pre-compute total so the sales row is complete on INSERT (webhook fires once, with real data)
  for v_item in select * from jsonb_array_elements(p_items) loop
    v_total := v_total + (v_item->>'qty')::int * (v_item->>'unit_price')::numeric;
  end loop;

  insert into sales (client_ref, sold_by, customer_name, customer_phone,
                     payment_method_id, total, note)
  values (p_client_ref, auth.uid(), nullif(trim(p_customer_name), ''),
          nullif(trim(p_customer_phone), ''), p_payment_method_id, v_total, p_note)
  returning id into v_sale_id;

  for v_item in select * from jsonb_array_elements(p_items) loop
    v_qty   := (v_item->>'qty')::int;
    v_price := (v_item->>'unit_price')::numeric;

    select * into v_prod from products
      where id = (v_item->>'product_id')::uuid and active
      for update;                                   -- row lock: no double-selling
    if not found then raise exception 'product not found or inactive'; end if;
    if v_prod.qty < v_qty then
      raise exception 'insufficient stock for %', v_prod.name;
    end if;

    update products set qty = qty - v_qty, updated_at = now() where id = v_prod.id;

    insert into sale_items (sale_id, product_id, product_name, qty, unit_price, list_price)
    values (v_sale_id, v_prod.id, v_prod.name, v_qty, v_price, v_prod.sale_price)
    returning id into v_item_id;

    insert into sale_item_costs (sale_item_id, unit_cost)
    select v_item_id, coalesce((select cost_price from product_costs where product_id = v_prod.id), 0);

    insert into stock_movements (product_id, delta, qty_after, reason, sale_id, created_by)
    values (v_prod.id, -v_qty, v_prod.qty - v_qty, 'sale', v_sale_id, auth.uid());
  end loop;

  return v_sale_id;
end $$;

-- ---------------------------------------------------------------------------
-- void_sale — admin cancels a sale: restores stock exactly once
-- ---------------------------------------------------------------------------
create or replace function void_sale(p_sale_id uuid, p_reason text)
returns void
language plpgsql security definer set search_path = public as $$
declare
  v_sale     sales%rowtype;
  v_item     record;
  v_qty_after int;
begin
  if not is_admin() then raise exception 'not allowed'; end if;
  if nullif(trim(p_reason), '') is null then
    raise exception 'Please say why this sale is cancelled.';
  end if;

  select * into v_sale from sales where id = p_sale_id for update;
  if not found then raise exception 'Sale not found.'; end if;
  if v_sale.voided then raise exception 'This sale is already cancelled.'; end if;

  for v_item in
    select si.product_id, si.qty, si.product_name, p.track_mode
    from sale_items si join products p on p.id = si.product_id
    where si.sale_id = p_sale_id
  loop
    select qty into v_qty_after from products where id = v_item.product_id for update;
    if not found then raise exception 'Product not found.'; end if;

    v_qty_after := v_qty_after + v_item.qty;
    if v_item.track_mode = 'unit' and v_qty_after > 1 then
      raise exception 'This phone is already in stock. Fix the stock count instead.';
    end if;

    update products set qty = v_qty_after, updated_at = now() where id = v_item.product_id;

    insert into stock_movements (product_id, delta, qty_after, reason, sale_id, note, created_by)
    values (v_item.product_id, v_item.qty, v_qty_after, 'sale_void', p_sale_id,
            nullif(trim(p_reason), ''), auth.uid());
  end loop;

  update sales
    set voided = true, voided_by = auth.uid(), voided_at = now(), void_reason = trim(p_reason)
    where id = p_sale_id;
end $$;

-- ---------------------------------------------------------------------------
-- save_product — create or update a product + its cost (admin only)
-- p_fields keys: name, category_id, track_mode, brand, compatible_models, condition,
--                imei, sale_price, low_stock_threshold, shelf_location,
--                image_path, thumb_path, notes
-- On update, only keys present in p_fields are changed. p_cost = null keeps the cost.
-- ---------------------------------------------------------------------------
create or replace function save_product(
  p_id          uuid,
  p_fields      jsonb,
  p_cost        numeric,
  p_initial_qty int
) returns uuid
language plpgsql security definer set search_path = public as $$
declare
  v_id       uuid;
  v_existing products%rowtype;
  v_name     text;
  v_track    track_mode;
  v_mode     text;
  v_price    numeric(12,2);
  v_threshold int;
  v_cond     text;
  v_imei     text;
  v_qty      int;
begin
  if not is_admin() then raise exception 'not allowed'; end if;
  if p_fields is null then raise exception 'Product details are missing.'; end if;

  if p_id is null then
    -- Create ------------------------------------------------------------
    v_name := nullif(trim(p_fields->>'name'), '');
    if v_name is null then raise exception 'Please enter a product name.'; end if;

    v_mode := coalesce(nullif(p_fields->>'track_mode', ''), 'quantity');
    if v_mode not in ('quantity', 'unit') then raise exception 'Please choose a valid product type.'; end if;
    v_track := v_mode::track_mode;

    v_price := coalesce((p_fields->>'sale_price')::numeric, 0);
    if v_price < 0 then raise exception 'Selling price cannot be less than 0.'; end if;

    v_threshold := coalesce((p_fields->>'low_stock_threshold')::int, 2);
    if v_threshold < 0 then raise exception 'Low-stock level cannot be less than 0.'; end if;

    v_cond := coalesce(nullif(p_fields->>'condition', ''), 'new');
    if v_cond not in ('new', 'used', 'refurbished') then raise exception 'Please choose a valid condition.'; end if;

    if v_track = 'unit' then
      v_qty  := 1;
      v_imei := nullif(trim(p_fields->>'imei'), '');
      if v_imei is not null and exists (select 1 from products where imei = v_imei) then
        raise exception 'That IMEI number is already used by another phone.';
      end if;
    else
      v_qty  := coalesce(p_initial_qty, 0);
      if v_qty < 0 then raise exception 'How many in stock cannot be less than 0.'; end if;
      v_imei := null;
    end if;

    insert into products (name, category_id, track_mode, brand, compatible_models,
                          condition, imei, sale_price, qty, low_stock_threshold,
                          shelf_location, image_path, thumb_path, notes, created_by)
    values (v_name,
            nullif(p_fields->>'category_id', '')::uuid,
            v_track,
            nullif(trim(p_fields->>'brand'), ''),
            nullif(trim(p_fields->>'compatible_models'), ''),
            v_cond, v_imei, v_price, v_qty, v_threshold,
            nullif(trim(p_fields->>'shelf_location'), ''),
            nullif(p_fields->>'image_path', ''),
            nullif(p_fields->>'thumb_path', ''),
            nullif(trim(p_fields->>'notes'), ''),
            auth.uid())
    returning id into v_id;

    insert into product_costs (product_id, cost_price)
    values (v_id, coalesce(p_cost, 0))
    on conflict (product_id) do update set cost_price = excluded.cost_price;

    insert into stock_movements (product_id, delta, qty_after, reason, note, created_by)
    values (v_id, v_qty, v_qty, 'initial', 'Product created', auth.uid());

    return v_id;
  end if;

  -- Update --------------------------------------------------------------
  select * into v_existing from products where id = p_id for update;
  if not found then raise exception 'Product not found.'; end if;

  v_track := v_existing.track_mode;
  if p_fields ? 'track_mode' then
    v_mode := coalesce(nullif(p_fields->>'track_mode', ''), v_existing.track_mode::text);
    if v_mode not in ('quantity', 'unit') then raise exception 'Please choose a valid product type.'; end if;
    v_track := v_mode::track_mode;
    if v_track = 'unit' and v_existing.qty > 1 then
      raise exception 'Set stock to 1 first, then mark it as one phone.';
    end if;
  end if;

  if p_fields ? 'name' then
    v_name := nullif(trim(p_fields->>'name'), '');
    if v_name is null then raise exception 'Please enter a product name.'; end if;
  else
    v_name := v_existing.name;
  end if;

  if p_fields ? 'sale_price' then
    v_price := (p_fields->>'sale_price')::numeric;
    if v_price < 0 then raise exception 'Selling price cannot be less than 0.'; end if;
  else
    v_price := v_existing.sale_price;
  end if;

  if p_fields ? 'low_stock_threshold' then
    v_threshold := (p_fields->>'low_stock_threshold')::int;
    if v_threshold < 0 then raise exception 'Low-stock level cannot be less than 0.'; end if;
  else
    v_threshold := v_existing.low_stock_threshold;
  end if;

  if p_fields ? 'condition' then
    v_cond := p_fields->>'condition';
    if v_cond not in ('new', 'used', 'refurbished') then raise exception 'Please choose a valid condition.'; end if;
  else
    v_cond := v_existing.condition;
  end if;

  if p_fields ? 'imei' then
    v_imei := nullif(trim(p_fields->>'imei'), '');
  else
    v_imei := v_existing.imei;
  end if;
  if v_track = 'quantity' then
    v_imei := null;
  end if;
  if v_imei is not null and exists (select 1 from products where imei = v_imei and id <> p_id) then
    raise exception 'That IMEI number is already used by another phone.';
  end if;

  update products set
    name = v_name,
    category_id = case when p_fields ? 'category_id'
                       then nullif(p_fields->>'category_id', '')::uuid
                       else category_id end,
    track_mode = v_track,
    brand = case when p_fields ? 'brand'
                 then nullif(trim(p_fields->>'brand'), '') else brand end,
    compatible_models = case when p_fields ? 'compatible_models'
                             then nullif(trim(p_fields->>'compatible_models'), '')
                             else compatible_models end,
    condition = v_cond,
    imei = v_imei,
    sale_price = v_price,
    low_stock_threshold = v_threshold,
    shelf_location = case when p_fields ? 'shelf_location'
                          then nullif(trim(p_fields->>'shelf_location'), '')
                          else shelf_location end,
    image_path = case when p_fields ? 'image_path'
                      then nullif(p_fields->>'image_path', '') else image_path end,
    thumb_path = case when p_fields ? 'thumb_path'
                      then nullif(p_fields->>'thumb_path', '') else thumb_path end,
    notes = case when p_fields ? 'notes'
                 then nullif(trim(p_fields->>'notes'), '') else notes end,
    updated_at = now()
  where id = p_id;

  if p_cost is not null then
    insert into product_costs (product_id, cost_price)
    values (p_id, p_cost)
    on conflict (product_id) do update set cost_price = excluded.cost_price;
  end if;

  return p_id;
end $$;

-- ---------------------------------------------------------------------------
-- adjust_stock — Add stock / Fix count / Damage (admin only)
-- ---------------------------------------------------------------------------
create or replace function adjust_stock(
  p_product_id uuid,
  p_delta      integer,
  p_reason     movement_reason,
  p_note       text
) returns void
language plpgsql security definer set search_path = public as $$
declare
  v_prod      products%rowtype;
  v_qty_after int;
begin
  if not is_admin() then raise exception 'not allowed'; end if;
  if p_delta is null or p_delta = 0 then
    raise exception 'Please enter a stock change.';
  end if;
  if p_reason not in ('restock', 'adjustment', 'damage') then
    raise exception 'Please choose why the stock changed.';
  end if;

  select * into v_prod from products where id = p_product_id for update;
  if not found then raise exception 'Product not found.'; end if;

  v_qty_after := v_prod.qty + p_delta;
  if v_qty_after < 0 then
    raise exception 'Not enough stock for %.', v_prod.name;
  end if;
  if v_prod.track_mode = 'unit' and v_qty_after > 1 then
    raise exception 'A single phone can only have 1 in stock.';
  end if;

  update products set qty = v_qty_after, updated_at = now() where id = p_product_id;

  insert into stock_movements (product_id, delta, qty_after, reason, note, created_by)
  values (p_product_id, p_delta, v_qty_after, p_reason, nullif(trim(p_note), ''), auth.uid());
end $$;

-- ---------------------------------------------------------------------------
-- set_product_active — Hide product / show it again (admin only)
-- ---------------------------------------------------------------------------
create or replace function set_product_active(p_id uuid, p_active boolean)
returns void
language plpgsql security definer set search_path = public as $$
begin
  if not is_admin() then raise exception 'not allowed'; end if;

  update products set active = coalesce(p_active, false), updated_at = now() where id = p_id;
  if not found then raise exception 'Product not found.'; end if;
end $$;

-- ---------------------------------------------------------------------------
-- dashboard_summary — Home tiles + splits for a date range (admin only)
-- p_from inclusive, p_to exclusive (client sends shop-timezone boundaries)
-- ---------------------------------------------------------------------------
create or replace function dashboard_summary(p_from timestamptz, p_to timestamptz)
returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare
  v_result jsonb;
begin
  if not is_admin() then raise exception 'not allowed'; end if;

  with s as (
    select s.id, s.total, s.payment_method_id, s.sold_by
    from sales s
    where not s.voided and s.created_at >= p_from and s.created_at < p_to
  ),
  totals as (
    select coalesce(sum(total), 0)::numeric(14,2) as total_sales,
           count(*)::int as sale_count
    from s
  ),
  profit as (
    select coalesce(sum((si.unit_price - coalesce(sic.unit_cost, 0)) * si.qty), 0)::numeric(14,2) as profit
    from sale_items si
    join s on s.id = si.sale_id
    left join sale_item_costs sic on sic.sale_item_id = si.id
  ),
  by_pay as (
    select coalesce(jsonb_agg(jsonb_build_object(
             'payment_method_id', pm.id,
             'name', pm.name,
             'total', coalesce(t.total, 0),
             'count', coalesce(t.cnt, 0))
             order by pm.sort_order, pm.name), '[]'::jsonb) as j
    from payment_methods pm
    left join (
      select payment_method_id, sum(total) as total, count(*) as cnt
      from s group by payment_method_id
    ) t on t.payment_method_id = pm.id
    where pm.active
  ),
  by_emp as (
    select coalesce(jsonb_agg(jsonb_build_object(
             'sold_by', p.id,
             'full_name', p.full_name,
             'total', coalesce(t.total, 0),
             'count', coalesce(t.cnt, 0))
             order by coalesce(t.total, 0) desc, p.full_name), '[]'::jsonb) as j
    from profiles p
    left join (
      select sold_by, sum(total) as total, count(*) as cnt
      from s group by sold_by
    ) t on t.sold_by = p.id
    where p.role = 'employee' or t.sold_by is not null
  )
  select jsonb_build_object(
    'total_sales', totals.total_sales,
    'sale_count', totals.sale_count,
    'profit', profit.profit,
    'low_stock_count', (select count(*) from products where active and qty <= low_stock_threshold),
    'by_payment', by_pay.j,
    'by_employee', by_emp.j
  ) into v_result
  from totals, profit, by_pay, by_emp;

  return v_result;
end $$;

-- New functions get execute grants for authenticated staff only (same rule as 0002)
revoke execute on all functions in schema public from public, anon;
grant execute on all functions in schema public to authenticated, service_role;
