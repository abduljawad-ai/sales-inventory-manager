-- ShopStock V2-1 — Customers foundation + sale linking
-- Adds full customer fields, admin CRUD, limited employee picker, saved-customer
-- requirement for udhaar, and customer link editing on sales.

-- Customers -----------------------------------------------------------
alter table customers
  add column cnic        text,
  add column address     text,
  add column email       text,
  add column notes       text,
  add column created_by  uuid references profiles(id),
  add column updated_by  uuid references profiles(id),
  add column updated_at  timestamptz not null default now();

-- V2: phone numbers are no longer unique identity and are optional.
alter table customers drop constraint if exists customers_phone_key;
alter table customers alter column phone drop not null;

create index customers_name_idx on customers (lower(name));
create index customers_phone_idx on customers (phone) where phone is not null;

-- Sales audit for customer link/name edits -----------------------------
alter table sales
  add column customer_updated_by uuid references profiles(id),
  add column customer_updated_at timestamptz;

-- ---------------------------------------------------------------------------
-- Admin customer CRUD
-- ---------------------------------------------------------------------------
create or replace function admin_create_customer(p_fields jsonb)
returns uuid
language plpgsql security definer set search_path = public as $$
declare
  v_id    uuid;
  v_name  text;
  v_bal   numeric(12,2);
begin
  if not is_admin() then raise exception 'not allowed'; end if;
  if p_fields is null then raise exception 'Customer details are missing.'; end if;

  v_name := nullif(trim(p_fields->>'name'), '');
  if v_name is null then raise exception 'Please enter the customer''s name.'; end if;

  v_bal := coalesce((p_fields->>'opening_balance')::numeric, 0);
  if v_bal < 0 then raise exception 'Opening balance cannot be less than 0.'; end if;

  insert into customers (name, cnic, phone, address, email, notes,
                         opening_balance, created_by, updated_by)
  values (v_name,
          nullif(trim(p_fields->>'cnic'), ''),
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

  if p_fields ? 'opening_balance' then
    v_bal := coalesce((p_fields->>'opening_balance')::numeric, 0);
    if v_bal < 0 then raise exception 'Opening balance cannot be less than 0.'; end if;
  end if;

  update customers set
    name = case when p_fields ? 'name' then v_name else name end,
    cnic = case when p_fields ? 'cnic'
                then nullif(trim(p_fields->>'cnic'), '') else cnic end,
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
     or v_customer.opening_balance <> 0 then
    raise exception 'This customer has history and cannot be deleted.';
  end if;

  delete from customers where id = p_id;
end $$;

-- Limited picker for all staff: ONLY id, name, phone. No balances or private
-- fields ever leave the database through this RPC.
create or replace function customer_picker()
returns table(id uuid, name text, phone text)
language sql stable security definer set search_path = public as $$
  select c.id, c.name, c.phone
  from customers c
  where is_staff()
  order by c.name asc, c.id asc;
$$;

-- Replacing the old opening-balance import helper: no auto-merge by phone
-- anymore. Each import call adds a separate customer record.
create or replace function save_customer_opening_balance(
  p_name   text,
  p_phone  text,
  p_amount numeric
) returns uuid
language plpgsql security definer set search_path = public as $$
declare
  v_name  text := nullif(trim(p_name), '');
  v_phone text := nullif(trim(p_phone), '');
  v_id    uuid;
begin
  if not is_admin() then raise exception 'not allowed'; end if;
  if v_name is null then raise exception 'Please enter the customer''s name.'; end if;
  if v_phone is null then raise exception 'Please enter the customer''s phone number.'; end if;
  if p_amount is null or p_amount < 0 then
    raise exception 'Please enter a valid amount.';
  end if;

  insert into customers (name, phone, opening_balance, created_by, updated_by)
  values (v_name, v_phone, p_amount, auth.uid(), auth.uid())
  returning id into v_id;
  return v_id;
end $$;

-- ---------------------------------------------------------------------------
-- update_sale_customer — admin any non-voided sale; employee own non-credit
-- ---------------------------------------------------------------------------
create or replace function update_sale_customer(
  p_sale_id     uuid,
  p_customer_id uuid,
  p_customer_name text
) returns void
language plpgsql security definer set search_path = public as $$
declare
  v_sale     sales%rowtype;
  v_customer customers%rowtype;
begin
  if not is_staff() then raise exception 'not allowed'; end if;

  select * into v_sale from sales where id = p_sale_id for update;
  if not found then raise exception 'Sale not found.'; end if;
  if v_sale.voided then raise exception 'This sale is cancelled.'; end if;

  if not is_admin() then
    if v_sale.sold_by <> auth.uid() or v_sale.on_credit then
      raise exception 'not allowed';
    end if;
  end if;

  if v_sale.on_credit and p_customer_id is null then
    raise exception 'Udhaar sale needs a saved customer.';
  end if;

  if p_customer_id is not null then
    select * into v_customer from customers where id = p_customer_id;
    if not found then raise exception 'Customer not found.'; end if;

    update sales set
      customer_id = v_customer.id,
      customer_name = v_customer.name,
      customer_phone = v_customer.phone,
      customer_updated_by = auth.uid(),
      customer_updated_at = now()
    where id = p_sale_id;
  else
    update sales set
      customer_id = null,
      customer_name = nullif(trim(p_customer_name), ''),
      customer_phone = null,
      customer_updated_by = auth.uid(),
      customer_updated_at = now()
    where id = p_sale_id;
  end if;
end $$;

-- ---------------------------------------------------------------------------
-- record_sale (v3) — optional saved customer id; credit needs a saved customer
-- ---------------------------------------------------------------------------
drop function if exists record_sale(uuid, text, text, uuid, text, jsonb);

create or replace function record_sale(
  p_client_ref        uuid,
  p_customer_name     text,
  p_customer_phone    text,
  p_payment_method_id uuid,
  p_note              text,
  p_items             jsonb,
  p_customer_id       uuid default null
) returns uuid
language plpgsql security definer set search_path = public as $$
declare
  v_sale_id     uuid;
  v_item        jsonb;
  v_prod        products%rowtype;
  v_item_id     uuid;
  v_qty         int;
  v_price       numeric(12,2);
  v_total       numeric(12,2) := 0;
  v_method      payment_methods%rowtype;
  v_customer    customers%rowtype;
  v_cust_name   text := nullif(trim(p_customer_name), '');
  v_cust_phone  text := nullif(trim(p_customer_phone), '');
  v_customer_id uuid;
begin
  if not is_staff() then raise exception 'not allowed'; end if;

  select id into v_sale_id from sales where client_ref = p_client_ref;
  if v_sale_id is not null then return v_sale_id; end if;

  if p_items is null or jsonb_array_length(p_items) = 0 then
    raise exception 'sale needs at least one item';
  end if;

  select * into v_method from payment_methods where id = p_payment_method_id;
  if not found or not v_method.active then
    raise exception 'Please choose how the customer paid.';
  end if;

  if p_customer_id is not null then
    select * into v_customer from customers where id = p_customer_id;
    if not found then raise exception 'Customer not found.'; end if;
    v_customer_id := v_customer.id;
    v_cust_name := v_customer.name;
    v_cust_phone := v_customer.phone;
  end if;

  if v_method.is_credit and v_customer_id is null then
    raise exception 'Please choose a saved customer for udhaar.';
  end if;

  for v_item in select * from jsonb_array_elements(p_items) loop
    v_total := v_total + (v_item->>'qty')::int * (v_item->>'unit_price')::numeric;
  end loop;

  insert into sales (client_ref, sold_by, customer_name, customer_phone,
                     customer_id, on_credit, payment_method_id, total, note)
  values (p_client_ref, auth.uid(),
          case when v_customer_id is null then v_cust_name else v_cust_name end,
          case when v_customer_id is null then v_cust_phone else v_cust_phone end,
          v_customer_id, v_method.is_credit, p_payment_method_id, v_total,
          nullif(trim(p_note), ''))
  returning id into v_sale_id;

  for v_item in select * from jsonb_array_elements(p_items) loop
    v_qty   := (v_item->>'qty')::int;
    v_price := (v_item->>'unit_price')::numeric;

    select * into v_prod from products
      where id = (v_item->>'product_id')::uuid and active
      for update;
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

revoke execute on all functions in schema public from public, anon;
grant execute on all functions in schema public to authenticated, service_role;
