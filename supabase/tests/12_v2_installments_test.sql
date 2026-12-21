-- ShopStock Phase 2 backend tests: Installment payment method, custom schedule
-- builder, rebalancing edits and separation from Udhaar.

\set ON_ERROR_STOP on
\o /dev/null

\set admin 'c1111111-1111-1111-1111-111111111111'
\set emp   'c2222222-2222-2222-2222-222222222222'

reset role;
select set_config('request.jwt.claim.sub', '', false);

insert into auth.users (id, email) values
  (:'admin', 'owner-installments@shop.local'),
  (:'emp',   'ali-installments@shop.local');

insert into profiles (id, full_name, role, active) values
  (:'admin', 'Owner Inst', 'admin',    true),
  (:'emp',   'Ali Inst',   'employee', true);

-- Seeded Installment method + constraint
select tests.assert(
  (select count(*) = 1 and bool_and(is_credit and is_installment and active
                                    and sort_order = 6 and name = 'Installment')
   from payment_methods where is_installment),
  'seeded Installment payment method has credit+installment flags');
select tests.expect_error(
  $$insert into payment_methods (name, is_installment) values ('Bad Inst', true)$$,
  'payment_methods_installment_requires_credit');

select id as cash_id from payment_methods where name = 'Cash' \gset
select id as credit_id from payment_methods
 where is_credit and not is_installment \gset
select id as inst_id from payment_methods where is_installment \gset

select set_config('request.jwt.claim.sub', :'admin', false);
set role authenticated;

select admin_create_customer(jsonb_build_object(
  'name', 'CNIC Customer', 'phone', '03340000001', 'cnic', '35202-5555555-1'
)) as cnic_cust \gset
select admin_create_customer(jsonb_build_object(
  'name', 'No CNIC Customer', 'phone', '03340000002'
)) as plain_cust \gset
select admin_create_customer(jsonb_build_object(
  'name', 'Edit Customer', 'phone', '03340000003', 'cnic', '35202-6666666-2'
)) as edit_cust \gset
select admin_create_customer(jsonb_build_object(
  'name', 'Pay Customer', 'phone', '03340000004', 'cnic', '35202-7777777-3'
)) as pay_cust \gset
select admin_create_customer(jsonb_build_object(
  'name', 'Equal Customer', 'phone', '03340000005', 'cnic', '35202-8888888-4'
)) as equal_cust \gset
select admin_create_customer(jsonb_build_object(
  'name', 'Void Customer', 'phone', '03340000006', 'cnic', '35202-9999999-5'
)) as void_cust \gset

select save_product(
  null,
  '{"name":"Inst p1","track_mode":"quantity","sale_price":30000,"low_stock_threshold":1}'::jsonb,
  20000, 5
) as p1 \gset
select save_product(
  null,
  '{"name":"Inst p2","track_mode":"quantity","sale_price":10000,"low_stock_threshold":1}'::jsonb,
  7000, 5
) as p2 \gset
select save_product(
  null,
  '{"name":"Inst p3","track_mode":"quantity","sale_price":10000,"low_stock_threshold":1}'::jsonb,
  7000, 5
) as p3 \gset
select save_product(
  null,
  '{"name":"Inst p4","track_mode":"quantity","sale_price":1000,"low_stock_threshold":1}'::jsonb,
  500, 5
) as p4 \gset
select save_product(
  null,
  '{"name":"Inst p5","track_mode":"quantity","sale_price":1000,"low_stock_threshold":1}'::jsonb,
  500, 5
) as p5 \gset
select save_product(
  null,
  '{"name":"Inst p6","track_mode":"quantity","sale_price":1000,"low_stock_threshold":1}'::jsonb,
  500, 5
) as p6 \gset

-- ============================================================================
-- record_sale v6 validation
-- ============================================================================
-- Non-installment methods reject installment-only fields
select tests.expect_error(
  format($$select record_sale(%L, null, null, %L, null, %L::jsonb, %L,
      null, null, 0, null, 3, '2026-01-15'::date)$$,
    gen_random_uuid(), :'cash_id',
    format('[{"product_id":"%s","qty":1,"unit_price":1000}]', :'p4'), :'cnic_cust'),
  'Installment plan details are only for Installment sales');

select tests.expect_error(
  format($$select record_sale(%L, null, null, %L, null, %L::jsonb, %L,
      null, null, 100, %L, null, null)$$,
    gen_random_uuid(), :'credit_id',
    format('[{"product_id":"%s","qty":1,"unit_price":1000}]', :'p4'), :'cnic_cust', :'cash_id'),
  'Installment plan details are only for Installment sales');

select tests.expect_error(
  format($$select record_sale(%L, null, null, %L, null, %L::jsonb, %L,
      null, null, 0, null, null, null, '[500,500]'::jsonb)$$,
    gen_random_uuid(), :'cash_id',
    format('[{"product_id":"%s","qty":1,"unit_price":1000}]', :'p4'), :'cnic_cust'),
  'Installment plan details are only for Installment sales');

select tests.expect_error(
  format($$select record_sale(%L, null, null, %L, null, %L::jsonb, null)$$,
    gen_random_uuid(), :'credit_id',
    format('[{"product_id":"%s","qty":1,"unit_price":1000}]', :'p4')),
  'saved customer for udhaar');

-- Installment requires a saved customer with CNIC
select tests.expect_error(
  format($$select record_sale(%L, null, null, %L, null, %L::jsonb, null,
      null, null, 0, null, 3, '2026-01-15'::date)$$,
    gen_random_uuid(), :'inst_id',
    format('[{"product_id":"%s","qty":1,"unit_price":1000}]', :'p4')),
  'Installment sales need a customer with a CNIC');

select tests.expect_error(
  format($$select record_sale(%L, null, null, %L, null, %L::jsonb, %L,
      null, null, 0, null, 3, '2026-01-15'::date)$$,
    gen_random_uuid(), :'inst_id',
    format('[{"product_id":"%s","qty":1,"unit_price":1000}]', :'p4'), :'plain_cust'),
  'Installment sales need a customer with a CNIC');

-- Months / first due / advance validation
select tests.expect_error(
  format($$select record_sale(%L, null, null, %L, null, %L::jsonb, %L,
      null, null, 0, null, null, '2026-01-15'::date)$$,
    gen_random_uuid(), :'inst_id',
    format('[{"product_id":"%s","qty":1,"unit_price":1000}]', :'p4'), :'cnic_cust'),
  'Please enter how many monthly payments');

select tests.expect_error(
  format($$select record_sale(%L, null, null, %L, null, %L::jsonb, %L,
      null, null, 0, null, 121, '2026-01-15'::date)$$,
    gen_random_uuid(), :'inst_id',
    format('[{"product_id":"%s","qty":1,"unit_price":1000}]', :'p4'), :'cnic_cust'),
  'Monthly payments cannot be more than 120');

select tests.expect_error(
  format($$select record_sale(%L, null, null, %L, null, %L::jsonb, %L,
      null, null, 0, null, 3, null)$$,
    gen_random_uuid(), :'inst_id',
    format('[{"product_id":"%s","qty":1,"unit_price":1000}]', :'p4'), :'cnic_cust'),
  'Please choose the first due date');

select tests.expect_error(
  format($$select record_sale(%L, null, null, %L, null, %L::jsonb, %L,
      null, null, -10, %L, 3, '2026-01-15'::date)$$,
    gen_random_uuid(), :'inst_id',
    format('[{"product_id":"%s","qty":1,"unit_price":1000}]', :'p4'), :'cnic_cust', :'cash_id'),
  'Down payment cannot be less than 0');

select tests.expect_error(
  format($$select record_sale(%L, null, null, %L, null, %L::jsonb, %L,
      null, null, 1000, %L, 3, '2026-01-15'::date)$$,
    gen_random_uuid(), :'inst_id',
    format('[{"product_id":"%s","qty":1,"unit_price":1000}]', :'p4'), :'cnic_cust', :'cash_id'),
  'Down payment must be less than the total');

select tests.expect_error(
  format($$select record_sale(%L, null, null, %L, null, %L::jsonb, %L,
      null, null, 100, null, 3, '2026-01-15'::date)$$,
    gen_random_uuid(), :'inst_id',
    format('[{"product_id":"%s","qty":1,"unit_price":1000}]', :'p4'), :'cnic_cust'),
  'choose how the down payment was paid');

select tests.expect_error(
  format($$select record_sale(%L, null, null, %L, null, %L::jsonb, %L,
      null, null, 100, %L, 3, '2026-01-15'::date)$$,
    gen_random_uuid(), :'inst_id',
    format('[{"product_id":"%s","qty":1,"unit_price":1000}]', :'p4'), :'cnic_cust', :'credit_id'),
  'choose how the down payment was paid');

select tests.expect_error(
  format($$select record_sale(%L, null, null, %L, null, %L::jsonb, %L,
      null, null, 100, %L, 3, '2026-01-15'::date)$$,
    gen_random_uuid(), :'inst_id',
    format('[{"product_id":"%s","qty":1,"unit_price":1000}]', :'p4'), :'cnic_cust', :'inst_id'),
  'choose how the down payment was paid');

-- Custom schedule validation
select tests.expect_error(
  format($$select record_sale(%L, null, null, %L, null, %L::jsonb, %L,
      null, null, 0, null, 2, '2026-01-15'::date, '{"a":1}'::jsonb)$$,
    gen_random_uuid(), :'inst_id',
    format('[{"product_id":"%s","qty":1,"unit_price":1000}]', :'p4'), :'cnic_cust'),
  'Installment schedule is not valid');

select tests.expect_error(
  format($$select record_sale(%L, null, null, %L, null, %L::jsonb, %L,
      null, null, 0, null, 2, '2026-01-15'::date, '[500]'::jsonb)$$,
    gen_random_uuid(), :'inst_id',
    format('[{"product_id":"%s","qty":1,"unit_price":1000}]', :'p4'), :'cnic_cust'),
  'one amount per month');

select tests.expect_error(
  format($$select record_sale(%L, null, null, %L, null, %L::jsonb, %L,
      null, null, 0, null, 2, '2026-01-15'::date, '[500,0]'::jsonb)$$,
    gen_random_uuid(), :'inst_id',
    format('[{"product_id":"%s","qty":1,"unit_price":1000}]', :'p4'), :'cnic_cust'),
  'Each monthly payment must be more than 0');

select tests.expect_error(
  format($$select record_sale(%L, null, null, %L, null, %L::jsonb, %L,
      null, null, 0, null, 2, '2026-01-15'::date, '[500,499]'::jsonb)$$,
    gen_random_uuid(), :'inst_id',
    format('[{"product_id":"%s","qty":1,"unit_price":1000}]', :'p4'), :'cnic_cust'),
  'must add up to the remaining amount');

select tests.assert(
  (select qty from products where id = :'p4') = 5,
  'rejected installment sales leave stock unchanged');

-- ============================================================================
-- Custom schedule + advance + idempotency
-- ============================================================================
select record_sale(
  'c3333333-3333-3333-3333-333333333301',
  null, null, :'inst_id', null,
  format('[{"product_id":"%s","qty":1,"unit_price":30000}]', :'p1')::jsonb,
  :'cnic_cust', null, null, 5000, :'cash_id', 4, '2026-02-10'::date,
  '[6000,6250,6250,6500]'::jsonb
) as sale1 \gset
select tests.assert(
  (select total = 30000 and down_payment = 5000
      and down_payment_method_id = :'cash_id' and on_credit
      and payment_method_id = :'inst_id'
      and next_reminder_date is null and reminder_note is null
   from sales where id = :'sale1'),
  'installment sale stores flags, advance and no udhaar reminder');
select tests.assert(
  (select total_price = 30000 and down_payment = 5000 and financed_amount = 25000
      and months = 4 and first_due_date = '2026-02-10'
      and status = 'active' and customer_id = :'cnic_cust'
   from installment_plans where sale_id = :'sale1'),
  'installment plan stores custom schedule totals');
select tests.assert(
  (select count(*) = 4
      and sum(amount) = 25000
      and array_agg(amount order by seq) = array[6000,6250,6250,6500]::numeric[]
   from installments i join installment_plans p on p.id = i.plan_id
   where p.sale_id = :'sale1'),
  'custom monthly amounts are stored exactly');
select tests.assert(
  (select bool_and(due_date = expected) from (
     select i.due_date,
            (date '2026-02-10' + ((i.seq - 1) || ' months')::interval)::date as expected
     from installments i join installment_plans p on p.id = i.plan_id
     where p.sale_id = :'sale1'
   ) s),
  'custom schedule due dates are monthly from first due');
select tests.assert(
  (select balance from customer_balances where customer_id = :'cnic_cust') = 25000,
  'customer balance equals financed amount after advance');
select tests.assert(
  (select qty = 4 from products where id = :'p1'),
  'installment sale decrements stock');

-- Idempotent retry returns same sale and does not duplicate plan/stock
select record_sale(
  'c3333333-3333-3333-3333-333333333301',
  null, null, :'inst_id', null,
  format('[{"product_id":"%s","qty":1,"unit_price":30000}]', :'p1')::jsonb,
  :'cnic_cust', null, null, 5000, :'cash_id', 4, '2026-02-10'::date,
  '[6000,6250,6250,6500]'::jsonb
) as sale1_retry \gset
select tests.assert(
  :'sale1_retry' = :'sale1'
  and (select count(*) = 1 from installment_plans where sale_id = :'sale1')
  and (select qty = 4 from products where id = :'p1'),
  'retrying the same client_ref returns same sale without duplicating');

select id as plan1 from installment_plans where sale_id = :'sale1' \gset

-- ============================================================================
-- Equal split default
-- ============================================================================
select record_sale(
  'c3333333-3333-3333-3333-333333333302',
  null, null, :'inst_id', null,
  format('[{"product_id":"%s","qty":1,"unit_price":10000}]', :'p2')::jsonb,
  :'equal_cust', null, null, 0, null, 3, '2026-03-15'::date
) as sale2 \gset
select tests.assert(
  (select count(*) = 3 and sum(amount) = 10000
      and array_agg(amount order by seq) = array[3333.33,3333.33,3333.34]::numeric[]
   from installments i join installment_plans p on p.id = i.plan_id
   where p.sale_id = :'sale2'),
  'default schedule is equal split with remainder on last month');
select id as plan2 from installment_plans where sale_id = :'sale2' \gset

-- ============================================================================
-- Rebalancing edit_installment v2
-- ============================================================================
select record_sale(
  'c3333333-3333-3333-3333-333333333303',
  null, null, :'inst_id', null,
  format('[{"product_id":"%s","qty":1,"unit_price":10000}]', :'p3')::jsonb,
  :'edit_cust', null, null, 0, null, 3, '2026-04-10'::date
) as sale3 \gset
select id as plan3 from installment_plans where sale_id = :'sale3' \gset
select id as inst3_1 from installments where plan_id = :'plan3' and seq = 1 \gset
select id as inst3_2 from installments where plan_id = :'plan3' and seq = 2 \gset
select id as inst3_3 from installments where plan_id = :'plan3' and seq = 3 \gset

select edit_installment(:'inst3_1', null, 4000);
select tests.assert(
  (select amount = 4000 from installments where id = :'inst3_1'),
  'unpaid installment amount can be edited');
select tests.assert(
  (select array_agg(amount order by seq) = array[4000,3000,3000]::numeric[]
   from installments where plan_id = :'plan3'),
  'editing one month rebalances other unpaid months evenly');
select tests.assert(
  (select sum(amount) = 10000 from installments where plan_id = :'plan3'),
  'schedule total equals financed amount after rebalance');

-- Equal split rounding during rebalance: 15,000 over 5, edit month 1 to 6,000
select record_sale(
  'c3333333-3333-3333-3333-333333333304',
  null, null, :'inst_id', null,
  format('[{"product_id":"%s","qty":1,"unit_price":15000}]', :'p4')::jsonb,
  :'edit_cust', null, null, 0, null, 5, '2026-04-20'::date
) as sale4 \gset
select id as plan4 from installment_plans where sale_id = :'sale4' \gset
select id as inst4_1 from installments where plan_id = :'plan4' and seq = 1 \gset
select edit_installment(:'inst4_1', null, 6000);
select tests.assert(
  (select array_agg(amount order by seq) = array[6000,2250,2250,2250,2250]::numeric[]
   from installments where plan_id = :'plan4'),
  'design example: 15000/5 edit month 1 to 6000 gives 2250 others');

-- Date edit unaffected
select edit_installment(:'inst3_2', '2026-04-20'::date, null);
select tests.assert(
  (select due_date = '2026-04-20' from installments where id = :'inst3_2'),
  'unpaid installment date can be edited');

-- Too high for plan
select tests.expect_error(
  format($$select edit_installment(%L, null, 9999.99)$$, :'inst3_1'),
  'That amount is too high for this plan');
select tests.expect_error(
  format($$select edit_installment(%L, null, -5)$$, :'inst3_2'),
  'amount must be more than what is already paid');
select tests.expect_error(
  format($$select edit_installment(%L, null, 0)$$, :'inst3_2'),
  'amount must be more than what is already paid');

-- Partial payments: fully pay seq1, partial seq2
select record_customer_payment(
  'c4444444-4444-4444-4444-444444444401', :'edit_cust', 4100, :'cash_id',
  'Pay first and part of second', '2026-04-12'::date
);
select tests.assert(
  (select paid_amount = 4000 and amount = 4000 from installments where id = :'inst3_1')
  and (select paid_amount = 100 and amount = 3000 from installments where id = :'inst3_2'),
  'payment allocates to oldest unpaid first');

-- Editing a paid month rejected even for date
select tests.expect_error(
  format($$select edit_installment(%L, '2026-04-30'::date, null)$$, :'inst3_1'),
  'Paid installments cannot be changed');
select tests.expect_error(
  format($$select edit_installment(%L, null, 2000)$$, :'inst3_1'),
  'Paid installments cannot be changed');

-- Below-paid rejection on another month: seq2 already has 100 paid.
-- Editing seq3 (3000) to 5999.50 leaves only 0.50 for seq2 (1.00 paid) -> rejected.
select tests.expect_error(
  format($$select edit_installment(%L, null, 5999.50)$$, :'inst3_3'),
  'That change would make another month less than what is already paid');
select tests.assert(
  (select array_agg(amount order by seq) = array[4000,3000,3000]::numeric[]
   from installments where plan_id = :'plan3'),
  'rejected rebalance leaves schedule unchanged');

-- Editing partially paid month stays above paid and rebalances the other
select edit_installment(:'inst3_2', null, 5000);
select tests.assert(
  (select array_agg(amount order by seq) = array[4000,5000,1000]::numeric[]
   from installments where plan_id = :'plan3')
  and (select sum(amount) = 10000 from installments where plan_id = :'plan3'),
  'partially paid edited month rebalances others with exact sum');
-- seq2 paid 100, new amount 5000 allowed; seq3 becomes 1000.

-- Only unpaid month left cannot be edited
select record_sale(
  'c3333333-3333-3333-3333-333333333305',
  null, null, :'inst_id', null,
  format('[{"product_id":"%s","qty":1,"unit_price":1000}]', :'p5')::jsonb,
  :'pay_cust', null, null, 0, null, 2, '2026-05-10'::date
) as sale5 \gset
select id as plan5 from installment_plans where sale_id = :'sale5' \gset
select id as inst5_1 from installments where plan_id = :'plan5' and seq = 1 \gset
select id as inst5_2 from installments where plan_id = :'plan5' and seq = 2 \gset
select record_customer_payment(
  'c4444444-4444-4444-4444-444444444402', :'pay_cust', 500, :'cash_id',
  'Pay month one', '2026-05-11'::date
);
select tests.expect_error(
  format($$select edit_installment(%L, null, 600)$$, :'inst5_2'),
  'This is the only unpaid month left');
select tests.assert(
  (select amount = 500 from installments where id = :'inst5_2'),
  'only-unpaid rejection leaves amount unchanged');
select tests.expect_error(
  format($$select edit_installment(%L, null, 400)$$, :'inst5_1'),
  'Paid installments cannot be changed');

-- Shift dates still applies to unpaid installments
select shift_installment_dates(:'plan5', 5);
select tests.assert(
  (select due_date = '2026-06-15' from installments where id = :'inst5_2')
  and (select due_date = '2026-05-10' from installments where id = :'inst5_1'),
  'shift moves only unpaid due dates');

-- Payment allocation still works and clears balance when fully paid
select record_customer_payment(
  'c4444444-4444-4444-4444-444444444403', :'pay_cust', 500, :'cash_id',
  'Pay month two', '2026-06-20'::date
);
select tests.assert(
  (select paid_amount = amount and paid_date = '2026-06-20'
   from installments where id = :'inst5_2'),
  'second payment completes plan');
select tests.assert(
  (select balance from customer_balances where customer_id = :'pay_cust') = 0,
  'fully paid installment plan clears balance');

-- ============================================================================
-- Udhaar rejects installment args but plain Udhaar still works
-- ============================================================================
select tests.expect_error(
  format($$select record_sale(%L, null, null, %L, null, %L::jsonb, %L,
      '2026-07-01'::date, 'Call before due', 0, null, null, null, '[500,500]'::jsonb)$$,
    gen_random_uuid(), :'credit_id',
    format('[{"product_id":"%s","qty":1,"unit_price":1000}]', :'p6'), :'plain_cust'),
  'Installment plan details are only for Installment sales');
select tests.expect_error(
  format($$select record_sale(%L, null, null, %L, null, %L::jsonb, %L,
      '2026-07-01'::date, 'Call before due', 0, null, 3, null)$$,
    gen_random_uuid(), :'credit_id',
    format('[{"product_id":"%s","qty":1,"unit_price":1000}]', :'p6'), :'plain_cust'),
  'Installment plan details are only for Installment sales');

select record_sale(
  'c3333333-3333-3333-3333-333333333306',
  null, null, :'credit_id', 'Plain udhaar',
  format('[{"product_id":"%s","qty":1,"unit_price":1000}]', :'p6')::jsonb,
  :'plain_cust', '2026-07-01'::date, 'Call before due'
) as udhaar_sale \gset
select tests.assert(
  (select on_credit and next_reminder_date = '2026-07-01'
      and reminder_note = 'Call before due' and down_payment = 0
   from sales where id = :'udhaar_sale')
  and not exists (select 1 from installment_plans where sale_id = :'udhaar_sale'),
  'plain udhaar still stores reminder and creates no plan');
select tests.assert(
  (select balance from customer_balances where customer_id = :'plain_cust') = 1000,
  'plain udhaar stays in customer balance');

-- ============================================================================
-- Void + permissions + employee cash still works
-- ============================================================================
select tests.expect_error(
  format($$select void_sale(%L, 'Try void with advance')$$, :'sale1'),
  'EMI payments. Handle the refund before cancelling');

select record_sale(
  'c3333333-3333-3333-3333-333333333307',
  null, null, :'inst_id', null,
  format('[{"product_id":"%s","qty":1,"unit_price":1000}]', :'p6')::jsonb,
  :'void_cust', null, null, 0, null, 2, '2026-08-10'::date
) as sale_void \gset
select id as plan_void from installment_plans where sale_id = :'sale_void' \gset
select void_sale(:'sale_void', 'Customer changed mind');
select tests.assert(
  (select status = 'cancelled' from installment_plans where id = :'plan_void')
  and (select qty = 4 from products where id = :'p6'),
  'voiding unpaid installment plan cancels plan and restores stock');

reset role;
select set_config('request.jwt.claim.sub', :'emp', false);
set role authenticated;

select tests.expect_error(
  format($$select record_sale(%L, null, null, %L, null, %L::jsonb, %L,
      null, null, 0, null, 3, '2026-09-01'::date)$$,
    gen_random_uuid(), :'inst_id',
    format('[{"product_id":"%s","qty":1,"unit_price":1000}]', :'p6'), :'cnic_cust'),
  'not allowed');
select tests.expect_error(
  format($$select edit_installment(%L, null, 2000)$$, :'inst3_2'),
  'not allowed');
select tests.assert(
  (select count(*) = 0 from installment_plans)
  and (select count(*) = 0 from installments),
  'employee cannot read installment data');

reset role;
select set_config('request.jwt.claim.sub', '', false);

\o
select 'ALL V2 INSTALLMENT TESTS PASSED' as result;
