-- ShopStock Phase 2 — Installment payment method + schedule builder/rebalance
-- Adds a locked seeded Installment payment method (credit+installment), moves
-- EMI plan creation onto that method with optional custom month amounts, and
-- rebalances other unpaid months evenly when one month is edited.

-- ---------------------------------------------------------------------------
-- Payment method flag + seeded locked Installment method
-- ---------------------------------------------------------------------------
alter table payment_methods
  add column if not exists is_installment boolean not null default false;

alter table payment_methods
  drop constraint if exists payment_methods_installment_requires_credit;
alter table payment_methods
  add constraint payment_methods_installment_requires_credit
  check (not is_installment or is_credit);

insert into payment_methods (name, sort_order, active, is_credit, is_installment)
values ('Installment', 6, true, true, true)
on conflict (name) do update
  set is_credit = true,
      is_installment = true,
      active = true;

-- ---------------------------------------------------------------------------
-- record_sale (v6) — Installment method covers whole bill with custom schedule
-- ---------------------------------------------------------------------------
drop function if exists record_sale(uuid, text, text, uuid, text, jsonb, uuid,
                                    date, text, numeric, uuid, integer, date);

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
  p_emi_first_due          date default null,
  p_installment_amounts    jsonb default null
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
  v_amounts        numeric(12,2)[] := '{}';
  v_val            jsonb;
  v_num            numeric;
  v_financed_cents bigint;
  v_sched_cents    bigint := 0;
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

  if v_method.is_installment and not is_admin() then
    raise exception 'not allowed';
  end if;

  if p_customer_id is not null then
    select * into v_customer from customers where id = p_customer_id;
    if not found then raise exception 'Customer not found.'; end if;
    v_customer_id := v_customer.id;
    v_cust_name := v_customer.name;
    v_cust_phone := v_customer.phone;
  end if;

  for v_item in select * from jsonb_array_elements(p_items) loop
    v_total := v_total + (v_item->>'qty')::int * (v_item->>'unit_price')::numeric;
  end loop;

  if v_method.is_installment then
    if v_customer_id is null
       or nullif(normalize_cnic(v_customer.cnic), '') is null then
      raise exception 'Installment sales need a customer with a CNIC.';
    end if;

    if p_emi_months is null or p_emi_months <= 0 then
      raise exception 'Please enter how many monthly payments.';
    end if;
    if p_emi_months > 120 then
      raise exception 'Monthly payments cannot be more than 120.';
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
       where id = p_down_payment_method_id
         and active
         and not is_credit
         and not is_installment;
      if not found then
        raise exception 'Please choose how the down payment was paid.';
      end if;
      v_down_method_id := v_down_method.id;
    end if;

    v_financed := v_total - v_down;
    if p_installment_amounts is null then
      v_monthly := round(v_financed / p_emi_months, 2);
      for i in 1..p_emi_months loop
        if i < p_emi_months then
          v_amount := v_monthly;
        else
          v_amount := v_financed - v_monthly * (p_emi_months - 1);
        end if;
        v_amounts := array_append(v_amounts, v_amount);
      end loop;
    else
      if jsonb_typeof(p_installment_amounts) <> 'array' then
        raise exception 'Installment schedule is not valid.';
      end if;
      if jsonb_array_length(p_installment_amounts) <> p_emi_months then
        raise exception 'Installment schedule must have one amount per month.';
      end if;

      v_financed_cents := round(v_financed * 100)::bigint;
      for i in 0..p_emi_months - 1 loop
        v_val := p_installment_amounts -> i;
        if jsonb_typeof(v_val) <> 'number' then
          raise exception 'Each monthly payment must be more than 0.';
        end if;
        v_num := (v_val #>> '{}')::numeric;
        if v_num is null or v_num <= 0 then
          raise exception 'Each monthly payment must be more than 0.';
        end if;
        v_num := round(v_num, 2);
        v_sched_cents := v_sched_cents + round(v_num * 100)::bigint;
        v_amounts := array_append(v_amounts, v_num);
      end loop;
      if v_sched_cents <> v_financed_cents then
        raise exception 'Monthly payments must add up to the remaining amount.';
      end if;
    end if;
  else
    if v_method.is_credit and v_customer_id is null then
      raise exception 'Please choose a saved customer for udhaar.';
    end if;
    if p_emi_months is not null
       or v_down <> 0
       or p_installment_amounts is not null
       or p_down_payment_method_id is not null then
      raise exception 'Installment plan details are only for Installment sales.';
    end if;
    if v_method.is_credit then
      v_reminder := p_next_reminder_date;
      v_reminder_note := nullif(trim(p_reminder_note), '');
    end if;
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

  if v_method.is_installment then
    insert into installment_plans (sale_id, customer_id, total_price,
                                   down_payment, down_payment_method_id,
                                   financed_amount, months, first_due_date,
                                   created_by)
    values (v_sale_id, v_customer_id, v_total, v_down, v_down_method_id,
            v_financed, p_emi_months, p_emi_first_due, auth.uid())
    returning id into v_plan_id;

    for i in 1..p_emi_months loop
      v_due := (p_emi_first_due + ((i - 1) || ' months')::interval)::date;
      insert into installments (plan_id, seq, due_date, amount)
      values (v_plan_id, i, v_due, v_amounts[i]);
    end loop;
  end if;

  return v_sale_id;
end $$;

-- ---------------------------------------------------------------------------
-- edit_installment (v2) — edit due date / amount; amount change rebalances
-- other unpaid months evenly in integer cents (remainder on last unpaid).
-- ---------------------------------------------------------------------------
create or replace function edit_installment(
  p_installment_id uuid,
  p_due_date       date default null,
  p_amount         numeric default null
) returns void
language plpgsql security definer set search_path = public as $$
declare
  v_inst              installments%rowtype;
  v_plan              installment_plans%rowtype;
  v_other             installments%rowtype;
  v_other_ids         uuid[] := '{}';
  v_other_amounts     bigint[] := '{}';
  v_other_paid        bigint[] := '{}';
  v_other_count       int;
  v_edited_old_cents  bigint;
  v_edited_new_cents  bigint;
  v_others_cents      bigint := 0;
  v_total_others_cents bigint;
  v_base              bigint;
  v_share             bigint;
  v_paid_cents        bigint;
  i                   int;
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

  if p_amount is not null and abs(p_amount - v_inst.amount) > 0.005 then
    v_paid_cents := round(v_inst.paid_amount * 100)::bigint;
    v_edited_old_cents := round(v_inst.amount * 100)::bigint;
    v_edited_new_cents := round(p_amount * 100)::bigint;
    if p_amount <= v_inst.paid_amount
       or p_amount <= 0
       or v_edited_new_cents <= v_paid_cents then
      raise exception 'The amount must be more than what is already paid.';
    end if;

    -- Lock and collect other unpaid months in seq order.
    for v_other in
      select * from installments
       where plan_id = v_plan.id and id <> p_installment_id
       order by seq
       for update
    loop
      if v_other.paid_amount < v_other.amount - 0.005 then
        v_other_ids := array_append(v_other_ids, v_other.id);
        v_other_amounts := array_append(v_other_amounts,
                                        round(v_other.amount * 100)::bigint);
        v_other_paid := array_append(v_other_paid,
                                     round(v_other.paid_amount * 100)::bigint);
      end if;
    end loop;

    v_other_count := coalesce(array_length(v_other_ids, 1), 0);
    if v_other_count = 0 then
      raise exception 'This is the only unpaid month left, so its amount cannot be changed.';
    end if;

    for i in 1..v_other_count loop
      v_others_cents := v_others_cents + v_other_amounts[i];
    end loop;
    v_total_others_cents := v_others_cents - (v_edited_new_cents - v_edited_old_cents);
    if v_total_others_cents < v_other_count then
      raise exception 'That amount is too high for this plan.';
    end if;

    v_base := v_total_others_cents / v_other_count;
    for i in 1..v_other_count loop
      if i = v_other_count then
        v_share := v_total_others_cents - v_base * (v_other_count - 1);
      else
        v_share := v_base;
      end if;
      if v_share <= v_other_paid[i] then
        raise exception 'That change would make another month less than what is already paid.';
      end if;
    end loop;

    update installments
       set amount = (v_edited_new_cents::numeric / 100)
     where id = p_installment_id;

    for i in 1..v_other_count loop
      if i = v_other_count then
        v_share := v_total_others_cents - v_base * (v_other_count - 1);
      else
        v_share := v_base;
      end if;
      update installments
         set amount = (v_share::numeric / 100)
       where id = v_other_ids[i];
    end loop;
  end if;

  update installment_plans set updated_by = auth.uid(), updated_at = now()
   where id = v_plan.id;
end $$;

revoke execute on all functions in schema public from public, anon;
grant execute on all functions in schema public to authenticated, service_role;
