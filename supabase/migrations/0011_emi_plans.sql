-- ShopStock V2-4 — EMI / installment plans for udhaar sales
-- Plan creation at sale time with down payment, monthly schedule, payment
-- allocation (oldest unpaid first), editable unpaid installments / dates,
-- shift-remaining-dates and safe void handling.

alter table sales
  add column down_payment numeric(12,2) not null default 0
    check (down_payment >= 0),
  add column down_payment_method_id uuid references payment_methods(id);

alter table sales
  add constraint sales_down_payment_within_total check (down_payment <= total);

alter table customer_payments
  add column paid_date date;
update customer_payments set paid_date = (created_at at time zone 'Asia/Karachi')::date
 where paid_date is null;
alter table customer_payments alter column paid_date set default current_date;
alter table customer_payments alter column paid_date set not null;

create table installment_plans (
  id                      uuid primary key default gen_random_uuid(),
  sale_id                 uuid not null unique references sales(id) on delete cascade,
  customer_id             uuid not null references customers(id),
  total_price             numeric(12,2) not null check (total_price > 0),
  down_payment            numeric(12,2) not null default 0 check (down_payment >= 0),
  down_payment_method_id  uuid references payment_methods(id),
  financed_amount         numeric(12,2) not null check (financed_amount > 0),
  months                  integer not null check (months > 0),
  first_due_date          date not null,
  status                  text not null default 'active'
                            check (status in ('active','cancelled')),
  created_by              uuid references profiles(id),
  created_at              timestamptz not null default now(),
  updated_by              uuid references profiles(id),
  updated_at              timestamptz not null default now(),
  check (down_payment = total_price - financed_amount)
);
create index installment_plans_customer_idx on installment_plans (customer_id);

create table installments (
  id          uuid primary key default gen_random_uuid(),
  plan_id     uuid not null references installment_plans(id) on delete cascade,
  seq         integer not null check (seq > 0),
  due_date    date not null,
  amount      numeric(12,2) not null check (amount >= 0),
  paid_amount numeric(12,2) not null default 0 check (paid_amount >= 0),
  paid_date   date,
  created_at  timestamptz not null default now(),
  unique (plan_id, seq)
);
create index installments_plan_due_idx on installments (plan_id, due_date, seq);

create table installment_payments (
  id             uuid primary key default gen_random_uuid(),
  installment_id uuid not null references installments(id) on delete cascade,
  payment_id     uuid not null references customer_payments(id) on delete cascade,
  amount         numeric(12,2) not null check (amount > 0),
  paid_date      date not null,
  created_at     timestamptz not null default now()
);
create index installment_payments_installment_idx on installment_payments (installment_id);
create index installment_payments_payment_idx on installment_payments (payment_id);

alter table installment_plans enable row level security;
alter table installments enable row level security;
alter table installment_payments enable row level security;

create policy installment_plans_read on installment_plans for select using (is_admin());
create policy installments_read on installments for select using (is_admin());
create policy installment_payments_read on installment_payments for select using (is_admin());

revoke all on installment_plans, installments, installment_payments from anon, authenticated;
grant select on installment_plans, installments, installment_payments to authenticated;

-- Customer balance now subtracts the down payment taken at sale time.
create or replace view customer_balances with (security_invoker = true) as
select c.id as customer_id, c.name, c.phone,
       c.opening_balance
     + coalesce((select sum(s.total - s.down_payment) from sales s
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
-- record_sale (v5) — EMI plan + down payment at sale time
-- ---------------------------------------------------------------------------
drop function if exists record_sale(uuid, text, text, uuid, text, jsonb, uuid, date, text);

create or replace function record_sale(
  p_client_ref             uuid,
  p_customer_name          text,
  p_customer_phone         text,
  p_payment_method_id      uuid,
  p_note                   text,
  p_items                  jsonb,
  p_customer_id            uuid default null,
  p_next_reminder_date     date default null,
  p_reminder_note          text default null,
  p_down_payment           numeric default 0,
  p_down_payment_method_id uuid default null,
  p_emi_months             integer default null,
  p_emi_first_due          date default null
) returns uuid
language plpgsql security definer set search_path = public as $$
declare
  v_sale_id        uuid;
  v_item           jsonb;
  v_prod           products%rowtype;
  v_item_id        uuid;
  v_qty            int;
  v_price          numeric(12,2);
  v_total          numeric(12,2) := 0;
  v_method         payment_methods%rowtype;
  v_down_method    payment_methods%rowtype;
  v_customer       customers%rowtype;
  v_cust_name      text := nullif(trim(p_customer_name), '');
  v_cust_phone     text := nullif(trim(p_customer_phone), '');
  v_customer_id    uuid;
  v_reminder       date;
  v_reminder_note  text;
  v_down           numeric(12,2) := coalesce(p_down_payment, 0);
  v_down_method_id uuid;
  v_plan_id        uuid;
  v_financed       numeric(12,2);
  v_monthly        numeric(12,2);
  v_amount         numeric(12,2);
  v_due            date;
  i                int;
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

  -- EMI validation ------------------------------------------------------
  if p_emi_months is not null or v_down <> 0 then
    if not v_method.is_credit then
      raise exception 'EMI plans are only for udhaar sales.';
    end if;
    if p_emi_months is null or p_emi_months <= 0 then
      raise exception 'Please enter how many monthly payments.';
    end if;
    if p_emi_first_due is null then
      raise exception 'Please choose the first due date.';
    end if;
    if v_down < 0 then
      raise exception 'Down payment cannot be less than 0.';
    end if;
    if v_down >= v_total then
      raise exception 'Down payment must be less than the total.';
    end if;
    if v_down > 0 then
      if p_down_payment_method_id is null then
        raise exception 'Please choose how the down payment was paid.';
      end if;
      select * into v_down_method from payment_methods
       where id = p_down_payment_method_id and active and not is_credit;
      if not found then
        raise exception 'Please choose how the down payment was paid.';
      end if;
      v_down_method_id := v_down_method.id;
    end if;
  else
    v_down := 0;
  end if;

  insert into sales (client_ref, sold_by, customer_name, customer_phone,
                     customer_id, on_credit, payment_method_id, total, note,
                     next_reminder_date, reminder_note,
                     down_payment, down_payment_method_id)
  values (p_client_ref, auth.uid(), v_cust_name, v_cust_phone,
          v_customer_id, v_method.is_credit, p_payment_method_id, v_total,
          nullif(trim(p_note), ''), v_reminder, v_reminder_note,
          v_down, v_down_method_id)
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

  -- EMI schedule --------------------------------------------------------
  if p_emi_months is not null then
    v_financed := v_total - v_down;
    v_monthly := round(v_financed / p_emi_months, 2);

    insert into installment_plans (sale_id, customer_id, total_price,
                                   down_payment, down_payment_method_id,
                                   financed_amount, months, first_due_date,
                                   created_by)
    values (v_sale_id, v_customer_id, v_total, v_down, v_down_method_id,
            v_financed, p_emi_months, p_emi_first_due, auth.uid())
    returning id into v_plan_id;

    for i in 1..p_emi_months loop
      if i < p_emi_months then
        v_amount := v_monthly;
      else
        v_amount := v_financed - v_monthly * (p_emi_months - 1);
      end if;
      v_due := (p_emi_first_due + ((i - 1) || ' months')::interval)::date;
      insert into installments (plan_id, seq, due_date, amount)
      values (v_plan_id, i, v_due, v_amount);
    end loop;
  end if;

  return v_sale_id;
end $$;

-- ---------------------------------------------------------------------------
-- record_customer_payment (v2) — optional actual payment date + automatic
-- oldest-first allocation to active EMI installments of this customer.
-- ---------------------------------------------------------------------------
drop function if exists record_customer_payment(uuid, uuid, numeric, uuid, text);

create or replace function record_customer_payment(
  p_client_ref        uuid,
  p_customer_id       uuid,
  p_amount            numeric,
  p_payment_method_id uuid,
  p_note              text,
  p_paid_date         date default null
) returns uuid
language plpgsql security definer set search_path = public as $$
declare
  v_payment_id uuid;
  v_method     payment_methods%rowtype;
  v_balance    numeric(14,2);
  v_paid_date  date := coalesce(p_paid_date, current_date);
  v_inst       record;
  v_alloc      numeric(12,2);
  v_remaining  numeric(12,2);
begin
  if not is_admin() then raise exception 'not allowed'; end if;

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
                                 payment_method_id, note, received_by,
                                 paid_date)
  values (p_client_ref, p_customer_id, p_amount, p_payment_method_id,
          nullif(trim(p_note), ''), auth.uid(), v_paid_date)
  returning id into v_payment_id;

  v_remaining := p_amount;
  for v_inst in
    select i.id, i.amount, i.paid_amount
    from installments i
    join installment_plans p on p.id = i.plan_id
    where p.customer_id = p_customer_id
      and p.status = 'active'
      and i.paid_amount < i.amount
    order by i.due_date asc, p.created_at asc, i.seq asc
    for update of i
  loop
    exit when v_remaining <= 0;
    v_alloc := least(v_remaining, v_inst.amount - v_inst.paid_amount);
    if v_alloc > 0 then
      update installments
         set paid_amount = paid_amount + v_alloc,
             paid_date = case
               when paid_amount + v_alloc >= amount - 0.005 then v_paid_date
               else paid_date
             end
       where id = v_inst.id;

      insert into installment_payments (installment_id, payment_id, amount, paid_date)
      values (v_inst.id, v_payment_id, v_alloc, v_paid_date);

      v_remaining := v_remaining - v_alloc;
    end if;
  end loop;

  return v_payment_id;
end $$;

-- ---------------------------------------------------------------------------
-- edit_installment — edit due date and/or amount of an unpaid installment.
-- Editing an amount auto-adjusts the last unpaid installment so the schedule
-- total stays equal to the financed amount (and unpaid sum = remaining).
-- ---------------------------------------------------------------------------
create or replace function edit_installment(
  p_installment_id uuid,
  p_due_date       date default null,
  p_amount         numeric default null
) returns void
language plpgsql security definer set search_path = public as $$
declare
  v_inst   installments%rowtype;
  v_plan   installment_plans%rowtype;
  v_last   installments%rowtype;
  v_new_last numeric(12,2);
begin
  if not is_admin() then raise exception 'not allowed'; end if;

  select * into v_inst from installments where id = p_installment_id for update;
  if not found then raise exception 'Installment not found.'; end if;

  select * into v_plan from installment_plans where id = v_inst.plan_id for update;
  if v_plan.status <> 'active' then
    raise exception 'This payment plan is cancelled.';
  end if;
  if v_inst.paid_amount >= v_inst.amount - 0.005 then
    raise exception 'Paid installments cannot be changed.';
  end if;

  if p_due_date is not null then
    update installments set due_date = p_due_date where id = p_installment_id;
  end if;

  if p_amount is not null then
    if p_amount <= v_inst.paid_amount then
      raise exception 'The amount must be more than what is already paid.';
    end if;

    select * into v_last from installments
     where plan_id = v_inst.plan_id and paid_amount < amount - 0.005
     order by seq desc limit 1
     for update;
    if not found then
      raise exception 'There is no unpaid installment to adjust.';
    end if;

    if v_last.id = v_inst.id then
      if abs(p_amount - v_inst.amount) > 0.005 then
        raise exception 'The last unpaid installment adjusts automatically.';
      end if;
    else
      v_new_last := v_last.amount + (v_inst.amount - p_amount);
      if v_new_last <= v_last.paid_amount + 0.005 then
        raise exception 'That change would leave nothing for the last unpaid installment.';
      end if;

      update installments set amount = p_amount where id = v_inst.id;
      update installments set amount = v_new_last where id = v_last.id;
    end if;
  end if;

  update installment_plans set updated_by = auth.uid(), updated_at = now()
   where id = v_plan.id;
end $$;

-- ---------------------------------------------------------------------------
-- shift_installment_dates — push all unpaid due dates by X days
-- ---------------------------------------------------------------------------
create or replace function shift_installment_dates(
  p_plan_id uuid,
  p_days    integer
) returns void
language plpgsql security definer set search_path = public as $$
declare
  v_plan installment_plans%rowtype;
begin
  if not is_admin() then raise exception 'not allowed'; end if;
  if p_days is null or p_days = 0 then
    raise exception 'Please enter how many days to move the dates.';
  end if;

  select * into v_plan from installment_plans where id = p_plan_id for update;
  if not found then raise exception 'Payment plan not found.'; end if;
  if v_plan.status <> 'active' then
    raise exception 'This payment plan is cancelled.';
  end if;

  update installments
     set due_date = due_date + p_days
   where plan_id = p_plan_id
     and paid_amount < amount - 0.005;

  update installment_plans set updated_by = auth.uid(), updated_at = now()
   where id = p_plan_id;
end $$;

-- ---------------------------------------------------------------------------
-- void_sale (v2) — block/cancel EMI safely before restoring stock
-- ---------------------------------------------------------------------------
create or replace function void_sale(p_sale_id uuid, p_reason text)
returns void
language plpgsql security definer set search_path = public as $$
declare
  v_sale     sales%rowtype;
  v_plan     installment_plans%rowtype;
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

  select * into v_plan from installment_plans
   where sale_id = p_sale_id for update;
  if found and v_plan.status = 'active' then
    if v_plan.down_payment > 0
       or exists (select 1 from installments i
                   where i.plan_id = v_plan.id and i.paid_amount > 0) then
      raise exception 'This sale has EMI payments. Handle the refund before cancelling.';
    end if;
    update installment_plans
       set status = 'cancelled', updated_by = auth.uid(), updated_at = now()
     where id = v_plan.id;
  end if;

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

revoke execute on all functions in schema public from public, anon;
grant execute on all functions in schema public to authenticated, service_role;
