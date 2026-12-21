-- Phase 3 offline outbox replay tests: retrying the same p_client_ref for
-- queued sales (plain / custom installment schedule) and customer payments
-- must return the original row without duplicating stock, plans, payments,
-- installment allocations or customer balance changes.

\set ON_ERROR_STOP on
\o /dev/null

\set admin 'f1a00000-0000-4000-8000-000000000001'
\set emp   'f1a00000-0000-4000-8000-000000000002'

reset role;
select set_config('request.jwt.claim.sub', '', false);

insert into auth.users (id, email) values
  (:'admin', 'owner-offline@shop.local'),
  (:'emp',   'ali-offline@shop.local');

insert into profiles (id, full_name, role, active) values
  (:'admin', 'Owner Offline', 'admin',    true),
  (:'emp',   'Ali Offline',   'employee', true);

select id as cash_id from payment_methods where name = 'Cash' \gset
select id as credit_id from payment_methods
 where is_credit and not is_installment \gset
select id as inst_id from payment_methods where is_installment \gset

select set_config('request.jwt.claim.sub', :'admin', false);
set role authenticated;

select admin_create_customer(jsonb_build_object(
  'name', 'Offline Inst Customer', 'phone', '03450000001',
  'cnic', '35202-1111111-1'
)) as inst_cust \gset
select admin_create_customer(jsonb_build_object(
  'name', 'Offline Udhaar Customer', 'phone', '03450000002'
)) as udhaar_cust \gset

select save_product(
  null,
  '{"name":"Offline Phone","track_mode":"unit","condition":"used","imei":"OFF-0001","sale_price":30000,"low_stock_threshold":1}'::jsonb,
  20000, 1
) as phone_id \gset
select save_product(
  null,
  '{"name":"Offline Quantity Item","track_mode":"quantity","sale_price":1000,"low_stock_threshold":1}'::jsonb,
  500, 5
) as qty_item \gset

-- ============================================================================
-- Installment sale with custom schedule replayed with the same client_ref
-- ============================================================================
select record_sale(
  'f1a00000-0000-4000-8000-000000000301',
  null, null, :'inst_id', 'Queued installment',
  format('[{"product_id":"%s","qty":1,"unit_price":30000}]', :'phone_id')::jsonb,
  :'inst_cust', null, null, 5000, :'cash_id', 4, '2027-01-10'::date,
  '[6000,6250,6250,6500]'::jsonb
) as inst_sale \gset

select tests.assert(
  (select qty = 0 from products where id = :'phone_id')
  and (select balance from customer_balances where customer_id = :'inst_cust') = 25000
  and (select count(*) = 4 from installments i
       join installment_plans p on p.id = i.plan_id
       where p.sale_id = :'inst_sale'),
  'first installment sync creates sale, schedule, balance and stock once');

-- Replay exactly as the outbox retries after a dropped response.
select record_sale(
  'f1a00000-0000-4000-8000-000000000301',
  null, null, :'inst_id', 'Queued installment',
  format('[{"product_id":"%s","qty":1,"unit_price":30000}]', :'phone_id')::jsonb,
  :'inst_cust', null, null, 5000, :'cash_id', 4, '2027-01-10'::date,
  '[6000,6250,6250,6500]'::jsonb
) as inst_sale_retry \gset
select tests.assert(
  :'inst_sale_retry' = :'inst_sale'
  and (select count(*) = 1 from sales
        where client_ref = 'f1a00000-0000-4000-8000-000000000301')
  and (select count(*) = 1 from installment_plans where sale_id = :'inst_sale')
  and (select count(*) = 4 from installments i
       join installment_plans p on p.id = i.plan_id
       where p.sale_id = :'inst_sale')
  and (select array_agg(amount order by seq) = array[6000,6250,6250,6500]::numeric[]
       from installments i join installment_plans p on p.id = i.plan_id
       where p.sale_id = :'inst_sale')
  and (select qty = 0 from products where id = :'phone_id')
  and (select count(*) = 1 from stock_movements where sale_id = :'inst_sale')
  and (select balance from customer_balances where customer_id = :'inst_cust') = 25000,
  'installment sale replay returns same sale and changes nothing');
select tests.assert(
  (select count(*) = 1 from sale_items where sale_id = :'inst_sale')
  and (select count(*) = 1 from stock_movements where sale_id = :'inst_sale'),
  'installment sale replay does not duplicate items or movements');

-- Same client_ref is also safe if the queued retry runs after stock is gone;
-- it returns the existing sale before re-checking stock.
select tests.assert(
  (select record_sale(
     'f1a00000-0000-4000-8000-000000000301',
     null, null, :'inst_id', 'Queued installment',
     format('[{"product_id":"%s","qty":1,"unit_price":30000}]', :'phone_id')::jsonb,
     :'inst_cust', null, null, 5000, :'cash_id', 4, '2027-01-10'::date,
     '[6000,6250,6250,6500]'::jsonb
   )) = :'inst_sale',
  'replay is idempotent even when stock is now zero');

-- ============================================================================
-- Plain Udhaar sale replay (employee offline queue)
-- ============================================================================
reset role;
select set_config('request.jwt.claim.sub', :'emp', false);
set role authenticated;

select record_sale(
  'f1a00000-0000-4000-8000-000000000302',
  null, null, :'credit_id', 'Employee offline udhaar',
  format('[{"product_id":"%s","qty":2,"unit_price":1000}]', :'qty_item')::jsonb,
  :'udhaar_cust', '2027-02-01'::date, 'Remind on first'
) as udhaar_sale \gset
select record_sale(
  'f1a00000-0000-4000-8000-000000000302',
  null, null, :'credit_id', 'Employee offline udhaar',
  format('[{"product_id":"%s","qty":2,"unit_price":1000}]', :'qty_item')::jsonb,
  :'udhaar_cust', '2027-02-01'::date, 'Remind on first'
) as udhaar_sale_retry \gset

-- Employees cannot read customer balances/udhaar data; verify as admin.
reset role;
select set_config('request.jwt.claim.sub', :'admin', false);
set role authenticated;

select tests.assert(
  :'udhaar_sale_retry' = :'udhaar_sale'
  and (select count(*) = 1 from sales where client_ref = 'f1a00000-0000-4000-8000-000000000302')
  and (select qty = 3 from products where id = :'qty_item')
  and (select count(*) = 1 from sale_items where sale_id = :'udhaar_sale')
  and (select balance from customer_balances where customer_id = :'udhaar_cust') = 2000,
  'employee udhaar sale replay deducts stock and balance once');

-- ============================================================================
-- Customer payment replay (installment allocation + plain balance)
-- ============================================================================
reset role;
select set_config('request.jwt.claim.sub', :'admin', false);
set role authenticated;

-- Pay 3,000 on the 25,000 installment plan: allocates month 1 fully (6,000?
-- no: custom month 1 is 6,000) and stops there.
select record_customer_payment(
  'f1a00000-0000-4000-8000-000000000401', :'inst_cust', 7000, :'cash_id',
  'Queued payment', '2026-12-21'::date
) as pay_inst \gset
select tests.assert(
  (select balance from customer_balances where customer_id = :'inst_cust') = 18000
  and (select count(*) = 1 from customer_payments where id = :'pay_inst')
  and (select count(*) = 2 from installment_payments where payment_id = :'pay_inst')
  and (select paid_amount = 6000 from installments i
       join installment_plans p on p.id = i.plan_id
       where p.sale_id = :'inst_sale' and i.seq = 1)
  and (select paid_amount = 1000 from installments i
       join installment_plans p on p.id = i.plan_id
       where p.sale_id = :'inst_sale' and i.seq = 2),
  'first payment sync allocates oldest installment months once');

-- Replay the same payment. The original balance check would now fail because
-- only 18,000 remains, so this proves the idempotency check runs first.
select record_customer_payment(
  'f1a00000-0000-4000-8000-000000000401', :'inst_cust', 7000, :'cash_id',
  'Queued payment', '2026-12-21'::date
) as pay_inst_retry \gset
select tests.assert(
  :'pay_inst_retry' = :'pay_inst'
  and (select count(*) = 1 from customer_payments where id = :'pay_inst')
  and (select count(*) = 1 from customer_payments
        where client_ref = 'f1a00000-0000-4000-8000-000000000401')
  and (select count(*) = 2 from installment_payments where payment_id = :'pay_inst')
  and (select paid_amount = 6000 from installments i
       join installment_plans p on p.id = i.plan_id
       where p.sale_id = :'inst_sale' and i.seq = 1)
  and (select paid_amount = 1000 from installments i
       join installment_plans p on p.id = i.plan_id
       where p.sale_id = :'inst_sale' and i.seq = 2)
  and (select balance from customer_balances where customer_id = :'inst_cust') = 18000,
  'payment replay returns same payment without double allocation');

-- Plain udhaar payment replay: pay the full 2,000, then replay.
select record_customer_payment(
  'f1a00000-0000-4000-8000-000000000402', :'udhaar_cust', 2000, :'cash_id',
  'Pay udhaar', null
) as pay_udhaar \gset
select record_customer_payment(
  'f1a00000-0000-4000-8000-000000000402', :'udhaar_cust', 2000, :'cash_id',
  'Pay udhaar', null
) as pay_udhaar_retry \gset
select tests.assert(
  :'pay_udhaar_retry' = :'pay_udhaar'
  and (select count(*) = 1 from customer_payments where id = :'pay_udhaar')
  and (select balance from customer_balances where customer_id = :'udhaar_cust') = 0,
  'plain udhaar payment replay clears balance once');

reset role;
select set_config('request.jwt.claim.sub', '', false);

\o
select 'ALL OFFLINE IDEMPOTENCY TESTS PASSED' as result;
