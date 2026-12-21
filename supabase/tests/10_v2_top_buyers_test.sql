-- V2 top-buyers test: ranking used by the New Sale customer picker.
-- Admins see the full ranking; employees only their own sales' counts;
-- turned-off accounts and non-staff are refused.

\set ON_ERROR_STOP on
\o /dev/null

\set admin 'b1111111-1111-1111-1111-111111111111'
\set emp   'b2222222-2222-2222-2222-222222222222'
\set emp2  'b3333333-3333-3333-3333-333333333333'

reset role;
select set_config('request.jwt.claim.sub', '', false);

insert into auth.users (id, email) values
  (:'admin', 'owner-top@shop.local'),
  (:'emp',   'ali-top@shop.local'),
  (:'emp2',  'sara-top@shop.local');

insert into profiles (id, full_name, role, active) values
  (:'admin', 'Owner Top', 'admin',    true),
  (:'emp',   'Ali Top',   'employee', true),
  (:'emp2',  'Sara Top',  'employee', false); -- turned off

select id as credit_id from payment_methods where is_credit and not is_installment \gset
select id as cash_id from payment_methods where name = 'Cash' \gset

-- ============================================================================
-- Setup: two customers + a product, sales by admin and by emp
-- ============================================================================
select set_config('request.jwt.claim.sub', :'admin', false);
set role authenticated;

select admin_create_customer('{"name":"Frequent Buyer","phone":"03001111111"}'::jsonb) as fc \gset
select admin_create_customer('{"name":"Rare Buyer","phone":"03002222222"}'::jsonb) as rc \gset
select admin_create_customer('{"name":"New Buyer","phone":"03003333333"}'::jsonb) as nc \gset

select save_product(
  null,
  '{"name":"Top test part","track_mode":"quantity","sale_price":500,"low_stock_threshold":2}'::jsonb,
  300, 50
) as tp \gset

-- Admin sells to Frequent Buyer 3 times, Rare Buyer once.
select record_sale(
  'c1111111-1111-1111-1111-111111111111', null, null, :'cash_id', null,
  format('[{"product_id":"%s","qty":1,"unit_price":500}]', :'tp')::jsonb,
  :'fc'
) \gset
select record_sale(
  'c1111111-1111-1111-1111-111111111112', null, null, :'cash_id', null,
  format('[{"product_id":"%s","qty":1,"unit_price":500}]', :'tp')::jsonb,
  :'fc'
) \gset
select record_sale(
  'c1111111-1111-1111-1111-111111111113', null, null, :'cash_id', null,
  format('[{"product_id":"%s","qty":1,"unit_price":500}]', :'tp')::jsonb,
  :'fc'
) \gset
select record_sale(
  'c1111111-1111-1111-1111-111111111114', null, null, :'cash_id', null,
  format('[{"product_id":"%s","qty":1,"unit_price":500}]', :'tp')::jsonb,
  :'rc'
) \gset
select record_sale(
  'c1111111-1111-1111-1111-111111111115', null, null, :'cash_id', null,
  format('[{"product_id":"%s","qty":1,"unit_price":500}]', :'tp')::jsonb,
  :'nc'
) \gset

-- An employee sells to Frequent Buyer once (own sale).
select set_config('request.jwt.claim.sub', :'emp', false);
select record_sale(
  'c2222222-2222-2222-2222-222222222221', null, null, :'cash_id', null,
  format('[{"product_id":"%s","qty":1,"unit_price":500}]', :'tp')::jsonb,
  :'fc'
) \gset

-- ============================================================================
-- Admin sees the full ranking: Frequent Buyer (4) then Rare (1) then New (1)
-- ============================================================================
select set_config('request.jwt.claim.sub', :'admin', false);
-- The three test customers are ranked by their own sale counts regardless of
-- how many other customers exist from earlier test files. Count checks use a
-- large limit so the rows are present; the ordering check uses the top-5 list.
select tests.assert(
  (select sale_count = 4 and name = 'Frequent Buyer'
     from top_buyers(90, 100)
    where customer_id = :'fc'),
  'admin ranks frequent buyer first with 4 sales');
select tests.assert(
  (select sale_count = 1
     from top_buyers(90, 100)
    where customer_id = :'rc'),
  'rare buyer has one sale');
select tests.assert(
  (select sale_count = 1
     from top_buyers(90, 100)
    where customer_id = :'nc'),
  'new buyer has one sale from the admin perspective');

-- Ordering: most sales first — Frequent Buyer appears before Rare Buyer.
select tests.assert(
  (select array_position(array(select customer_id from top_buyers(90, 100)),
                          :'fc') <
   array_position(array(select customer_id from top_buyers(90, 100)),
                  :'rc')),
  'most frequent buyer is ordered before rare buyer');

-- The default top-5 list is capped at five rows and still leads with the
-- most frequent buyer.
select tests.assert(
  (select count(*) <= 5 from top_buyers(90, 5)),
  'top buyers list is capped at five');
select tests.assert(
  (select customer_id = :'fc' from top_buyers(90, 5) limit 1),
  'most frequent buyer is the first row of the top five');

-- All-time fallback (p_days = 0) still works and ranks the same.
select tests.assert(
  (select sale_count = 4 from top_buyers(0, 100) where customer_id = :'fc'),
  'all-time fallback counts every sale');

-- ============================================================================
-- Employee sees only their own sales: only Frequent Buyer (their 1 sale)
-- ============================================================================
select set_config('request.jwt.claim.sub', :'emp', false);
select tests.assert(
  (select count(*) = 1 from top_buyers(90, 5)),
  'employee sees only their own buyers');
select tests.assert(
  (select sale_count = 1 and customer_id = :'fc' from top_buyers(90, 5)),
  'employee counts only their own sale for frequent buyer');

-- Turned-off employee: is_staff() is false → refused.
select set_config('request.jwt.claim.sub', :'emp2', false);
select tests.expect_error($$select * from top_buyers(90, 5)$$, 'not allowed');

-- Non-staff / anonymous: refused.
select set_config('request.jwt.claim.sub', '', false);
reset role;
select tests.expect_error($$select * from top_buyers(90, 5)$$, 'not allowed');
