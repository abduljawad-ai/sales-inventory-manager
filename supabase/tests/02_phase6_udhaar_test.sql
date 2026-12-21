-- Phase 6 backend tests: Udhaar ledger (plan sections 15, 18)
-- Runs after 01_phase1_backend_test.sql and migrations through 0005.

\set ON_ERROR_STOP on
\o /dev/null

\set admin '44444444-4444-4444-4444-444444444444'
\set emp   '55555555-5555-5555-5555-555555555555'

reset role;
select set_config('request.jwt.claim.sub', '', false);

insert into auth.users (id, email) values
  (:'admin', 'owner2@shop.local'),
  (:'emp',   'ali2@shop.local');

insert into profiles (id, full_name, role, active) values
  (:'admin', 'Owner Two', 'admin',    true),
  (:'emp',   'Ali Two',   'employee', true);

select id as credit_id from payment_methods where is_credit and not is_installment \gset
select id as cash_id from payment_methods where name = 'Cash' \gset

select tests.assert((select count(*) from payment_methods where is_credit and not is_installment) = 1, 'one udhaar credit payment method seeded');
select tests.assert((select name from payment_methods where is_credit and not is_installment) = 'Udhaar (pay later)', 'credit method name');
select tests.assert((select is_credit from payment_methods where id = :'credit_id'), 'credit method flagged');

-- Admin creates a product and the saved customer used for udhaar
select set_config('request.jwt.claim.sub', :'admin', false);
set role authenticated;

select save_product(
  null,
  '{"name":"Udhaar test panel","track_mode":"quantity","sale_price":1000,"low_stock_threshold":2}'::jsonb,
  600, 10
) as p \gset

select admin_create_customer(
  jsonb_build_object('name', 'Rashid', 'phone', '03001112222')
) as cust \gset

-- ============================================================================
-- Employee: RLS hides the ledger, credit sale validation
-- ============================================================================
reset role;
select set_config('request.jwt.claim.sub', :'emp', false);
set role authenticated;

select tests.assert((select count(*) from payment_methods where is_credit and not is_installment) = 1, 'employee can see udhaar method at checkout');
select tests.assert((select count(*) from customers) = 0, 'employee cannot read customers');
select tests.assert((select count(*) from customer_payments) = 0, 'employee cannot read customer payments');
select tests.assert((select count(*) from customer_balances) = 0, 'employee cannot read customer balances');
select tests.assert((select count(*) from customer_picker() where id = :'cust') = 1, 'employee can see limited customer picker');

select tests.expect_error(
  $$insert into customers (name, phone) values ('Hack', '000')$$, 'permission denied');
select tests.expect_error(
  $$update customers set name = 'Hacked'$$, 'permission denied');
select tests.expect_error(
  $$delete from customers$$, 'permission denied');
select tests.expect_error(
  $$insert into customer_payments (client_ref, customer_id, amount, payment_method_id, received_by)
    values (gen_random_uuid(), gen_random_uuid(), 10, gen_random_uuid(), gen_random_uuid())$$,
  'permission denied');
select tests.expect_error(
  $$select record_customer_payment(gen_random_uuid(), gen_random_uuid(), 100, gen_random_uuid(), null)$$,
  'not allowed');

-- V2: udhaar needs a saved customer selected from the admin's list
select tests.expect_error(
  format($$select record_sale(%L, 'Rashid', '03001112222', %L, null, %L::jsonb)$$,
    gen_random_uuid(), :'credit_id',
    format('[{"product_id":"%s","qty":1,"unit_price":1000}]', :'p')),
  'Please choose a saved customer for udhaar');
select tests.expect_error(
  format($$select record_sale(%L, null, null, %L, null, %L::jsonb)$$,
    gen_random_uuid(), :'credit_id',
    format('[{"product_id":"%s","qty":1,"unit_price":1000}]', :'p')),
  'Please choose a saved customer for udhaar');
select tests.assert((select count(*) from sales where on_credit) = 0, 'rejected udhaar sale creates no sale');
select tests.assert((select qty from products where id = :'p') = 10, 'rejected udhaar sale leaves stock');

-- First udhaar sale with saved customer
select record_sale(
  'c1c1c1c1-c1c1-c1c1-c1c1-c1c1c1c1c1c1',
  null, null, :'credit_id', 'Lucky number',
  format('[{"product_id":"%s","qty":1,"unit_price":1000}]', :'p')::jsonb,
  :'cust'
) as sale_c1 \gset

select tests.assert((select on_credit from sales where id = :'sale_c1'), 'credit sale flagged on_credit');
select tests.assert((select customer_id = :'cust' from sales where id = :'sale_c1'), 'credit sale linked to customer');
select tests.assert((select customer_name = 'Rashid' from sales where id = :'sale_c1'), 'credit sale snapshots customer name');
select tests.assert((select total from sales where id = :'sale_c1') = 1000, 'credit sale total');
select tests.assert((select qty from products where id = :'p') = 9, 'credit sale decrements stock');

-- Retry with same client_ref: same sale, no double stock
select record_sale(
  'c1c1c1c1-c1c1-c1c1-c1c1-c1c1c1c1c1c1',
  null, null, :'credit_id', 'Lucky number',
  format('[{"product_id":"%s","qty":1,"unit_price":1000}]', :'p')::jsonb,
  :'cust'
) as sale_c1_again \gset
select tests.assert(:'sale_c1_again' = :'sale_c1', 'udhaar retry returns same sale');
select tests.assert((select qty from products where id = :'p') = 9, 'udhaar retry does not decrement stock twice');

-- Second udhaar sale for the same saved customer
select record_sale(
  'c2c2c2c2-c2c2-c2c2-c2c2-c2c2c2c2c2c2',
  null, null, :'credit_id', null,
  format('[{"product_id":"%s","qty":2,"unit_price":900}]', :'p')::jsonb,
  :'cust'
) as sale_c2 \gset
select tests.assert((select total from sales where id = :'sale_c2') = 1800, 'second udhaar sale total');
select tests.assert((select qty from products where id = :'p') = 7, 'second udhaar sale decrements stock');

-- Normal sale with a free-text name + phone does not create or link a customer
select record_sale(
  'c3c3c3c3-c3c3-c3c3-c3c3-c3c3c3c3c3c3',
  'Walk-in', '03009998888', :'cash_id', null,
  format('[{"product_id":"%s","qty":1,"unit_price":1000}]', :'p')::jsonb
) as sale_cash \gset
select tests.assert((select on_credit from sales where id = :'sale_cash') = false, 'cash sale is not on credit');
select tests.assert((select customer_id is null from sales where id = :'sale_cash'), 'cash sale has no customer link');
select tests.assert((select customer_name = 'Walk-in' from sales where id = :'sale_cash'), 'cash sale keeps free-text name');

-- Cash sale with unknown customer
select record_sale(
  'c4c4c4c4-c4c4-c4c4-c4c4-c4c4c4c4c4c4',
  null, null, :'cash_id', null,
  format('[{"product_id":"%s","qty":1,"unit_price":1000}]', :'p')::jsonb
) as sale_unknown \gset
select tests.assert((select customer_id is null and customer_name is null from sales where id = :'sale_unknown'), 'unknown customer sale leaves both empty');

-- Employee still sees none of the ledger
select tests.assert((select count(*) from customers) = 0, 'employee still cannot read customers');
select tests.assert((select count(*) from customer_balances) = 0, 'employee still cannot read balances');

-- ============================================================================
-- Admin: balances, payments, cancel
-- ============================================================================
reset role;
select set_config('request.jwt.claim.sub', :'admin', false);
set role authenticated;

select tests.assert(
  (select count(*) from customers where phone = '03001112222') = 1,
  'two udhaar sales for one saved customer keep one customer');
select tests.assert(
  (select name from customers where id = :'cust') = 'Rashid',
  'saved customer name is not changed by sales');
select tests.assert(
  (select count(*) from customers where phone = '03009998888') = 0,
  'free-text cash sale does not create a customer');
select tests.assert(
  (select balance from customer_balances where customer_id = :'cust') = 2800,
  'balance = both credit sales');
select tests.assert(
  ((dashboard_summary(now() - interval '1 day', now() + interval '1 day')->>'udhaar_owed')::numeric) = 2800,
  'dashboard shows udhaar owed');

-- Payment validation
select tests.expect_error(
  format($$select record_customer_payment(%L, %L, 0, %L, null)$$, gen_random_uuid(), :'cust', :'cash_id'),
  'how much the customer paid');
select tests.expect_error(
  format($$select record_customer_payment(%L, %L, 100, %L, null)$$, gen_random_uuid(), :'cust', :'credit_id'),
  'choose how the customer paid');
select tests.expect_error(
  format($$select record_customer_payment(%L, %L, 2800.01, %L, null)$$, gen_random_uuid(), :'cust', :'cash_id'),
  'cannot be more than what the customer owes');
select tests.expect_error(
  format($$select record_customer_payment(%L, %L, -5, %L, null)$$, gen_random_uuid(), :'cust', :'cash_id'),
  'how much the customer paid');
select tests.expect_error(
  format($$select record_customer_payment(%L, %L, 100, %L, null)$$, gen_random_uuid(), gen_random_uuid(), :'cash_id'),
  'Customer not found');

-- Payment lowers the balance
select record_customer_payment(
  'd1d1d1d1-d1d1-d1d1-d1d1-d1d1d1d1d1d1', :'cust', 800, :'cash_id', 'First payment'
) as pay1 \gset
select tests.assert(
  (select balance from customer_balances where customer_id = :'cust') = 2000,
  'payment lowers balance');
select tests.assert(
  (select amount from customer_payments where id = :'pay1') = 800,
  'payment row stored');
select tests.assert(
  (select received_by from customer_payments where id = :'pay1') = :'admin',
  'payment records who received it');

-- Same payment client_ref twice -> one payment
select record_customer_payment(
  'd1d1d1d1-d1d1-d1d1-d1d1-d1d1d1d1d1d1', :'cust', 800, :'cash_id', 'First payment'
) as pay1_again \gset
select tests.assert(:'pay1_again' = :'pay1', 'payment retry returns same payment');
select tests.assert(
  (select count(*) from customer_payments where customer_id = :'cust') = 1,
  'payment retry creates no second payment');
select tests.assert(
  (select balance from customer_balances where customer_id = :'cust') = 2000,
  'payment retry does not lower balance twice');

-- Cancelling a credit sale lowers the balance exactly once
select void_sale(:'sale_c2', 'Customer returned the part');
select tests.assert(
  (select balance from customer_balances where customer_id = :'cust') = 200,
  'cancelling a credit sale lowers balance');
select tests.assert(
  ((dashboard_summary(now() - interval '1 day', now() + interval '1 day')->>'udhaar_owed')::numeric) = 200,
  'dashboard udhaar owed follows the balance');

select tests.expect_error(
  format($$select void_sale(%L, 'again')$$, :'sale_c2'),
  'already cancelled');
select tests.assert(
  (select balance from customer_balances where customer_id = :'cust') = 200,
  'second cancel does not lower balance again');

-- Payment cannot exceed what is still owed
select tests.expect_error(
  format($$select record_customer_payment(%L, %L, 201, %L, null)$$, gen_random_uuid(), :'cust', :'cash_id'),
  'cannot be more than what the customer owes');

select record_customer_payment(
  'd2d2d2d2-d2d2-d2d2-d2d2-d2d2d2d2d2d2', :'cust', 200, :'cash_id', null
) as pay2 \gset
select tests.assert(
  (select balance from customer_balances where customer_id = :'cust') = 0,
  'paying the rest clears the balance');
select tests.assert(
  ((dashboard_summary(now() - interval '1 day', now() + interval '1 day')->>'udhaar_owed')::numeric) = 0,
  'dashboard udhaar owed is zero when cleared');
select tests.expect_error(
  format($$select record_customer_payment(%L, %L, 1, %L, null)$$, gen_random_uuid(), :'cust', :'cash_id'),
  'cannot be more than what the customer owes');

-- Credit sale profit still counts on the day of the sale (voided one excluded).
-- 8,500 comes from the Phase 1 fixture sales still in today's range; this
-- test adds 400 (credit sale) + 400 (cash sale) + 400 (unknown cash sale) and
-- excludes the cancelled sale.
select tests.assert(
  (select (dashboard_summary(now() - interval '1 day', now() + interval '1 day')->>'profit')::numeric) = 9700,
  'profit counts credit sales, excludes cancelled sale');

-- Employee still cannot read the ledger after activity
reset role;
select set_config('request.jwt.claim.sub', :'emp', false);
set role authenticated;
select tests.assert((select count(*) from customers) = 0, 'employee cannot read customers after activity');
select tests.assert((select count(*) from customer_payments) = 0, 'employee cannot read payments after activity');
select tests.assert((select count(*) from customer_balances) = 0, 'employee cannot read balances after activity');

-- Anon key: nothing
reset role;
set role anon;
select tests.expect_error('select count(*) from customers', 'permission denied');
select tests.expect_error('select count(*) from customer_balances', 'permission denied');
select tests.expect_error(
  $$select record_customer_payment(gen_random_uuid(), gen_random_uuid(), 1, gen_random_uuid(), null)$$,
  'permission denied');

\o
select 'ALL PHASE 6 TESTS PASSED' as result;
