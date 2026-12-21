-- V2 Phase 1 backend tests: IMEI 2, Buy phone, CNIC identity and history rules

\set ON_ERROR_STOP on
\o /dev/null

\set admin 'a1b2c3d4-1111-1111-1111-111111111111'
\set emp   'a1b2c3d4-2222-2222-2222-222222222222'

reset role;
select set_config('request.jwt.claim.sub', '', false);

insert into auth.users (id, email) values
  (:'admin', 'owner-phones-cnic@shop.local'),
  (:'emp',   'ali-phones-cnic@shop.local');

insert into profiles (id, full_name, role, active) values
  (:'admin', 'Owner Phones CNIC', 'admin',    true),
  (:'emp',   'Ali Phones CNIC',   'employee', true);

select id as cash_id from payment_methods where name = 'Cash' \gset

select set_config('request.jwt.claim.sub', :'admin', false);
set role authenticated;

-- ============================================================================
-- Customer CNIC normalization and uniqueness
-- ============================================================================
select admin_create_customer(
  '{"name":"CNIC Seller","phone":"03210000111","cnic":"35202-1234567-1"}'::jsonb
) as seller1 \gset
select admin_create_customer(
  '{"name":"Other Seller","phone":"03210000222"}'::jsonb
) as seller2 \gset

select tests.assert(
  (select cnic = '3520212345671' from customers where id = :'seller1'),
  'CNIC is normalized on create');
select tests.expect_error(
  $$select admin_create_customer('{"name":"Dup CNIC","cnic":"35202 1234567 1"}'::jsonb)$$,
  'CNIC number is already used');
select tests.expect_error(
  format($$select admin_update_customer(%L, '{"cnic":"3520212345671"}'::jsonb)$$, :'seller2'),
  'CNIC number is already used');
select admin_update_customer(
  :'seller2', '{"cnic":" 42101-9988776-5 "}'::jsonb
);
select tests.assert(
  (select cnic = '4210199887765' from customers where id = :'seller2'),
  'CNIC is normalized on update');
select admin_update_customer(
  :'seller1', '{"cnic":"35202 1234567 1"}'::jsonb
);
select tests.assert(
  (select cnic = '3520212345671' from customers where id = :'seller1'),
  'customer can keep its own CNIC on update');

-- ============================================================================
-- IMEI 1 + IMEI 2, at least one required, cross-column uniqueness
-- ============================================================================
select tests.expect_error(
  $$select save_product(null,
      '{"name":"No IMEI anywhere","track_mode":"unit","condition":"used","sale_price":5000}'::jsonb,
      3000, null)$$,
  'IMEI 1 or IMEI 2');

select save_product(
  null,
  '{"name":"Both IMEI Phone","track_mode":"unit","condition":"used","imei":"E11-0001","imei2":"E11-0002","sale_price":9000}'::jsonb,
  5000, null, :'seller1'
) as phone_both \gset
select tests.assert(
  (select imei = 'E110001' and imei2 = 'E110002' and qty = 1
   from products where id = :'phone_both'),
  'phone stores normalized IMEI 1 and IMEI 2');
select tests.assert(
  (lookup_phone_by_imei('E11-0002')->>'id')::uuid = :'phone_both'
  and (lookup_phone_by_imei('E110002')->>'imei2') = 'E110002',
  'lookup matches IMEI 2 and returns imei2');

select save_product(
  null,
  '{"name":"Only IMEI 2 Phone","track_mode":"unit","condition":"refurbished","imei2":"E11-0003","sale_price":7000}'::jsonb,
  4000, null
) as phone_imei2 \gset
select tests.assert(
  (select imei is null and imei2 = 'E110003' from products where id = :'phone_imei2'),
  'phone can be saved with only IMEI 2');
select tests.assert(
  (lookup_phone_by_imei('E110003')->>'id')::uuid = :'phone_imei2',
  'lookup finds phone with only IMEI 2');

select tests.expect_error(
  $$select save_product(null,
      '{"name":"Dup cross 1","track_mode":"unit","imei":"E110001","sale_price":1000}'::jsonb,
      1000, null)$$,
  'IMEI number is already used');
select tests.expect_error(
  $$select save_product(null,
      '{"name":"Dup cross 2","track_mode":"unit","imei":"NEW-0001","imei2":"E110001","sale_price":1000}'::jsonb,
      1000, null)$$,
  'IMEI number is already used');
select tests.expect_error(
  $$select save_product(null,
      '{"name":"Same twice","track_mode":"unit","imei":"SAME-0001","imei2":"SAME 0001","sale_price":1000}'::jsonb,
      1000, null)$$,
  'IMEI 1 and IMEI 2 must be different');

select tests.expect_error(
  format($$select save_product(%L, '{"imei2":"E110003"}'::jsonb, null, null)$$, :'phone_both'),
  'IMEI number is already used');
select tests.expect_error(
  format($$select save_product(%L, '{"imei":"","imei2":""}'::jsonb, null, null)$$, :'phone_both'),
  'IMEI 1 or IMEI 2');

select set_config('request.jwt.claim.sub', :'admin', false);
select record_sale(
  'a1b2c3d4-3000-0000-0000-000000000001',
  null, null, :'cash_id', null,
  format('[{"product_id":"%s","qty":1,"unit_price":9000}]', :'phone_both')::jsonb
) as sold_both \gset
select tests.assert(
  (select qty = 0 from products where id = :'phone_both'),
  'phone is sold out');

select tests.expect_error(
  format($$select buyback_phone(%L, %L, 5000, '{"imei2":"E11-9999"}'::jsonb)$$, :'phone_both', :'seller2'),
  'IMEI cannot be changed');
select buyback_phone(
  :'phone_both', :'seller2', 5500,
  '{"condition":"used","sale_price":9500}'::jsonb
);
select tests.assert(
  (select qty = 1 and imei2 = 'E110002' from products where id = :'phone_both'),
  'buyback keeps both IMEIs intact');
select record_sale(
  'a1b2c3d4-3000-0000-0000-000000000002',
  null, null, :'cash_id', null,
  format('[{"product_id":"%s","qty":1,"unit_price":9500}]', :'phone_both')::jsonb
) as sold_both2 \gset
-- Fill missing IMEI 2 on buyback for phone that previously only had IMEI 1
select save_product(
  null,
  '{"name":"One IMEI sold","track_mode":"unit","condition":"used","imei":"E11-0004","sale_price":5000}'::jsonb,
  3000, null
) as phone_one \gset
select record_sale(
  'a1b2c3d4-3000-0000-0000-000000000003',
  null, null, :'cash_id', null,
  format('[{"product_id":"%s","qty":1,"unit_price":5000}]', :'phone_one')::jsonb
) as sold_one \gset
select buyback_phone(
  :'phone_one', null, 3200, '{"imei2":"E11-0005","condition":"used"}'::jsonb
);
select tests.assert(
  (select qty = 1 and imei = 'E110004' and imei2 = 'E110005'
   from products where id = :'phone_one'),
  'buyback can fill a previously missing IMEI 2');

-- ============================================================================
-- buy_phone RPC — new phone + sold phone reuse + seller resolution
-- ============================================================================
select tests.expect_error(
  $$select buy_phone('{}'::jsonb, 'BP-0001', null, 1000, null,
      '{"name":"Seller","phone":"03219990001"}'::jsonb, null)$$,
  'Please enter a phone name');

select tests.expect_error(
  $$select buy_phone('{"name":"Buy Missing IMEI"}'::jsonb, null, null, 1000, null,
      '{"name":"Seller","phone":"03219990001"}'::jsonb, null)$$,
  'IMEI 1 or IMEI 2');

select tests.expect_error(
  $$select buy_phone('{"name":"Buy No Seller Info"}'::jsonb, 'BP-0002', null, 1000, null,
      '{"name":"Seller"}'::jsonb, null)$$,
  'mobile or CNIC');

select tests.expect_error(
  $$select buy_phone('{"name":"Buy Missing Seller Name"}'::jsonb, 'BP-0003', null, 1000, null,
      '{"phone":"03219990001"}'::jsonb, null)$$,
  'seller name');

-- New phone + new seller customer (resolved by CNIC)
select buy_phone(
  '{"name":"Bought Phone A","condition":"used","sale_price":12000,"brand":"Samsung"}'::jsonb,
  'BP-0101', 'BP-0102', 7000, null,
  '{"name":"Buy Seller A","phone":"03216660001","cnic":"61101-1111111-1"}'::jsonb,
  'Bought from walk-in'
) as bought_a \gset
select tests.assert(
  (:'bought_a'::jsonb->>'reused')::boolean is false,
  'new phone buy_phone reports not reused');
select tests.assert(
  (select p.track_mode = 'unit' and p.qty = 1 and p.imei = 'BP0101'
      and p.imei2 = 'BP0102' and p.condition = 'used' and p.sale_price = 12000
   from products p where p.id = (:'bought_a'::jsonb->>'product_id')::uuid),
  'buy_phone creates unit product with IMEI 1 + IMEI 2');
select tests.assert(
  (select cost_price = 7000 from product_costs
   where product_id = (:'bought_a'::jsonb->>'product_id')::uuid),
  'buy_phone records buying price as current cost');
select tests.assert(
  (select pp.purchase_kind = 'initial' and pp.purchase_price = 7000
      and pp.seller_customer_id = c.id and pp.seller_name = 'Buy Seller A'
      and c.cnic = '6110111111111' and c.phone = '03216660001'
   from phone_purchases pp join customers c on c.id = pp.seller_customer_id
   where pp.product_id = (:'bought_a'::jsonb->>'product_id')::uuid),
  'buy_phone records initial purchase with resolved seller');
select tests.assert(
  (select reason = 'initial' and delta = 1 from stock_movements
   where product_id = (:'bought_a'::jsonb->>'product_id')::uuid),
  'buy_phone records initial stock movement');

-- Buying while already in stock rejected
select tests.expect_error(
  format($$select buy_phone('{"name":"Again","condition":"used","sale_price":12000}'::jsonb,
      %L, %L, 6000, null, '{"name":"X","phone":"03216660002"}'::jsonb, null)$$,
    'BP-0101', 'BP-0102'),
  'already in stock');

-- Sell it, then buy the same IMEI back: same product row + appended history
select record_sale(
  'a1b2c3d4-4000-0000-0000-000000000001',
  null, null, :'cash_id', null,
  format('[{"product_id":"%s","qty":1,"unit_price":12000}]',
    (:'bought_a'::jsonb->>'product_id')::uuid)::jsonb
) as sold_a \gset
select buy_phone(
  '{"name":"Bought Phone A","condition":"refurbished","sale_price":12500}'::jsonb,
  'BP-0102', 'BP-0101', 8000, :'seller2', null, 'Second cycle'
) as bought_a2 \gset
select tests.assert(
  (:'bought_a2'::jsonb->>'reused')::boolean is true
  and (:'bought_a2'::jsonb->>'product_id')::uuid = (:'bought_a'::jsonb->>'product_id')::uuid,
  'buying a sold IMEI reuses the same phone record');
select tests.assert(
  (select qty = 1 and condition = 'refurbished' and sale_price = 12500
   from products where id = (:'bought_a'::jsonb->>'product_id')::uuid),
  'buy_phone reuse reactivates and updates the phone');
select tests.assert(
  (select count(*) = 2 from phone_purchases
   where product_id = (:'bought_a'::jsonb->>'product_id')::uuid),
  'buy_phone reuse appends purchase history');
select tests.assert(
  (select pp.purchase_kind = 'buyback' and pp.purchase_price = 8000
      and pp.seller_customer_id = :'seller2' and pp.note = 'Second cycle'
   from phone_purchases pp
   where pp.product_id = (:'bought_a'::jsonb->>'product_id')::uuid
     and pp.purchase_kind = 'buyback'),
  'buy_phone reuse records buyback event with seller and price');
select tests.assert(
  (select cost_price = 8000 from product_costs
   where product_id = (:'bought_a'::jsonb->>'product_id')::uuid),
  'buy_phone reuse updates current cost');
select tests.assert(
  (select count(*) = 1 from stock_movements
   where product_id = (:'bought_a'::jsonb->>'product_id')::uuid
     and reason = 'restock' and delta = 1),
  'buy_phone reuse records restock movement');

-- Seller resolution: CNIC match reuses customer
select buy_phone(
  '{"name":"Bought Phone B","condition":"used","sale_price":9000}'::jsonb,
  'BP-0201', null, 5000, null,
  '{"name":"Different Name","phone":"03216669999","cnic":"61101 1111111 1"}'::jsonb,
  null
) as bought_b \gset
select tests.assert(
  (:'bought_b'::jsonb->>'customer_id')::uuid
    = (:'bought_a'::jsonb->>'customer_id')::uuid,
  'new seller CNIC match reuses existing customer');

-- Seller resolution: mobile match exactly one customer reuses them
select buy_phone(
  '{"name":"Bought Phone C","condition":"used","sale_price":9000}'::jsonb,
  'BP-0301', null, 5000, null,
  '{"name":"New Label","phone":"0321-6660001"}'::jsonb,
  null
) as bought_c \gset
select tests.assert(
  (:'bought_c'::jsonb->>'customer_id')::uuid
    = (:'bought_a'::jsonb->>'customer_id')::uuid,
  'new seller mobile matching one customer reuses that customer');

-- Seller resolution: mobile matching several customers rejects with guidance
select admin_create_customer(
  '{"name":"Shared Mobile 1","phone":"03217770000"}'::jsonb
) as shared1 \gset
select admin_create_customer(
  '{"name":"Shared Mobile 2","phone":"03217770000"}'::jsonb
) as shared2 \gset
select tests.expect_error(
  $$select buy_phone('{"name":"Bought Phone D","condition":"used","sale_price":5000}'::jsonb,
      'BP-0401', null, 3000, null,
      '{"name":"Ambiguous","phone":"03217770000"}'::jsonb, null)$$,
  'choose the existing customer');

-- Seller resolution: CNIC and mobile point at different customers rejects
select tests.expect_error(
  format($$select buy_phone('{"name":"Bought Phone E","condition":"used","sale_price":5000}'::jsonb,
      'BP-0501', null, 3000, null,
      '{"name":"Mismatch","phone":"03216660001","cnic":"4210199887765"}'::jsonb, null)$$),
  'choose the existing customer');

-- ============================================================================
-- Employee permissions / RLS
-- ============================================================================
reset role;
select set_config('request.jwt.claim.sub', :'emp', false);
set role authenticated;

select tests.expect_error(
  format($$select buy_phone('{"name":"Emp Phone"}'::jsonb, 'EMP-0001', null, 1000, null,
      '{"name":"X","phone":"03210009999"}'::jsonb, null)$$),
  'not allowed');
select tests.expect_error(
  format($$select save_product(null, '{"name":"Emp","track_mode":"unit","imei":"EMP-0002"}'::jsonb, 1, null)$$),
  'not allowed');
select tests.expect_error(
  format($$select buyback_phone(%L, null, 100, '{}'::jsonb)$$, :'phone_one'),
  'not allowed');
select tests.expect_error(
  $$select lookup_phone_by_imei('BP-0101')$$,
  'not allowed');
select tests.expect_error(
  $$select admin_create_customer('{"name":"Emp Customer"}'::jsonb)$$,
  'not allowed');
select tests.assert(
  (select count(*) = 0 from phone_purchases),
  'employee cannot read phone purchase history');
select tests.assert(
  (select count(*) = 0 from product_costs),
  'employee cannot read product costs');
select tests.assert(
  (select count(*) = 0 from customers),
  'employee cannot read full customer records');
select tests.assert(
  (select bool_and(not (to_jsonb(cp) ? 'cnic') and not (to_jsonb(cp) ? 'address'))
   from customer_picker() cp),
  'customer picker exposes only id, name, phone');

reset role;
select set_config('request.jwt.claim.sub', '', false);

\o
select 'ALL PHONES + CNIC TESTS PASSED' as result;
