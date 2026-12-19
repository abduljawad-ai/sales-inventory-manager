-- ShopStock — Udhaar (customer credit) ledger (plan sections 7b, 9; Demo 2 / Phase 6)
-- Adds customers, customer payments, credit sales, the balance view, RLS,
-- record_sale v2 (credit sales), record_customer_payment, and the
-- "Udhaar owed" figure on dashboard_summary.

-- Customers -----------------------------------------------------------
create table customers (
  id          uuid primary key default gen_random_uuid(),
  name        text not null,
  phone       text unique,                 -- customers are matched by phone number
  created_at  timestamptz not null default now()
);

alter table payment_methods add column is_credit boolean not null default false;

insert into payment_methods (name, sort_order, is_credit)
values ('Udhaar (pay later)', 5, true)
on conflict (name) do update
  set is_credit = true,
      sort_order = least(payment_methods.sort_order, excluded.sort_order);

alter table sales add column customer_id uuid references customers(id);
alter table sales add column on_credit   boolean not null default false;   -- set by record_sale
create index sales_customer_idx on sales (customer_id) where customer_id is not null;

create table customer_payments (
  id                 uuid primary key default gen_random_uuid(),
  client_ref         uuid not null unique,                 -- safe retries
  customer_id        uuid not null references customers(id),
  amount             numeric(12,2) not null check (amount > 0),
  payment_method_id  uuid not null references payment_methods(id),
  note               text,
  received_by        uuid not null references profiles(id),
  created_at         timestamptz not null default now()
);
create index customer_payments_customer_idx on customer_payments (customer_id, created_at desc);

create view customer_balances with (security_invoker = true) as
select c.id as customer_id, c.name, c.phone,
       coalesce((select sum(s.total) from sales s
                  where s.customer_id = c.id and s.on_credit and not s.voided), 0)
     - coalesce((select sum(p.amount) from customer_payments p
                  where p.customer_id = c.id), 0) as balance
from customers c;

-- Security: admin-only read, no direct writes (writes happen only through RPCs)
alter table customers         enable row level security;
alter table customer_payments enable row level security;
create policy customers_read on customers         for select using (is_admin());
create policy cpay_read      on customer_payments for select using (is_admin());

-- Realtime: the admin's customer list and balances update in place
alter publication supabase_realtime add table customers, customer_payments;

revoke all on customers, customer_payments, customer_balances from anon, authenticated;
grant select on customers, customer_payments, customer_balances to authenticated;

-- ---------------------------------------------------------------------------
-- record_sale (v2) — credit (udhaar) sales need customer name + phone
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
  v_sale_id     uuid;
  v_item        jsonb;
  v_prod        products%rowtype;
  v_item_id     uuid;
  v_qty         int;
  v_price       numeric(12,2);
  v_total       numeric(12,2) := 0;
  v_method      payment_methods%rowtype;
  v_cust_name   text := nullif(trim(p_customer_name), '');
  v_cust_phone  text := nullif(trim(p_customer_phone), '');
  v_customer_id uuid;
begin
  if not is_staff() then raise exception 'not allowed'; end if;

  -- Idempotency: same client_ref → return the existing sale (safe retries)
  select id into v_sale_id from sales where client_ref = p_client_ref;
  if v_sale_id is not null then return v_sale_id; end if;

  if p_items is null or jsonb_array_length(p_items) = 0 then
    raise exception 'sale needs at least one item';
  end if;

  select * into v_method from payment_methods where id = p_payment_method_id;
  if not found then raise exception 'Please choose how the customer paid.'; end if;
  if not v_method.active then raise exception 'Please choose how the customer paid.'; end if;

  if v_method.is_credit then
    if v_cust_name is null or v_cust_phone is null then
      raise exception 'Name and phone are needed for udhaar.';
    end if;
    -- One customer per phone number; safe when two devices add them at once
    insert into customers (name, phone)
    values (v_cust_name, v_cust_phone)
    on conflict (phone) do update set name = excluded.name
    returning id into v_customer_id;
  end if;

  -- Pre-compute total so the sales row is complete on INSERT (webhook fires once, with real data)
  for v_item in select * from jsonb_array_elements(p_items) loop
    v_total := v_total + (v_item->>'qty')::int * (v_item->>'unit_price')::numeric;
  end loop;

  insert into sales (client_ref, sold_by, customer_name, customer_phone,
                     customer_id, on_credit, payment_method_id, total, note)
  values (p_client_ref, auth.uid(), v_cust_name, v_cust_phone,
          v_customer_id, v_method.is_credit, p_payment_method_id, v_total,
          nullif(trim(p_note), ''))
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
-- record_customer_payment — admin records a customer paying back udhaar
-- ---------------------------------------------------------------------------
create or replace function record_customer_payment(
  p_client_ref        uuid,
  p_customer_id       uuid,
  p_amount            numeric,
  p_payment_method_id uuid,
  p_note              text
) returns uuid
language plpgsql security definer set search_path = public as $$
declare
  v_payment_id uuid;
  v_method     payment_methods%rowtype;
  v_balance    numeric(14,2);
begin
  if not is_admin() then raise exception 'not allowed'; end if;

  -- Idempotency: same client_ref → return the existing payment (safe retries)
  select id into v_payment_id from customer_payments where client_ref = p_client_ref;
  if v_payment_id is not null then return v_payment_id; end if;

  if p_amount is null or p_amount <= 0 then
    raise exception 'Please enter how much the customer paid.';
  end if;

  select * into v_method from payment_methods where id = p_payment_method_id and active;
  if not found or v_method.is_credit then
    raise exception 'Please choose how the customer paid.';
  end if;

  perform 1 from customers where id = p_customer_id for update;
  if not found then raise exception 'Customer not found.'; end if;

  select balance into v_balance
    from customer_balances where customer_id = p_customer_id;
  if p_amount > coalesce(v_balance, 0) then
    raise exception 'The amount cannot be more than what the customer owes.';
  end if;

  insert into customer_payments (client_ref, customer_id, amount,
                                 payment_method_id, note, received_by)
  values (p_client_ref, p_customer_id, p_amount, p_payment_method_id,
          nullif(trim(p_note), ''), auth.uid())
  returning id into v_payment_id;

  return v_payment_id;
end $$;

-- ---------------------------------------------------------------------------
-- dashboard_summary (v2) — adds udhaar_owed (total owed by all customers)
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
    'udhaar_owed', coalesce((select sum(balance) from customer_balances where balance > 0), 0)::numeric(14,2),
    'by_payment', by_pay.j,
    'by_employee', by_emp.j
  ) into v_result
  from totals, profit, by_pay, by_emp;

  return v_result;
end $$;

-- New functions get execute grants for authenticated staff only
revoke execute on all functions in schema public from public, anon;
grant execute on all functions in schema public to authenticated, service_role;
