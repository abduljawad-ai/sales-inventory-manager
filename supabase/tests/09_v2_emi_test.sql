-- V2-4 backend tests: EMI plans, scheduling, payment allocation, editing,
-- date shifting and safe void handling.

\set ON_ERROR_STOP on
\o /dev/null

\set admin 'f1111111-1111-1111-1111-111111111111'
\set emp   'f2222222-2222-2222-2222-222222222222'

reset role;
select set_config('request.jwt.claim.sub', '', false);

insert into auth.users (id, email) values
  (:'admin', 'owner-emi@shop.local'),
  (:'emp',   'ali-emi@shop.local');

insert into profiles (id, full_name, role, active) values
  (:'admin', 'Owner EMI', 'admin',    true),
  (:'emp',   'Ali EMI',   'employee', true);

select id as cash_id from payment_methods where name = 'Cash' \gset
select id as credit_id from payment_methods where is_credit and not is_installment \gset
select id as inst_id from payment_methods where is_installment \gset

select set_config('request.jwt.claim.sub', :'admin', false);
set role authenticated;

select admin_create_customer('{"name":"EMI Customer","phone":"03330000001","cnic":"35202-2000001-1"}'::jsonb) as cust1 \gset
select admin_create_customer('{"name":"On Time Customer","phone":"03330000002","cnic":"35202-2000002-2"}'::jsonb) as cust2 \gset
select admin_create_customer('{"name":"Edit Plan Customer","phone":"03330000003","cnic":"35202-2000003-3"}'::jsonb) as cust3 \gset
select admin_create_customer('{"name":"Void Plan Customer","phone":"03330000004","cnic":"35202-2000004-4"}'::jsonb) as cust4 \gset

select save_product(
  null,
  '{"name":"EMI phone A","track_mode":"quantity","sale_price":1000,"low_stock_threshold":2}'::jsonb,
  600, 10
) as p1 \gset
select save_product(
  null,
  '{"name":"EMI phone B","track_mode":"quantity","sale_price":1000,"low_stock_threshold":2}'::jsonb,
  600, 10
) as p2 \gset
select save_product(
  null,
  '{"name":"EMI phone C","track_mode":"quantity","sale_price":1000,"low_stock_threshold":2}'::jsonb,
  600, 10
) as p3 \gset
select save_product(
  null,
  '{"name":"EMI phone D","track_mode":"quantity","sale_price":1000,"low_stock_threshold":2}'::jsonb,
  600, 10
) as p4 \gset
select save_product(
  null,
  '{"name":"EMI phone E","track_mode":"quantity","sale_price":1000,"low_stock_threshold":2}'::jsonb,
  600, 10
) as p5 \gset

-- ============================================================================
-- Validation
-- ============================================================================
select tests.expect_error(
  format($$select record_sale(%L, null, null, %L, null, %L::jsonb, %L,
      null, null, 0, null, 3, '2026-01-15'::date)$$,
    gen_random_uuid(), :'cash_id',
    format('[{"product_id":"%s","qty":1,"unit_price":1000}]', :'p1'), :'cust1'),
  'Installment plan details are only for Installment sales');

select tests.expect_error(
  format($$select record_sale(%L, null, null, %L, null, %L::jsonb, %L,
      null, null, 100, %L, null, '2026-01-15'::date)$$,
    gen_random_uuid(), :'inst_id',
    format('[{"product_id":"%s","qty":1,"unit_price":1000}]', :'p1'), :'cust1', :'cash_id'),
  'Please enter how many monthly payments');

select tests.expect_error(
  format($$select record_sale(%L, null, null, %L, null, %L::jsonb, %L,
      null, null, 0, null, 3, null)$$,
    gen_random_uuid(), :'inst_id',
    format('[{"product_id":"%s","qty":1,"unit_price":1000}]', :'p1'), :'cust1'),
  'Please choose the first due date');

select tests.expect_error(
  format($$select record_sale(%L, null, null, %L, null, %L::jsonb, %L,
      null, null, 100, null, 3, '2026-01-15'::date)$$,
    gen_random_uuid(), :'inst_id',
    format('[{"product_id":"%s","qty":1,"unit_price":1000}]', :'p1'), :'cust1'),
  'choose how the down payment was paid');

select tests.expect_error(
  format($$select record_sale(%L, null, null, %L, null, %L::jsonb, %L,
      null, null, 100, %L, 3, '2026-01-15'::date)$$,
    gen_random_uuid(), :'inst_id',
    format('[{"product_id":"%s","qty":1,"unit_price":1000}]', :'p1'), :'cust1', :'inst_id'),
  'choose how the down payment was paid');

select tests.expect_error(
  format($$select record_sale(%L, null, null, %L, null, %L::jsonb, %L,
      null, null, 1000, %L, 3, '2026-01-15'::date)$$,
    gen_random_uuid(), :'inst_id',
    format('[{"product_id":"%s","qty":1,"unit_price":1000}]', :'p1'), :'cust1', :'cash_id'),
  'must be less than the total');

select tests.expect_error(
  format($$select record_sale(%L, null, null, %L, null, %L::jsonb, %L,
      null, null, -10, %L, 3, '2026-01-15'::date)$$,
    gen_random_uuid(), :'inst_id',
    format('[{"product_id":"%s","qty":1,"unit_price":1000}]', :'p1'), :'cust1', :'cash_id'),
  'Down payment cannot be less than 0');

select tests.assert(
  (select qty from products where id = :'p1') = 10,
  'rejected EMI sales leave stock unchanged');

-- ============================================================================
-- Plan 1: down payment 100, 3 monthly payments of 300
-- ============================================================================
select record_sale(
  'b1111111-1111-1111-1111-111111111111',
  null, null, :'inst_id', null,
  format('[{"product_id":"%s","qty":1,"unit_price":1000}]', :'p1')::jsonb,
  :'cust1', null, null, 100, :'cash_id', 3, '2026-01-15'::date
) as sale1 \gset

select tests.assert(
  (select total = 1000 and down_payment = 100
      and down_payment_method_id = :'cash_id' and on_credit
   from sales where id = :'sale1'),
  'sale stores total and down payment');
select tests.assert(
  (select total_price = 1000 and down_payment = 100 and financed_amount = 900
      and months = 3 and first_due_date = '2026-01-15'
      and status = 'active' and customer_id = :'cust1'
      and down_payment_method_id = :'cash_id'
   from installment_plans where sale_id = :'sale1'),
  'EMI plan stores totals, months and first due date');
select tests.assert(
  (select count(*) = 3 and sum(amount) = 900
      and min(amount) = 300 and max(amount) = 300
   from installments i join installment_plans p on p.id = i.plan_id
   where p.sale_id = :'sale1'),
  'schedule creates 3 equal installments totaling financed amount');
select tests.assert(
  (select bool_and(due_date = expected) from (
     select i.due_date, (date '2026-01-15' + ((i.seq - 1) || ' months')::interval)::date as expected
     from installments i join installment_plans p on p.id = i.plan_id
     where p.sale_id = :'sale1'
   ) s),
  'installment due dates are monthly from first due date');
select tests.assert(
  (select balance from customer_balances where customer_id = :'cust1') = 900,
  'customer balance equals financed amount after down payment');
select tests.assert(
  (select qty from products where id = :'p1') = 9,
  'EMI sale decrements stock');

select id as plan1 from installment_plans where sale_id = :'sale1' \gset
select id as inst1 from installments where plan_id = :'plan1' and seq = 1 \gset
select id as inst2 from installments where plan_id = :'plan1' and seq = 2 \gset
select id as inst3 from installments where plan_id = :'plan1' and seq = 3 \gset

-- ============================================================================
-- Payment allocation oldest-first + actual payment date
-- ============================================================================
-- Partial payment on first installment (early payment date)
select record_customer_payment(
  'b2222222-2222-2222-2222-222222222222', :'cust1', 200, :'cash_id',
  'First part', '2026-01-10'::date
) as pay1 \gset
select tests.assert(
  (select balance from customer_balances where customer_id = :'cust1') = 700,
  'payment reduces customer balance');
select tests.assert(
  (select paid_amount = 200 and paid_date is null
   from installments where id = :'inst1'),
  'partial payment leaves installment partly paid');
select tests.assert(
  (select count(*) = 1 and sum(amount) = 200 and min(paid_date) = '2026-01-10'
   from installment_payments where payment_id = :'pay1' and installment_id = :'inst1'),
  'allocation records actual payment date');
select tests.assert(
  (select paid_amount = 0 from installments where id = :'inst2'),
  'later installments untouched by partial payment');

-- Complete first installment late (due Jan 15, paid Jan 20)
select record_customer_payment(
  'b3333333-3333-3333-3333-333333333333', :'cust1', 100, :'cash_id',
  'Rest of first', '2026-01-20'::date
) as pay2 \gset
select tests.assert(
  (select paid_amount = 300 and paid_date = '2026-01-20'
   from installments where id = :'inst1'),
  'completing installment records actual paid date');
select tests.assert(
  (select paid_date > due_date and paid_date - due_date = 5
   from installments where id = :'inst1'),
  'late installment derives 5 days late');
select tests.assert(
  (select balance from customer_balances where customer_id = :'cust1') = 600,
  'balance after second payment');

-- Third payment spans installments 2 (paid early) and 3 (partial)
select record_customer_payment(
  'b4444444-4444-4444-4444-444444444444', :'cust1', 400, :'cash_id',
  'February payment', '2026-02-10'::date
) as pay3 \gset
select tests.assert(
  (select paid_amount = 300 and paid_date = '2026-02-10'
   from installments where id = :'inst2'),
  'payment pays oldest unpaid installment first');
select tests.assert(
  (select paid_date < due_date and due_date - paid_date = 5
   from installments where id = :'inst2'),
  'early installment derives 5 days early');
select tests.assert(
  (select paid_amount = 100 and paid_date is null
   from installments where id = :'inst3'),
  'remainder spills to next installment as partial');
select tests.assert(
  (select sum(amount) = 400 from installment_payments where payment_id = :'pay3'),
  'one payment allocation keeps full amount');
select tests.assert(
  (select balance from customer_balances where customer_id = :'cust1') = 200,
  'balance after third payment');

select tests.expect_error(
  format($$select record_customer_payment(%L, %L, 200.01, %L, null, '2026-03-01'::date)$$,
    gen_random_uuid(), :'cust1', :'cash_id'),
  'cannot be more than what the customer owes');

-- Final payment late by 1 day (due Mar 15, paid Mar 16)
select record_customer_payment(
  'b5555555-5555-5555-5555-555555555555', :'cust1', 200, :'cash_id',
  'Final payment', '2026-03-16'::date
) as pay4 \gset
select tests.assert(
  (select paid_amount = 300 and paid_date = '2026-03-16'
   from installments where id = :'inst3'),
  'final payment completes plan');
select tests.assert(
  (select paid_date > due_date and paid_date - due_date = 1
   from installments where id = :'inst3'),
  'final installment derives 1 day late');
select tests.assert(
  (select balance from customer_balances where customer_id = :'cust1') = 0,
  'plan fully paid clears balance');
select tests.assert(
  (select sum(ip.amount) = 900
   from installment_payments ip
   join installments i on i.id = ip.installment_id
   where i.plan_id = :'plan1'),
  'all payment allocations total financed amount');

-- ============================================================================
-- On-time tag + rounding on last installment
-- ============================================================================
select record_sale(
  'b6666666-6666-6666-6666-666666666666',
  null, null, :'inst_id', null,
  format('[{"product_id":"%s","qty":1,"unit_price":1000}]', :'p2')::jsonb,
  :'cust2', null, null, 0, null, 3, '2026-04-10'::date
) as sale2 \gset
select tests.assert(
  (select sum(amount) = 1000 and max(amount) = 333.34 and min(amount) = 333.33
   from installments i join installment_plans p on p.id = i.plan_id
   where p.sale_id = :'sale2'),
  'rounding difference goes to last installment');
select id as plan2 from installment_plans where sale_id = :'sale2' \gset
select id as inst2_1 from installments where plan_id = :'plan2' and seq = 1 \gset
select record_customer_payment(
  'b7777777-7777-7777-7777-777777777777', :'cust2', 1000, :'cash_id',
  'Paid on due date', '2026-04-10'::date
);
select tests.assert(
  (select paid_amount = amount and paid_date = due_date
   from installments where id = :'inst2_1'),
  'paid on due date is on time');
select tests.assert(
  (select paid_amount = amount and paid_date = '2026-04-10'
   from installments i join installment_plans p on p.id = i.plan_id
   where p.sale_id = :'sale2' and i.seq = 2),
  'second installment is allocated and paid early');
select tests.assert(
  (select paid_amount = amount and paid_date = '2026-04-10'
   from installments i join installment_plans p on p.id = i.plan_id
   where p.sale_id = :'sale2' and i.seq = 3),
  'third installment is allocated and paid early');
select tests.assert(
  (select bool_and(paid_amount = amount)
   from installments i join installment_plans p on p.id = i.plan_id
   where p.sale_id = :'sale2'),
  'all installments on plan are fully paid');

-- ============================================================================
-- Edit unpaid installments, auto-adjust last, shift dates
-- ============================================================================
select record_sale(
  'b8888888-8888-8888-8888-888888888888',
  null, null, :'inst_id', null,
  format('[{"product_id":"%s","qty":1,"unit_price":1000}]', :'p3')::jsonb,
  :'cust3', null, null, 0, null, 3, '2026-05-10'::date
) as sale3 \gset
select id as plan3 from installment_plans where sale_id = :'sale3' \gset
select id as inst3_1 from installments where plan_id = :'plan3' and seq = 1 \gset
select id as inst3_2 from installments where plan_id = :'plan3' and seq = 2 \gset
select id as inst3_3 from installments where plan_id = :'plan3' and seq = 3 \gset

; -- no-op separator
select edit_installment(:'inst3_1', null, 400);
select tests.assert(
  (select amount = 400 from installments where id = :'inst3_1'),
  'unpaid installment amount can be edited');
select tests.assert(
  (select array_agg(amount order by seq) = array[400,300,300]::numeric[]
   from installments where plan_id = :'plan3'),
  'editing amount rebalances other unpaid installments evenly');
select tests.assert(
  (select sum(amount) = 1000
   from installments where plan_id = :'plan3'),
  'schedule total stays equal to price after amount edit');

select edit_installment(:'inst3_2', '2026-05-20'::date, null);
select tests.assert(
  (select due_date = '2026-05-20' from installments where id = :'inst3_2'),
  'unpaid installment date can be edited');

select edit_installment(:'inst3_3', null, 260);
select tests.assert(
  (select array_agg(amount order by seq) = array[370,370,260]::numeric[]
   from installments where plan_id = :'plan3'),
  'editing last month rebalances the other unpaid months');
select tests.expect_error(
  format($$select edit_installment(%L, null, -5)$$, :'inst3_2'),
  'amount must be more than what is already paid');
select tests.expect_error(
  $$select edit_installment(gen_random_uuid(), '2026-05-20'::date, null)$$,
  'Installment not found');

-- Paid installments from plan1 are locked
select tests.expect_error(
  format($$select edit_installment(%L, '2026-02-01'::date, null)$$, :'inst1'),
  'Paid installments cannot be changed');
select tests.expect_error(
  format($$select edit_installment(%L, null, 100)$$, :'inst1'),
  'Paid installments cannot be changed');

-- Shift remaining dates on plan3
select shift_installment_dates(:'plan3', 5);
select tests.assert(
  (select due_date = '2026-05-15' from installments where id = :'inst3_1')
  and (select due_date = '2026-05-25' from installments where id = :'inst3_2')
  and (select due_date = '2026-07-15' from installments where id = :'inst3_3'),
  'shift moves all unpaid due dates by days');
select tests.expect_error(
  format($$select shift_installment_dates(%L, 0)$$, :'plan3'),
  'Enter how many days to move the dates');
select tests.expect_error(
  $$select shift_installment_dates(gen_random_uuid(), 5)$$,
  'Payment plan not found');

-- Partial payment then shift: partly paid installment still shifts
select record_customer_payment(
  'b9999999-9999-9999-9999-999999999999', :'cust3', 50, :'cash_id',
  'Small part', '2026-05-12'::date
);
select tests.assert(
  (select paid_amount = 50 and paid_date is null from installments where id = :'inst3_1'),
  'partial payment recorded on edited schedule');
select shift_installment_dates(:'plan3', 2);
select tests.assert(
  (select due_date = '2026-05-17' from installments where id = :'inst3_1'),
  'partly paid installment still shifts with remaining dates');

-- ============================================================================
-- Void handling
-- ============================================================================
-- Plan1 has payments: void is blocked
select tests.expect_error(
  format($$select void_sale(%L, 'Try void with EMI payments')$$, :'sale1'),
  'EMI payments. Handle the refund before cancelling');
select tests.assert(
  (select not voided from sales where id = :'sale1')
  and (select status = 'active' from installment_plans where id = :'plan1')
  and (select qty = 9 from products where id = :'p1'),
  'blocked void leaves sale, plan and stock unchanged');

-- Plan with down payment but no installment payments: void is blocked
select record_sale(
  'baaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa',
  null, null, :'inst_id', null,
  format('[{"product_id":"%s","qty":1,"unit_price":1000}]', :'p4')::jsonb,
  :'cust4', null, null, 100, :'cash_id', 2, '2026-07-10'::date
) as sale4 \gset
select tests.expect_error(
  format($$select void_sale(%L, 'Try void with down payment')$$, :'sale4'),
  'EMI payments. Handle the refund before cancelling');

-- Plan with no down payment and no payments: void cancels plan and restores stock
select record_sale(
  'bccccccc-cccc-cccc-cccc-cccccccccccc',
  null, null, :'inst_id', null,
  format('[{"product_id":"%s","qty":1,"unit_price":1000}]', :'p5')::jsonb,
  :'cust4', null, null, 0, null, 2, '2026-08-10'::date
) as sale5 \gset
select id as plan5 from installment_plans where sale_id = :'sale5' \gset
select id as inst5_1 from installments where plan_id = :'plan5' and seq = 1 \gset
select id as sale2_plan2 from installment_plans where sale_id = :'sale2' \gset

; -- separator
select void_sale(:'sale5', 'Customer changed mind');
select tests.assert(
  (select voided from sales where id = :'sale5')
  and (select status = 'cancelled' from installment_plans where id = :'plan5')
  and (select qty = 10 from products where id = :'p5'),
  'voiding unpaid plan cancels plan and restores stock');
select tests.assert(
  (select balance from customer_balances where customer_id = :'cust4') = 900,
  'voided plan balance cleared; only sale4 financed amount remains');

select tests.expect_error(
  format($$select edit_installment(%L, '2026-09-01'::date, null)$$, :'inst5_1'),
  'This payment plan is cancelled');
select tests.expect_error(
  format($$select shift_installment_dates(%L, 5)$$, :'plan5'),
  'This payment plan is cancelled');

-- ============================================================================
-- Realtime publication
-- ============================================================================
select tests.assert(
  (select count(*) from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename in ('installment_plans', 'installments')) = 2,
  'EMI plan and installment tables are published for Realtime');

-- ============================================================================
-- Permissions
-- ============================================================================
reset role;
select set_config('request.jwt.claim.sub', :'emp', false);
set role authenticated;

select tests.expect_error(
  format($$select edit_installment(%L, null, 300)$$, :'inst3_2'),
  'not allowed');
select tests.expect_error(
  format($$select shift_installment_dates(%L, 5)$$, :'plan3'),
  'not allowed');
select tests.expect_error(
  format($$select record_customer_payment(%L, %L, 10, %L, null, '2026-05-01'::date)$$,
    gen_random_uuid(), :'cust3', :'cash_id'),
  'not allowed');
select tests.assert((select count(*) from installment_plans) = 0, 'employee cannot read plans');
select tests.assert((select count(*) from installments) = 0, 'employee cannot read installments');
select tests.assert((select count(*) from installment_payments) = 0, 'employee cannot read allocations');
select tests.expect_error(
  $$insert into installments (plan_id, seq, due_date, amount)
    values (gen_random_uuid(), 1, '2026-01-01', 10)$$,
  'permission denied');

reset role;
set role anon;
select tests.expect_error(
  $$select edit_installment(gen_random_uuid(), null, 10)$$,
  'permission denied');
select tests.expect_error('select count(*) from installment_plans', 'permission denied');

reset role;
select set_config('request.jwt.claim.sub', '', false);

\o
select 'ALL V2 EMI TESTS PASSED' as result;
