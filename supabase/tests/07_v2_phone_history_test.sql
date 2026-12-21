-- V2-2 backend tests: unique IMEI used phones, buy-back and phone history

\set ON_ERROR_STOP on
\o /dev/null

\set admin 'd1111111-1111-1111-1111-111111111111'
\set emp   'd2222222-2222-2222-2222-222222222222'

reset role;
select set_config('request.jwt.claim.sub', '', false);

insert into auth.users (id, email) values
  (:'admin', 'owner-phone@shop.local'),
  (:'emp',   'ali-phone@shop.local');

insert into profiles (id, full_name, role, active) values
  (:'admin', 'Owner Phone', 'admin',    true),
  (:'emp',   'Ali Phone',   'employee', true);

select id as cash_id from payment_methods where name = 'Cash' \gset
select id as credit_id from payment_methods where is_credit and not is_installment \gset

-- ============================================================================
-- Admin creates seller customers and a used phone
-- ============================================================================
select set_config('request.jwt.claim.sub', :'admin', false);
set role authenticated;

select admin_create_customer('{"name":"Seller One","phone":"03110000001"}'::jsonb) as seller1 \gset
select admin_create_customer('{"name":"Seller Two","phone":"03110000002"}'::jsonb) as seller2 \gset

-- Used phone requires an IMEI / phone ID
select tests.expect_error(
  format($$select save_product(null, %L::jsonb, 4000, null)$$,
    '{"name":"No IMEI Phone","track_mode":"unit","sale_price":6000}'),
  'IMEI / phone ID is required');

-- Create normalizes spaces/dashes
select save_product(
  null,
  '{"name":"Samsung A52 used","track_mode":"unit","brand":"Samsung","condition":"used","imei":" 356-789-001 ","sale_price":6000,"low_stock_threshold":1}'::jsonb,
  4000,
  null,
  :'seller1'
) as phone \gset

select tests.assert(
  (select imei = '356789001' and qty = 1 and track_mode = 'unit'
   from products where id = :'phone'),
  'unit phone stores normalized IMEI and qty 1');
select tests.assert(
  (select cost_price from product_costs where product_id = :'phone') = 4000,
  'phone initial cost stored');
select tests.assert(
  (select count(*) from phone_purchases where product_id = :'phone'
      and purchase_kind = 'initial' and seller_customer_id = :'seller1'
      and purchase_price = 4000) = 1,
  'first purchase event records seller and price');
select tests.assert(
  (select count(*) from stock_movements where product_id = :'phone'
      and reason = 'initial' and delta = 1) = 1,
  'initial stock movement recorded');

-- Duplicate normalized IMEI is rejected for a new record
select tests.expect_error(
  format($$select save_product(null, %L::jsonb, 1000, null)$$,
    '{"name":"Duplicate IMEI","track_mode":"unit","imei":"356789001","sale_price":2000}'),
  'IMEI number is already used');
select tests.expect_error(
  format($$select save_product(null, %L::jsonb, 1000, null)$$,
    '{"name":"Duplicate IMEI dashes","track_mode":"unit","imei":"356-789-001","sale_price":2000}'),
  'IMEI number is already used');

-- Phone without seller is recorded as old stock
select save_product(
  null,
  '{"name":"Old stock phone","track_mode":"unit","imei":"OLD-001","condition":"used","sale_price":3000}'::jsonb,
  2000,
  null
) as oldphone \gset
select tests.assert(
  (select purchase_kind = 'old_stock' and seller_customer_id is null
   from phone_purchases where product_id = :'oldphone'),
  'phone without seller is old stock');
select tests.assert(
  (select imei = 'OLD001' from products where id = :'oldphone'),
  'letters and numbers in phone ID are kept uppercase');

-- Lookup by IMEI (admin only)
select tests.assert(
  (lookup_phone_by_imei('356-789-001')->>'id')::uuid = :'phone',
  'lookup finds phone by normalized IMEI');
select tests.assert(
  (lookup_phone_by_imei('356789001')->>'cost_price')::numeric = 4000,
  'lookup returns admin cost');
select tests.assert(
  lookup_phone_by_imei('000000000') is null,
  'unknown IMEI lookup returns null');

-- Updating a unit phone cannot clear its IMEI
select tests.expect_error(
  format($$select save_product(%L, '{"imei":"  "}'::jsonb, null, null)$$, :'phone'),
  'IMEI / phone ID is required');
select tests.expect_error(
  format($$select save_product(%L, '{"imei":"OLD001"}'::jsonb, null, null)$$, :'phone'),
  'IMEI number is already used');

-- ============================================================================
-- Sell phone, buy it back, sell again
-- ============================================================================
select record_sale(
  'f1111111-1111-1111-1111-111111111111',
  null, null, :'cash_id', null,
  format('[{"product_id":"%s","qty":1,"unit_price":6000}]', :'phone')::jsonb,
  :'seller1'
) as sale1 \gset

select tests.assert(
  (select qty = 0 from products where id = :'phone'),
  'selling phone sets qty 0');
select tests.assert(
  (select unit_cost from sale_item_costs sic
     join sale_items si on si.id = sic.sale_item_id
    where si.sale_id = :'sale1') = 4000,
  'first sale cost snapshot is initial cost');
select tests.assert(
  (lookup_phone_by_imei('356789001')->>'qty')::int = 0,
  'lookup shows sold phone as qty 0');

-- Re-adding same IMEI through save_product is blocked; buy-back RPC is used
select tests.expect_error(
  format($$select save_product(null, %L::jsonb, 4500, null)$$,
    '{"name":"Samsung A52 used","track_mode":"unit","imei":"356789001","sale_price":6500}'),
  'IMEI number is already used');

select tests.expect_error(
  format($$select buyback_phone(%L, %L, -1, '{}'::jsonb)$$, :'phone', :'seller2'),
  'Please enter the buying price');

select buyback_phone(
  :'phone',
  :'seller2',
  4500,
  '{"condition":"refurbished","sale_price":6500,"notes":"Bought back from customer","brand":"Samsung"}'::jsonb
) as bought_back \gset
select tests.assert(:'bought_back' = :'phone', 'buy-back reuses same phone record');
select tests.assert(
  (select qty = 1 and condition = 'refurbished' and sale_price = 6500
      and notes = 'Bought back from customer' and active
   from products where id = :'phone'),
  'buy-back reactivates phone and updates details');
select tests.assert(
  (select cost_price from product_costs where product_id = :'phone') = 4500,
  'buy-back updates current cost');
select tests.assert(
  (select count(*) from phone_purchases where product_id = :'phone'
      and purchase_kind = 'buyback' and seller_customer_id = :'seller2'
      and purchase_price = 4500) = 1,
  'buy-back event records new seller and price');
select tests.assert(
  (select count(*) from sale_item_costs sic
     join sale_items si on si.id = sic.sale_item_id
    where si.sale_id = :'sale1') = 1
  and (select unit_cost from sale_item_costs sic
     join sale_items si on si.id = sic.sale_item_id
    where si.sale_id = :'sale1') = 4000,
  'old sale cost snapshot stays untouched');

-- Cannot buy back while already in stock
select tests.expect_error(
  format($$select buyback_phone(%L, null, 1000, '{}'::jsonb)$$, :'phone'),
  'This IMEI is already in stock');

-- Second sale on credit to seller2, then void it
select record_sale(
  'f2222222-2222-2222-2222-222222222222',
  null, null, :'credit_id', null,
  format('[{"product_id":"%s","qty":1,"unit_price":6500}]', :'phone')::jsonb,
  :'seller2'
) as sale2 \gset
select tests.assert(
  (select unit_cost from sale_item_costs sic
     join sale_items si on si.id = sic.sale_item_id
    where si.sale_id = :'sale2') = 4500,
  'second sale uses buy-back cost snapshot');
select tests.assert(
  (select balance from customer_balances where customer_id = :'seller2') = 6500,
  'credit phone sale adds customer balance');

select void_sale(:'sale2', 'Customer returned phone');
select tests.assert(
  (select qty = 1 from products where id = :'phone'),
  'voiding phone sale restores qty 1');
select tests.assert(
  (select voided from sales where id = :'sale2'),
  'voided phone sale flagged cancelled');
select tests.assert(
  (select balance from customer_balances where customer_id = :'seller2') = 0,
  'voided phone sale removes balance');

-- Chain continues: sell phone again as Unknown customer
select record_sale(
  'f3333333-3333-3333-3333-333333333333',
  null, null, :'cash_id', null,
  format('[{"product_id":"%s","qty":1,"unit_price":6400}]', :'phone')::jsonb
) as sale3 \gset
select tests.assert(
  (select qty = 0 from products where id = :'phone'),
  'phone can be sold again after void');
select tests.assert(
  (select count(*) from sale_items where product_id = :'phone') = 3,
  'all sale history rows kept for phone');
select tests.assert(
  (select count(*) from phone_purchases where product_id = :'phone') = 2,
  'initial + buy-back purchase events kept');
select tests.assert(
  (select count(*) from sales s
     join sale_items si on si.sale_id = s.id
    where si.product_id = :'phone' and s.customer_id = :'seller1') = 1
  and (select count(*) from sales s
     join sale_items si on si.sale_id = s.id
    where si.product_id = :'phone' and s.customer_id = :'seller2') = 1
  and (select count(*) from sales s
     join sale_items si on si.sale_id = s.id
    where si.product_id = :'phone' and s.customer_id is null
      and s.customer_name is null) = 1,
  'customer phone history links sales to buyer or Unknown');

-- Customers with purchase/sale history cannot be deleted
select tests.expect_error(
  format($$select admin_delete_customer(%L)$$, :'seller1'),
  'has history and cannot be deleted');
select tests.expect_error(
  format($$select admin_delete_customer(%L)$$, :'seller2'),
  'has history and cannot be deleted');

-- ============================================================================
-- Employee permissions
-- ============================================================================
reset role;
select set_config('request.jwt.claim.sub', :'emp', false);
set role authenticated;

select tests.expect_error(
  $$select save_product(null, '{"name":"Hack phone","track_mode":"unit","imei":"HACK1","sale_price":1}'::jsonb, 1, null)$$,
  'not allowed');
select tests.expect_error(
  format($$select buyback_phone(%L, null, 100, '{}'::jsonb)$$, :'phone'),
  'not allowed');
select tests.expect_error(
  $$select lookup_phone_by_imei('356789001')$$,
  'not allowed');
select tests.assert(
  (select count(*) from phone_purchases) = 0,
  'employee cannot read purchase history');
select tests.expect_error(
  $$insert into phone_purchases (product_id, purchase_price) values (gen_random_uuid(), 1)$$,
  'permission denied');

-- Employees can still read products (model + IMEI for selling) but not costs
select tests.assert(
  (select count(*) from products where id = :'phone') = 1,
  'employee can see phone product for selling');
select tests.assert(
  (select count(*) from product_costs where product_id = :'phone') = 0,
  'employee cannot read phone costs');

-- ============================================================================
-- Anon
-- ============================================================================
reset role;
set role anon;
select tests.expect_error(
  $$select lookup_phone_by_imei('356789001')$$,
  'permission denied');
select tests.expect_error('select count(*) from phone_purchases', 'permission denied');

reset role;
select set_config('request.jwt.claim.sub', '', false);

\o
select 'ALL V2 PHONE TESTS PASSED' as result;
