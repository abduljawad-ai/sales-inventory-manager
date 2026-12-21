-- ShopStock Phase 1 — Phones IMEI 2 + Buy phone + CNIC identity
-- Extends existing unit phones/products, phone_purchases and customer records.
-- No client direct writes: all mutations go through admin-guarded RPCs.

-- ---------------------------------------------------------------------------
-- Helpers
-- ---------------------------------------------------------------------------
create or replace function normalize_cnic(p_text text)
returns text
language sql immutable as $$
  select upper(regexp_replace(coalesce(p_text, ''), '[\s-]+', '', 'g'));
$$;

-- Existing CNIC cleanup: normalize then clear duplicate CNIC on newer records
-- (the oldest record keeps it; no history is deleted or merged).
update customers
   set cnic = nullif(normalize_cnic(cnic), '')
 where cnic is not null;

with ranked as (
  select id,
         row_number() over (partition by cnic order by created_at asc, id asc) as rn
  from customers
  where cnic is not null and cnic <> ''
)
update customers c
   set cnic = null
  from ranked r
 where c.id = r.id and r.rn > 1;

create unique index customers_normalized_cnic_idx
  on customers (normalize_cnic(cnic))
  where cnic is not null and btrim(cnic) <> '';

-- ---------------------------------------------------------------------------
-- Products: IMEI 2 + at-least-one rule + cross-column identity guard
-- ---------------------------------------------------------------------------
alter table products add column if not exists imei2 text;

update products
   set imei2 = nullif(normalize_phone_id(imei2), '')
 where imei2 is not null;

create unique index products_normalized_imei2_idx
  on products (normalize_phone_id(imei2))
  where imei2 is not null and btrim(imei2) <> '';

alter table products drop constraint if exists unit_phone_requires_imei;
alter table products
  add constraint unit_phone_requires_imei
  check (
    track_mode <> 'unit'
    or coalesce(btrim(imei), '') <> ''
    or coalesce(btrim(imei2), '') <> ''
  );

create or replace function enforce_phone_identity()
returns trigger
language plpgsql set search_path = public as $$
begin
  if new.track_mode <> 'unit' then
    return new;
  end if;
  -- Let the unit_phone_one_piece check constraint report qty > 1 inserts.
  if new.qty > 1 then
    return new;
  end if;

  new.imei := nullif(normalize_phone_id(new.imei), '');
  new.imei2 := nullif(normalize_phone_id(new.imei2), '');

  if new.imei is null and new.imei2 is null then
    raise exception 'IMEI / phone ID is required. Please enter IMEI 1 or IMEI 2.';
  end if;
  if new.imei is not null and new.imei2 is not null
     and new.imei = new.imei2 then
    raise exception 'IMEI 1 and IMEI 2 must be different.';
  end if;
  if exists (
    select 1 from products p
    where p.id <> new.id
      and (
        normalize_phone_id(p.imei) in (new.imei, new.imei2)
        or normalize_phone_id(p.imei2) in (new.imei, new.imei2)
      )
  ) then
    raise exception 'That IMEI number is already used by another phone.';
  end if;

  return new;
end $$;

drop trigger if exists products_phone_identity on products;
create trigger products_phone_identity
  before insert or update on products
  for each row execute function enforce_phone_identity();

-- ---------------------------------------------------------------------------
-- lookup_phone_by_imei (v2) — match either IMEI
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
   where track_mode = 'unit'
     and (normalize_phone_id(imei) = v_norm
          or normalize_phone_id(imei2) = v_norm)
   limit 1;
  if not found then return null; end if;

  select cost_price into v_cost from product_costs where product_id = v_prod.id;
  return jsonb_build_object(
    'id', v_prod.id,
    'name', v_prod.name,
    'imei', v_prod.imei,
    'imei2', v_prod.imei2,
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
-- save_product (v3) — IMEI 1 + IMEI 2 support
-- ---------------------------------------------------------------------------
drop function if exists save_product(uuid, jsonb, numeric, integer, uuid);

create or replace function save_product(
  p_id                 uuid,
  p_fields             jsonb,
  p_cost               numeric,
  p_initial_qty        int,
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
  v_imei2    text;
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
      v_imei := nullif(normalize_phone_id(p_fields->>'imei'), '');
      v_imei2 := nullif(normalize_phone_id(p_fields->>'imei2'), '');
      if v_imei is null and v_imei2 is null then
        raise exception 'IMEI / phone ID is required. Please enter IMEI 1 or IMEI 2.';
      end if;
      if v_imei is not null and v_imei2 is not null and v_imei = v_imei2 then
        raise exception 'IMEI 1 and IMEI 2 must be different.';
      end if;
      if exists (
        select 1 from products
        where normalize_phone_id(imei) in (v_imei, v_imei2)
           or normalize_phone_id(imei2) in (v_imei, v_imei2)
      ) then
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
      v_imei2 := null;
    end if;

    insert into products (name, category_id, track_mode, brand, compatible_models,
                          condition, imei, imei2, sale_price, qty,
                          low_stock_threshold, shelf_location, image_path,
                          thumb_path, notes, created_by)
    values (v_name,
            nullif(p_fields->>'category_id', '')::uuid,
            v_track,
            nullif(trim(p_fields->>'brand'), ''),
            nullif(trim(p_fields->>'compatible_models'), ''),
            v_cond, v_imei, v_imei2, v_price, v_qty, v_threshold,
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
      insert into phone_purchases (product_id, seller_customer_id, seller_name,
                                   purchase_kind, purchase_price, purchased_at,
                                   note, created_by)
      values (v_id, p_seller_customer_id,
              case when p_seller_customer_id is not null
                   then (select name from customers where id = p_seller_customer_id)
                   else null end,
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
    v_imei := nullif(normalize_phone_id(p_fields->>'imei'), '');
  else
    v_imei := v_existing.imei;
  end if;
  if p_fields ? 'imei2' then
    v_imei2 := nullif(normalize_phone_id(p_fields->>'imei2'), '');
  else
    v_imei2 := v_existing.imei2;
  end if;

  if v_track = 'unit' then
    if v_imei is null and v_imei2 is null then
      raise exception 'IMEI / phone ID is required. Please enter IMEI 1 or IMEI 2.';
    end if;
    if v_imei is not null and v_imei2 is not null and v_imei = v_imei2 then
      raise exception 'IMEI 1 and IMEI 2 must be different.';
    end if;
    if exists (
      select 1 from products
      where id <> p_id
        and (normalize_phone_id(imei) in (v_imei, v_imei2)
             or normalize_phone_id(imei2) in (v_imei, v_imei2))
    ) then
      raise exception 'That IMEI number is already used by another phone.';
    end if;
  else
    v_imei := null;
    v_imei2 := null;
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
    imei2 = v_imei2,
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
-- buyback_phone (v3) — IMEIs stay immutable; fill a previously missing IMEI 2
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
  v_imei2    text;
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
    v_imei := nullif(normalize_phone_id(p_fields->>'imei'), '');
    if v_imei is null or v_imei <> v_prod.imei then
      raise exception 'IMEI cannot be changed for this phone.';
    end if;
  end if;

  v_imei2 := v_prod.imei2;
  if p_fields ? 'imei2' then
    v_imei := nullif(normalize_phone_id(p_fields->>'imei2'), '');
    if v_imei2 is not null then
      if v_imei is null or v_imei <> v_imei2 then
        raise exception 'IMEI cannot be changed for this phone.';
      end if;
    else
      v_imei2 := v_imei;
    end if;
  end if;

  if v_imei2 is not null and v_imei2 = v_prod.imei then
    raise exception 'IMEI 1 and IMEI 2 must be different.';
  end if;
  if v_imei2 is not null and exists (
    select 1 from products p
    where p.id <> p_product_id
      and (normalize_phone_id(p.imei) = v_imei2
           or normalize_phone_id(p.imei2) = v_imei2)
  ) then
    raise exception 'That IMEI number is already used by another phone.';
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
    imei2 = v_imei2,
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

  insert into phone_purchases (product_id, seller_customer_id, seller_name,
                               purchase_kind, purchase_price, purchased_at,
                               note, created_by)
  values (p_product_id, p_seller_customer_id,
          case when p_seller_customer_id is not null
               then (select name from customers where id = p_seller_customer_id)
               else null end,
          'buyback', p_cost, now(), nullif(trim(p_fields->>'notes'), ''), auth.uid());

  return p_product_id;
end $$;

-- ---------------------------------------------------------------------------
-- buy_phone — buy a phone from a customer (new record or reuse sold IMEI)
-- ---------------------------------------------------------------------------
create or replace function buy_phone(
  p_phone              jsonb,
  p_imei1              text,
  p_imei2              text,
  p_cost               numeric,
  p_seller_customer_id uuid default null,
  p_seller             jsonb default null,
  p_note               text default null
) returns jsonb
language plpgsql security definer set search_path = public as $$
declare
  v_phone       jsonb := coalesce(p_phone, '{}'::jsonb);
  v_seller      jsonb := coalesce(p_seller, '{}'::jsonb);
  v_name        text;
  v_cond        text;
  v_price       numeric(12,2);
  v_threshold   int;
  v_imei1       text;
  v_imei2       text;
  v_new_imei1   text;
  v_new_imei2   text;
  v_extra       text;
  v_existing    products%rowtype;
  v_prod_id     uuid;
  v_reused      boolean := false;
  v_customer_id uuid;
  v_seller_name text;
  v_phone_num   text;
  v_cnic        text;
  v_cust        customers%rowtype;
  v_match_count int;
  v_match_id    uuid;
  v_mismatch    boolean;
begin
  if not is_admin() then raise exception 'not allowed'; end if;

  v_name := nullif(trim(v_phone->>'name'), '');
  if v_name is null then raise exception 'Please enter a phone name.'; end if;
  v_cond := coalesce(nullif(trim(v_phone->>'condition'), ''), 'used');
  if v_cond not in ('new', 'used', 'refurbished') then
    raise exception 'Please choose a valid condition.';
  end if;
  v_price := coalesce((v_phone->>'sale_price')::numeric, 0);
  if v_price < 0 then raise exception 'Selling price cannot be less than 0.'; end if;
  v_threshold := coalesce((v_phone->>'low_stock_threshold')::int, 2);
  if v_threshold < 0 then raise exception 'Low-stock level cannot be less than 0.'; end if;
  if p_cost is null or p_cost < 0 then
    raise exception 'Please enter the buying price.';
  end if;

  v_imei1 := nullif(normalize_phone_id(p_imei1), '');
  v_imei2 := nullif(normalize_phone_id(p_imei2), '');
  if v_imei1 is null and v_imei2 is null then
    raise exception 'IMEI / phone ID is required. Please enter IMEI 1 or IMEI 2.';
  end if;
  if v_imei1 is not null and v_imei2 is not null and v_imei1 = v_imei2 then
    raise exception 'IMEI 1 and IMEI 2 must be different.';
  end if;

  -- Resolve seller ------------------------------------------------------
  if p_seller_customer_id is not null then
    select * into v_cust from customers where id = p_seller_customer_id;
    if not found then raise exception 'Customer not found.'; end if;
    v_customer_id := v_cust.id;
    v_seller_name := v_cust.name;
  else
    v_seller_name := nullif(trim(v_seller->>'name'), '');
    v_phone_num := nullif(trim(v_seller->>'phone'), '');
    v_cnic := nullif(normalize_cnic(v_seller->>'cnic'), '');
    if v_seller_name is null then
      raise exception 'Please enter the seller name.';
    end if;
    if v_phone_num is null and v_cnic is null then
      raise exception 'Please enter the seller mobile or CNIC.';
    end if;

    v_cust := null;
    if v_cnic is not null then
      select * into v_cust from customers
       where cnic is not null and normalize_cnic(cnic) = v_cnic
       limit 1;
    end if;

    v_match_count := 0;
    v_match_id := null;
    if v_phone_num is not null then
      select count(*), (array_agg(id order by created_at asc, id asc))[1]
        into v_match_count, v_match_id
        from customers
       where phone is not null
         and normalize_phone_id(phone) = normalize_phone_id(v_phone_num);
    end if;
    v_mismatch := false;
    if v_cust.id is not null and v_phone_num is not null then
      select exists (
        select 1 from customers
        where phone is not null
          and normalize_phone_id(phone) = normalize_phone_id(v_phone_num)
          and id <> v_cust.id
      ) into v_mismatch;
    end if;
    if v_cust.id is not null and v_mismatch then
      raise exception 'This CNIC and mobile match different customers. Please choose the existing customer.';
    elsif v_cust.id is not null then
      v_customer_id := v_cust.id;
      v_seller_name := v_cust.name;
    elsif v_match_count > 1 then
      raise exception 'Several customers use this mobile. Please choose the existing customer.';
    elsif v_match_count = 1 then
      select * into v_cust from customers where id = v_match_id;
      v_customer_id := v_cust.id;
      v_seller_name := v_cust.name;
    else
      insert into customers (name, phone, cnic, created_by, updated_by)
      values (v_seller_name, v_phone_num, v_cnic, auth.uid(), auth.uid())
      returning * into v_cust;
      v_customer_id := v_cust.id;
    end if;
  end if;

  -- Existing phone (in stock or sold before) ---------------------------
  select * into v_existing from products
   where normalize_phone_id(imei) in (v_imei1, v_imei2)
      or normalize_phone_id(imei2) in (v_imei1, v_imei2)
   order by created_at asc, id asc
   limit 1
   for update;

  if found then
    if v_existing.track_mode <> 'unit' then
      raise exception 'That IMEI belongs to a non-phone product.';
    end if;
    if v_existing.qty >= 1 then
      raise exception 'This phone is already in stock.';
    end if;

    v_new_imei1 := v_existing.imei;
    v_new_imei2 := v_existing.imei2;
    v_extra := null;
    if v_imei1 is not null and v_imei1 <> coalesce(v_existing.imei, '')
       and v_imei1 <> coalesce(v_existing.imei2, '') then
      v_extra := v_imei1;
    elsif v_imei2 is not null and v_imei2 <> coalesce(v_existing.imei, '')
          and v_imei2 <> coalesce(v_existing.imei2, '') then
      v_extra := v_imei2;
    end if;
    if v_extra is not null then
      if v_new_imei1 is null then
        v_new_imei1 := v_extra;
      elsif v_new_imei2 is null then
        v_new_imei2 := v_extra;
      else
        raise exception 'IMEI cannot be changed for this phone.';
      end if;
    end if;
    if v_new_imei1 is not null and v_new_imei2 is not null
       and v_new_imei1 = v_new_imei2 then
      raise exception 'IMEI 1 and IMEI 2 must be different.';
    end if;
    if exists (
      select 1 from products p
      where p.id <> v_existing.id
        and (normalize_phone_id(p.imei) in (v_new_imei1, v_new_imei2)
             or normalize_phone_id(p.imei2) in (v_new_imei1, v_new_imei2))
    ) then
      raise exception 'That IMEI number is already used by another phone.';
    end if;

    update products set
      name = v_name,
      condition = v_cond,
      sale_price = v_price,
      low_stock_threshold = v_threshold,
      category_id = case when v_phone ? 'category_id'
                         then nullif(v_phone->>'category_id', '')::uuid
                         else category_id end,
      brand = case when v_phone ? 'brand'
                   then nullif(trim(v_phone->>'brand'), '') else brand end,
      compatible_models = case when v_phone ? 'compatible_models'
                               then nullif(trim(v_phone->>'compatible_models'), '')
                               else compatible_models end,
      shelf_location = case when v_phone ? 'shelf_location'
                            then nullif(trim(v_phone->>'shelf_location'), '')
                            else shelf_location end,
      image_path = case when v_phone ? 'image_path'
                        then nullif(v_phone->>'image_path', '') else image_path end,
      thumb_path = case when v_phone ? 'thumb_path'
                        then nullif(v_phone->>'thumb_path', '') else thumb_path end,
      notes = case when v_phone ? 'notes'
                   then nullif(trim(v_phone->>'notes'), '') else notes end,
      imei = v_new_imei1,
      imei2 = v_new_imei2,
      qty = 1,
      active = true,
      updated_at = now()
    where id = v_existing.id;

    insert into product_costs (product_id, cost_price)
    values (v_existing.id, p_cost)
    on conflict (product_id) do update set cost_price = excluded.cost_price;

    insert into stock_movements (product_id, delta, qty_after, reason, note, created_by)
    values (v_existing.id, 1, 1, 'restock', 'Bought from customer', auth.uid());

    insert into phone_purchases (product_id, seller_customer_id, seller_name,
                                 purchase_kind, purchase_price, purchased_at,
                                 note, created_by)
    values (v_existing.id, v_customer_id, v_seller_name, 'buyback', p_cost,
            now(), nullif(trim(p_note), ''), auth.uid());

    v_prod_id := v_existing.id;
    v_reused := true;
  else
    insert into products (name, category_id, track_mode, brand, compatible_models,
                          condition, imei, imei2, sale_price, qty,
                          low_stock_threshold, shelf_location, image_path,
                          thumb_path, notes, created_by)
    values (v_name,
            nullif(v_phone->>'category_id', '')::uuid,
            'unit',
            nullif(trim(v_phone->>'brand'), ''),
            nullif(trim(v_phone->>'compatible_models'), ''),
            v_cond, v_imei1, v_imei2, v_price, 1, v_threshold,
            nullif(trim(v_phone->>'shelf_location'), ''),
            nullif(v_phone->>'image_path', ''),
            nullif(v_phone->>'thumb_path', ''),
            nullif(trim(v_phone->>'notes'), ''),
            auth.uid())
    returning id into v_prod_id;

    insert into product_costs (product_id, cost_price)
    values (v_prod_id, p_cost)
    on conflict (product_id) do update set cost_price = excluded.cost_price;

    insert into stock_movements (product_id, delta, qty_after, reason, note, created_by)
    values (v_prod_id, 1, 1, 'initial', 'Bought from customer', auth.uid());

    insert into phone_purchases (product_id, seller_customer_id, seller_name,
                                 purchase_kind, purchase_price, purchased_at,
                                 note, created_by)
    values (v_prod_id, v_customer_id, v_seller_name, 'initial', p_cost,
            now(), nullif(trim(p_note), ''), auth.uid());
  end if;

  return jsonb_build_object(
    'product_id', v_prod_id,
    'customer_id', v_customer_id,
    'reused', v_reused,
    'purchase_kind', case when v_reused then 'buyback' else 'initial' end
  );
end $$;

-- ---------------------------------------------------------------------------
-- Customer RPCs (v2) — normalized unique CNIC
-- ---------------------------------------------------------------------------
create or replace function admin_create_customer(p_fields jsonb)
returns uuid
language plpgsql security definer set search_path = public as $$
declare
  v_id    uuid;
  v_name  text;
  v_cnic  text;
  v_bal   numeric(12,2);
begin
  if not is_admin() then raise exception 'not allowed'; end if;
  if p_fields is null then raise exception 'Customer details are missing.'; end if;

  v_name := nullif(trim(p_fields->>'name'), '');
  if v_name is null then raise exception 'Please enter the customer''s name.'; end if;

  v_cnic := nullif(normalize_cnic(p_fields->>'cnic'), '');
  if v_cnic is not null and exists (
    select 1 from customers where normalize_cnic(cnic) = v_cnic
  ) then
    raise exception 'That CNIC number is already used by another customer.';
  end if;

  v_bal := coalesce((p_fields->>'opening_balance')::numeric, 0);
  if v_bal < 0 then raise exception 'Opening balance cannot be less than 0.'; end if;

  insert into customers (name, cnic, phone, address, email, notes,
                         opening_balance, created_by, updated_by)
  values (v_name, v_cnic,
          nullif(trim(p_fields->>'phone'), ''),
          nullif(trim(p_fields->>'address'), ''),
          nullif(trim(p_fields->>'email'), ''),
          nullif(trim(p_fields->>'notes'), ''),
          v_bal, auth.uid(), auth.uid())
  returning id into v_id;
  return v_id;
end $$;

create or replace function admin_update_customer(p_id uuid, p_fields jsonb)
returns void
language plpgsql security definer set search_path = public as $$
declare
  v_name text;
  v_cnic text;
  v_bal  numeric(12,2);
begin
  if not is_admin() then raise exception 'not allowed'; end if;
  if p_fields is null then raise exception 'Customer details are missing.'; end if;

  perform 1 from customers where id = p_id for update;
  if not found then raise exception 'Customer not found.'; end if;

  if p_fields ? 'name' then
    v_name := nullif(trim(p_fields->>'name'), '');
    if v_name is null then raise exception 'Please enter the customer''s name.'; end if;
  end if;

  if p_fields ? 'cnic' then
    v_cnic := nullif(normalize_cnic(p_fields->>'cnic'), '');
    if v_cnic is not null and exists (
      select 1 from customers
      where id <> p_id and normalize_cnic(cnic) = v_cnic
    ) then
      raise exception 'That CNIC number is already used by another customer.';
    end if;
  end if;

  if p_fields ? 'opening_balance' then
    v_bal := coalesce((p_fields->>'opening_balance')::numeric, 0);
    if v_bal < 0 then raise exception 'Opening balance cannot be less than 0.'; end if;
  end if;

  update customers set
    name = case when p_fields ? 'name' then v_name else name end,
    cnic = case when p_fields ? 'cnic' then v_cnic else cnic end,
    phone = case when p_fields ? 'phone'
                 then nullif(trim(p_fields->>'phone'), '') else phone end,
    address = case when p_fields ? 'address'
                   then nullif(trim(p_fields->>'address'), '') else address end,
    email = case when p_fields ? 'email'
                 then nullif(trim(p_fields->>'email'), '') else email end,
    notes = case when p_fields ? 'notes'
                 then nullif(trim(p_fields->>'notes'), '') else notes end,
    opening_balance = case when p_fields ? 'opening_balance'
                           then v_bal else opening_balance end,
    updated_by = auth.uid(),
    updated_at = now()
  where id = p_id;
end $$;

revoke execute on all functions in schema public from public, anon;
grant execute on all functions in schema public to authenticated, service_role;
