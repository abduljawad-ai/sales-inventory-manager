-- ShopStock — Opening udhaar balances (plan phase 9: initial stock / udhaar import)
-- Existing customers who already owe money when the shop starts using the app
-- are imported with an opening balance. The balance view adds it to credit
-- sales and subtracts customer payments, so the rest of the app is unchanged.

alter table customers
  add column opening_balance numeric(12,2) not null default 0
  check (opening_balance >= 0);

drop view customer_balances;
create view customer_balances with (security_invoker = true) as
select c.id as customer_id, c.name, c.phone,
       c.opening_balance
     + coalesce((select sum(s.total) from sales s
                  where s.customer_id = c.id and s.on_credit and not s.voided), 0)
     - coalesce((select sum(p.amount) from customer_payments p
                  where p.customer_id = c.id), 0) as balance
from customers c;

revoke all on customer_balances from anon, authenticated;
grant select on customer_balances to authenticated;

-- ---------------------------------------------------------------------------
-- save_customer_opening_balance — admin-only import helper.
-- Matches customers by phone number (the same rule as udhaar sales), so
-- running the import again updates the balance instead of duplicating.
-- ---------------------------------------------------------------------------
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

  insert into customers (name, phone, opening_balance)
  values (v_name, v_phone, p_amount)
  on conflict (phone) do update
    set name = excluded.name,
        opening_balance = excluded.opening_balance
  returning id into v_id;

  return v_id;
end $$;

revoke execute on all functions in schema public from public, anon;
grant execute on all functions in schema public to authenticated, service_role;
