-- ShopStock V2-2 — IMEI used phones, buy-back and phone history
-- Used phones require a unique normalized IMEI/phone ID. Purchases and
-- buy-backs are recorded in phone_purchases; the timeline is derived from
-- phone_purchases + sale_items/sales.

create or replace function normalize_phone_id(p_text text)
returns text
language sql immutable as $$
  select upper(regexp_replace(coalesce(p_text, ''), '[\s-]+', '', 'g'));
$$;

-- Tidy existing phone IDs before adding the normalized uniqueness rule.
update products
   set imei = normalize_phone_id(imei)
 where imei is not null
   and imei <> normalize_phone_id(imei);

create unique index products_normalized_imei_idx
  on products (normalize_phone_id(imei))
  where imei is not null;

-- Enforce for all new writes. NOT VALID lets old rows without an IMEI remain
-- readable until the owner edits them.
alter table products
  add constraint unit_phone_requires_imei
  check (track_mode <> 'unit' or (imei is not null and btrim(imei) <> ''))
  not valid;

-- Phone purchase / buy-back events -------------------------------------
create table phone_purchases (
  id                 uuid primary key default gen_random_uuid(),
  product_id         uuid not null references products(id) on delete cascade,
  seller_customer_id uuid references customers(id),
  seller_name        text,
  purchase_price     numeric(12,2) not null default 0 check (purchase_price >= 0),
  purchase_kind      text not null default 'initial'
                       check (purchase_kind in ('initial','buyback','old_stock')),
  purchased_at       timestamptz not null default now(),
  note               text,
  created_by         uuid references profiles(id),
  created_at         timestamptz not null default now()
);
create index phone_purchases_product_idx on phone_purchases (product_id, purchased_at desc);
create index phone_purchases_seller_idx on phone_purchases (seller_customer_id)
  where seller_customer_id is not null;

alter table phone_purchases enable row level security;
create policy phone_purchases_read on phone_purchases for select using (is_admin());

revoke all on phone_purchases from anon, authenticated;
grant select on phone_purchases to authenticated;

-- Give existing single phones an "old stock" first event so history starts
-- cleanly for records that existed before V2.
insert into phone_purchases (product_id, purchase_kind, purchase_price,
                             purchased_at, note, created_by, created_at)
select p.id, 'old_stock', coalesce(pc.cost_price, 0), p.created_at,
       'Old stock', p.created_by, p.created_at
from products p
left join product_costs pc on pc.product_id = p.id
where p.track_mode = 'unit'
  and not exists (select 1 from phone_purchases pp where pp.product_id = p.id);

-- ---------------------------------------------------------------------------
-- lookup_phone_by_imei — admin buy-back detection
-- ---------------------------------------------------------------------------
create or replace function lookup_phone_by_imei(p_imei text)
returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare
  v_prod products%rowtype;
  v_cost numeric(12,2);
  v_norm text := normalize_phone_id(p_imei);
begin
  if not is_admin() then raise exception 'not allowed'; end if;
  if v_norm is null or v_norm = '' then return null; end if;

  select * into v_prod from products
   where track_mode = 'unit' and normalize_phone_id(imei) = v_norm
   limit 1;
  if not found then return null; end if;

  select cost_price into v_cost from product_costs where product_id = v_prod.id;
  return jsonb_build_object(
    'id', v_prod.id,
    'name', v_prod.name,
    'imei', v_prod.imei,
    'qty', v_prod.qty,
    'sale_price', v_prod.sale_price,
    'condition', v_prod.condition,
    'brand', v_prod.brand,
    'compatible_models', v_prod.compatible_models,
    'category_id', v_prod.category_id,
    'shelf_location', v_prod.shelf_location,
    'image_path', v_prod.image_path,
    'thumb_path', v_prod.thumb_path,
    'notes', v_prod.notes,
    'low_stock_threshold', v_prod.low_stock_threshold,
    'cost_price', coalesce(v_cost, 0)
  );
end $$;

-- ---------------------------------------------------------------------------
-- save_product (v2) — used phones need a unique IMEI/phone ID and record
-- their first purchase event (seller optional -> old stock).
-- ---------------------------------------------------------------------------
drop function if exists save_product(uuid, jsonb, numeric, integer);

create or replace function save_product(
  p_id                uuid,
  p_fields            jsonb,
  p_cost              numeric,
  p_initial_qty       int,
  p_seller_customer_id uuid default null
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
  v_customer customers%rowtype;
begin
  if not is_admin() then raise exception 'not allowed'; end if;
  if p_fields is null then raise exception 'Product details are missing.'; end if;

  if p_id is null then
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
      v_qty := 1;
      v_imei := normalize_phone_id(p_fields->>'imei');
      if v_imei is null or v_imei = '' then
        raise exception 'IMEI / phone ID is required for a used phone.';
      end if;
      if exists (select 1 from products where normalize_phone_id(imei) = v_imei) then
        raise exception 'That IMEI number is already used by another phone.';
      end if;
      if p_seller_customer_id is not null then
        select * into v_customer from customers where id = p_seller_customer_id;
        if not found then raise exception 'Customer not found.'; end if;
      end if;
    else
      v_qty := coalesce(p_initial_qty, 0);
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

    if v_track = 'unit' then
      insert into phone_purchases (product_id, seller_customer_id, purchase_kind,
                                   purchase_price, purchased_at, note, created_by)
      values (v_id, p_seller_customer_id,
              case when p_seller_customer_id is null then 'old_stock' else 'initial' end,
              coalesce(p_cost, 0), now(), 'First stock', auth.uid());
    end if;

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
    v_imei := normalize_phone_id(p_fields->>'imei');
  else
    v_imei := v_existing.imei;
  end if;

  if v_track = 'unit' then
    if v_imei is null or v_imei = '' then
      raise exception 'IMEI / phone ID is required for a used phone.';
    end if;
    if exists (select 1 from products where normalize_phone_id(imei) = v_imei and id <> p_id) then
      raise exception 'That IMEI number is already used by another phone.';
    end if;
  else
    v_imei := null;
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
-- buyback_phone — reactivate a sold phone record with a new purchase event
-- ---------------------------------------------------------------------------
create or replace function buyback_phone(
  p_product_id         uuid,
  p_seller_customer_id uuid,
  p_cost               numeric,
  p_fields             jsonb
) returns uuid
language plpgsql security definer set search_path = public as $$
declare
  v_prod     products%rowtype;
  v_name     text;
  v_price    numeric(12,2);
  v_threshold int;
  v_cond     text;
  v_imei     text;
begin
  if not is_admin() then raise exception 'not allowed'; end if;
  if p_fields is null then p_fields := '{}'::jsonb; end if;
  if p_cost is null or p_cost < 0 then
    raise exception 'Please enter the buying price.';
  end if;

  select * into v_prod from products where id = p_product_id for update;
  if not found then raise exception 'Product not found.'; end if;
  if v_prod.track_mode <> 'unit' then
    raise exception 'Buy-back is only for one used phone.';
  end if;
  if v_prod.qty >= 1 then
    raise exception 'This IMEI is already in stock.';
  end if;

  if p_seller_customer_id is not null then
    perform 1 from customers where id = p_seller_customer_id;
    if not found then raise exception 'Customer not found.'; end if;
  end if;

  if p_fields ? 'name' then
    v_name := nullif(trim(p_fields->>'name'), '');
    if v_name is null then raise exception 'Please enter a product name.'; end if;
  else
    v_name := v_prod.name;
  end if;

  if p_fields ? 'sale_price' then
    v_price := (p_fields->>'sale_price')::numeric;
    if v_price < 0 then raise exception 'Selling price cannot be less than 0.'; end if;
  else
    v_price := v_prod.sale_price;
  end if;

  if p_fields ? 'low_stock_threshold' then
    v_threshold := (p_fields->>'low_stock_threshold')::int;
    if v_threshold < 0 then raise exception 'Low-stock level cannot be less than 0.'; end if;
  else
    v_threshold := v_prod.low_stock_threshold;
  end if;

  if p_fields ? 'condition' then
    v_cond := p_fields->>'condition';
    if v_cond not in ('new', 'used', 'refurbished') then
      raise exception 'Please choose a valid condition.';
    end if;
  else
    v_cond := v_prod.condition;
  end if;

  if p_fields ? 'imei' then
    v_imei := normalize_phone_id(p_fields->>'imei');
    if v_imei is null or v_imei = '' or v_imei <> v_prod.imei then
      raise exception 'IMEI cannot be changed for this phone.';
    end if;
  end if;

  update products set
    name = v_name,
    category_id = case when p_fields ? 'category_id'
                       then nullif(p_fields->>'category_id', '')::uuid
                       else category_id end,
    brand = case when p_fields ? 'brand'
                 then nullif(trim(p_fields->>'brand'), '') else brand end,
    compatible_models = case when p_fields ? 'compatible_models'
                             then nullif(trim(p_fields->>'compatible_models'), '')
                             else compatible_models end,
    condition = v_cond,
    sale_price = v_price,
    qty = 1,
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
    active = true,
    updated_at = now()
  where id = p_product_id;

  insert into product_costs (product_id, cost_price)
  values (p_product_id, p_cost)
  on conflict (product_id) do update set cost_price = excluded.cost_price;

  insert into stock_movements (product_id, delta, qty_after, reason, note, created_by)
  values (p_product_id, 1, 1, 'restock', 'Bought back', auth.uid());

  insert into phone_purchases (product_id, seller_customer_id, purchase_kind,
                               purchase_price, purchased_at, note, created_by)
  values (p_product_id, p_seller_customer_id, 'buyback',
          p_cost, now(), nullif(trim(p_fields->>'notes'), ''), auth.uid());

  return p_product_id;
end $$;

-- Customer delete must also keep phone purchase history intact.
create or replace function admin_delete_customer(p_id uuid)
returns void
language plpgsql security definer set search_path = public as $$
declare
  v_customer customers%rowtype;
begin
  if not is_admin() then raise exception 'not allowed'; end if;

  select * into v_customer from customers where id = p_id for update;
  if not found then raise exception 'Customer not found.'; end if;

  if exists (select 1 from sales where customer_id = p_id)
     or exists (select 1 from customer_payments where customer_id = p_id)
     or exists (select 1 from phone_purchases where seller_customer_id = p_id)
     or v_customer.opening_balance <> 0 then
    raise exception 'This customer has history and cannot be deleted.';
  end if;

  delete from customers where id = p_id;
end $$;

revoke execute on all functions in schema public from public, anon;
grant execute on all functions in schema public to authenticated, service_role;
