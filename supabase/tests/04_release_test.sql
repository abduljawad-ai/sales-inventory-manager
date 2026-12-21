-- Release backend tests: opening udhaar balances (migration 0006; plan phase 9)

\set ON_ERROR_STOP on
\o /dev/null

\set admin '88888888-8888-8888-8888-888888888888'
\set emp   '99999999-9999-9999-9999-999999999999'

reset role;
select set_config('request.jwt.claim.sub', '', false);

insert into auth.users (id, email) values
  (:'admin', 'owner6@shop.local'),
  (:'emp',   'ali6@shop.local');

insert into profiles (id, full_name, role, active) values
  (:'admin', 'Owner Six', 'admin',    true),
  (:'emp',   'Ali Six',   'employee', true);

select id as credit_id from payment_methods where is_credit and not is_installment \gset
select id as cash_id   from payment_methods where name = 'Cash' \gset

-- ============================================================================
-- Only an admin can import opening balances; employees cannot read them
-- ============================================================================
reset role;
select set_config('request.jwt.claim.sub', :'emp', false);
set role authenticated;

select tests.expect_error(
  $$select save_customer_opening_balance('Bad Customer', '03009990000', 500)$$,
  'not allowed');
select tests.assert((select count(*) from customers) = 0, 'employee sees no customers');
select tests.assert((select count(*) from customer_balances) = 0, 'employee sees no balances');

reset role;
set role anon;
select tests.expect_error(
  $$select save_customer_opening_balance('Anon Customer', '03009990000', 500)$$,
  'permission denied');
select tests.expect_error('select count(*) from customer_balances', 'permission denied');

-- ============================================================================
-- Admin imports opening balances; V2 has no auto-merge by phone
-- ============================================================================
reset role;
select set_config('request.jwt.claim.sub', :'admin', false);
set role authenticated;

select save_customer_opening_balance('Old Customer', '03007770000', 500) as c1 \gset
select tests.assert(
  (select balance from customer_balances where customer_id = :'c1') = 500,
  'opening balance shows in customer balances');

select save_customer_opening_balance('Second Customer', '03007770000', 700) as c2 \gset
select tests.assert(:'c1' <> :'c2', 'same phone creates a separate customer (no auto-merge)');
select tests.assert(
  (select count(*) from customers where phone = '03007770000') = 2,
  'two customers can share a phone number');
select tests.assert(
  (select name from customers where id = :'c1') = 'Old Customer'
  and (select opening_balance from customers where id = :'c1') = 500,
  'first customer kept intact');
select tests.assert(
  (select name from customers where id = :'c2') = 'Second Customer'
  and (select opening_balance from customers where id = :'c2') = 700,
  'second import adds a separate customer');

select tests.expect_error(
  $$select save_customer_opening_balance('Old Customer', '03007770000', -1)$$,
  'valid amount');
select tests.expect_error(
  $$select save_customer_opening_balance('', '03007770000', 100)$$,
  'customer''s name');
select tests.expect_error(
  $$select save_customer_opening_balance('Old Customer', '  ', 100)$$,
  'phone number');
reset role;
select tests.expect_error(
  format($$update customers set opening_balance = -5 where id = %L$$, :'c1'),
  'check constraint');
select set_config('request.jwt.claim.sub', :'admin', false);
set role authenticated;

-- ============================================================================
-- Opening balance combines with udhaar sales and payments (saved customer)
-- ============================================================================
select save_product(
  null,
  '{"name":"Opening balance test item","track_mode":"quantity","sale_price":1000,"low_stock_threshold":1}'::jsonb,
  600, 5
) as p \gset

select record_sale(
  gen_random_uuid(),
  null, null,
  :'credit_id',
  null,
  jsonb_build_array(jsonb_build_object('product_id', :'p', 'qty', 1, 'unit_price', 1000)),
  :'c1'
);
select tests.assert(
  (select balance from customer_balances where customer_id = :'c1') = 1500,
  'credit sale adds to the opening balance');

select record_customer_payment(
  gen_random_uuid(), :'c1', 200, :'cash_id', 'First payment'
);
select tests.assert(
  (select balance from customer_balances where customer_id = :'c1') = 1300,
  'payment reduces opening balance + credit sales');

-- ============================================================================
-- Employee still cannot record a payment or read balances
-- ============================================================================
reset role;
select set_config('request.jwt.claim.sub', :'emp', false);
set role authenticated;

select tests.expect_error(
  format($$select record_customer_payment(gen_random_uuid(), %L, 10, %L, null)$$, :'c1', :'cash_id'),
  'not allowed');
select tests.assert((select count(*) from customer_balances) = 0, 'employee cannot see balances after import');
select tests.assert((select count(*) from customers) = 0, 'employee cannot see customers after import');

reset role;
select set_config('request.jwt.claim.sub', '', false);

\o
select 'ALL RELEASE TESTS PASSED' as result;
