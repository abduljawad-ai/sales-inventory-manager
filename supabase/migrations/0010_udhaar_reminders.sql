-- ShopStock V2-3 — Udhaar due dates / reminders
-- Optional next reminder date + note on credit sales, extension log, and the
-- customer's earliest next due date in customer_balances.

alter table sales
  add column next_reminder_date date,
  add column reminder_note text;

create table sale_reminder_logs (
  id          bigint generated always as identity primary key,
  sale_id     uuid not null references sales(id) on delete cascade,
  old_date    date,
  old_note    text,
  new_date    date not null,
  note        text,
  created_by  uuid references profiles(id),
  created_at  timestamptz not null default now()
);
create index sale_reminder_logs_sale_idx on sale_reminder_logs (sale_id, created_at desc);

alter table sale_reminder_logs enable row level security;
create policy reminder_logs_read on sale_reminder_logs for select using (is_admin());

revoke all on sale_reminder_logs from anon, authenticated;
grant select on sale_reminder_logs to authenticated;

-- Extend / change the next reminder date and keep an audit log entry.
create or replace function extend_sale_reminder(
  p_sale_id  uuid,
  p_new_date date,
  p_note     text
) returns void
language plpgsql security definer set search_path = public as $$
declare
  v_sale sales%rowtype;
begin
  if not is_admin() then raise exception 'not allowed'; end if;
  if p_new_date is null then
    raise exception 'Please choose a date.';
  end if;

  select * into v_sale from sales where id = p_sale_id for update;
  if not found then raise exception 'Sale not found.'; end if;
  if v_sale.voided then raise exception 'This sale is cancelled.'; end if;
  if not v_sale.on_credit then
    raise exception 'Reminders are only for udhaar sales.';
  end if;

  insert into sale_reminder_logs (sale_id, old_date, old_note, new_date, note, created_by)
  values (p_sale_id, v_sale.next_reminder_date, v_sale.reminder_note, p_new_date,
          nullif(trim(p_note), ''), auth.uid());

  update sales
     set next_reminder_date = p_new_date,
         reminder_note = nullif(trim(p_note), '')
   where id = p_sale_id;
end $$;

-- Customer balances view gains the earliest next due date.
create or replace view customer_balances with (security_invoker = true) as
select c.id as customer_id, c.name, c.phone,
       c.opening_balance
     + coalesce((select sum(s.total) from sales s
                  where s.customer_id = c.id and s.on_credit and not s.voided), 0)
     - coalesce((select sum(p.amount) from customer_payments p
                  where p.customer_id = c.id), 0) as balance,
       (select min(s.next_reminder_date) from sales s
         where s.customer_id = c.id and s.on_credit and not s.voided
           and s.next_reminder_date is not null) as next_reminder_date
from customers c;

revoke all on customer_balances from anon, authenticated;
grant select on customer_balances to authenticated;

-- ---------------------------------------------------------------------------
-- record_sale (v4) — adds optional reminder date/note on credit sales
-- ---------------------------------------------------------------------------
drop function if exists record_sale(uuid, text, text, uuid, text, jsonb, uuid);

create or replace function record_sale(
  p_client_ref        uuid,
  p_customer_name     text,
  p_customer_phone    text,
  p_payment_method_id uuid,
  p_note              text,
  p_items             jsonb,
  p_customer_id       uuid default null,
  p_next_reminder_date date default null,
  p_reminder_note     text default null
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
  v_reminder    date;
  v_reminder_note text;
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

  if v_method.is_credit then
    v_reminder := p_next_reminder_date;
    v_reminder_note := nullif(trim(p_reminder_note), '');
  end if;

  for v_item in select * from jsonb_array_elements(p_items) loop
    v_total := v_total + (v_item->>'qty')::int * (v_item->>'unit_price')::numeric;
  end loop;

  insert into sales (client_ref, sold_by, customer_name, customer_phone,
                     customer_id, on_credit, payment_method_id, total, note,
                     next_reminder_date, reminder_note)
  values (p_client_ref, auth.uid(), v_cust_name, v_cust_phone,
          v_customer_id, v_method.is_credit, p_payment_method_id, v_total,
          nullif(trim(p_note), ''), v_reminder, v_reminder_note)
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
