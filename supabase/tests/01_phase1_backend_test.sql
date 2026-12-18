-- Phase 1 backend tests (plan section 18: Phase 1 "Done when")
-- Runs against a local Postgres with Supabase stubs (00_stubs.sql), migrations applied.
-- Any failed assertion raises an exception and stops the run.

\set ON_ERROR_STOP on

-- query results are noise; errors and notices still go to stderr/stdout
\o /dev/null

\set admin '11111111-1111-1111-1111-111111111111'
\set emp   '22222222-2222-2222-2222-222222222222'
\set off   '33333333-3333-3333-3333-333333333333'

create extension if not exists dblink;

-- Test helpers ---------------------------------------------------------------
create schema if not exists tests;
grant usage on schema tests to public;

create or replace function tests.assert(p_cond boolean, p_msg text) returns void
language plpgsql as $$
begin
  if coalesce(p_cond, false) is not true then
    raise exception 'FAIL: %', p_msg;
  end if;
end $$;

create or replace function tests.expect_error(p_sql text, p_contains text default null) returns void
language plpgsql as $$
begin
  begin
    execute p_sql;
  exception when others then
    if p_contains is not null and position(lower(p_contains) in lower(sqlerrm)) = 0 then
      raise exception 'FAIL: expected error containing "%" but got "%"', p_contains, sqlerrm;
    end if;
    return;
  end;
  raise exception 'FAIL: expected an error but the statement succeeded: %', p_sql;
end $$;

-- Two concurrent sales of the last unit: exactly one must succeed --------------
create or replace function tests.concurrent_last_unit_test(
  p_emp uuid, p_product uuid, p_payment_method uuid
) returns void
language plpgsql as $$
declare
  v_conn text := format(
    $q$host=127.0.0.1 port=5432 dbname=postgres user=postgres password=postgres options='-c request.jwt.claim.sub=%s'$q$,
    p_emp);
  v_ref1 uuid := gen_random_uuid();
  v_ref2 uuid := gen_random_uuid();
  v_items text;
  v_sql1 text;
  v_sql2 text;
  v_count int;
begin
  v_items := jsonb_build_array(jsonb_build_object(
    'product_id', p_product, 'qty', 1, 'unit_price', 25000))::text;
  v_sql1 := format($q$select record_sale(%L, null, null, %L, null, %L::jsonb)$q$, v_ref1, p_payment_method, v_items);
  v_sql2 := format($q$select record_sale(%L, null, null, %L, null, %L::jsonb)$q$, v_ref2, p_payment_method, v_items);

  perform dblink_connect('t1', v_conn);
  perform dblink_connect('t2', v_conn);
  perform dblink_exec('t1', 'begin');
  perform dblink_exec('t2', 'begin');

  -- session 1 gets the row lock first
  perform dblink_send_query('t1', v_sql1);
  perform pg_sleep(0.4);

  -- session 2 asks for the same last unit and blocks on the row lock
  perform dblink_send_query('t2', v_sql2);
  perform pg_sleep(0.4);

  -- session 1 finishes and commits -> stock is now 0
  loop
    perform 1 from dblink_get_result('t1') as t(sale_id uuid);
    exit when not found;
  end loop;
  perform dblink_exec('t1', 'commit');

  -- session 2 wakes up, sees qty 0 and must be rejected
  begin
    loop
      perform 1 from dblink_get_result('t2') as t(sale_id uuid);
      exit when not found;
    end loop;
    raise exception 'FAIL: second concurrent sale should have been rejected';
  exception when others then
    if sqlerrm like 'FAIL:%' then raise; end if;
    raise notice 'ok: second concurrent sale rejected: %', sqlerrm;
  end;

  -- drain any leftover async state, then close the failed transaction
  begin
    loop
      perform 1 from dblink_get_result('t2') as t(sale_id uuid);
      exit when not found;
    end loop;
  exception when others then
    null;
  end;
  begin
    perform dblink_exec('t2', 'rollback');
  exception when others then
    null;
  end;

  perform dblink_disconnect('t1');
  perform dblink_disconnect('t2');

  select count(*) into v_count from sales where client_ref in (v_ref1, v_ref2);
  perform tests.assert(v_count = 1, 'exactly one of the two concurrent sales exists');
end $$;

grant execute on all functions in schema tests to public;

-- Fixtures -------------------------------------------------------------------
insert into auth.users (id, email) values
  (:'admin', 'owner@shop.local'),
  (:'emp',   'ali@shop.local'),
  (:'off',   'old@shop.local');

insert into profiles (id, full_name, role, active) values
  (:'admin', 'Owner',        'admin',    true),
  (:'emp',   'Ali',          'employee', true),
  (:'off',   'Former Staff', 'employee', false);

select id as cash_id from payment_methods where name = 'Cash' \gset

select tests.assert((select count(*) from categories) = 9, 'seed categories');
select tests.assert((select count(*) from payment_methods) = 4, 'seed payment methods');
select tests.assert((select shop_name from shop_settings) = 'My Shop', 'seed shop_settings');
select tests.assert((select public from storage.buckets where id = 'product-images'), 'product-images bucket is public');

-- Schema-level guards ----------------------------------------------------------
select tests.expect_error(
  $$insert into products (name, track_mode, qty) values ('Bad phone', 'unit', 2)$$,
  'unit_phone_one_piece');

-- ============================================================================
-- Admin: products, stock, updates
-- ============================================================================
select set_config('request.jwt.claim.sub', :'admin', false);
set role authenticated;

-- quantity product
select save_product(
  null,
  jsonb_build_object(
    'name', 'Samsung A12 panel',
    'category_id', (select id from categories where name = 'Panels / Displays'),
    'track_mode', 'quantity',
    'sale_price', 4500,
    'low_stock_threshold', 2,
    'brand', 'Samsung'
  ),
  3000, 5
) as p1 \gset

-- unit phone: p_initial_qty 5 must be ignored, qty forced to 1
select save_product(
  null,
  '{"name":"iPhone 11 64GB","track_mode":"unit","sale_price":60000,"condition":"used","imei":"123456789012345"}'::jsonb,
  45000, 5
) as p2 \gset

select save_product(
  null,
  '{"name":"Redmi Note 10","track_mode":"unit","sale_price":25000,"imei":"999888777666555"}'::jsonb,
  18000, 0
) as p3 \gset

select tests.assert((select qty from products where id = :'p1') = 5, 'quantity product gets initial qty');
select tests.assert((select qty from products where id = :'p2') = 1, 'unit phone forced to qty 1');
select tests.assert((select qty from products where id = :'p3') = 1, 'unit phone created with qty 1');
select tests.assert((select condition from products where id = :'p2') = 'used', 'condition stored');
select tests.assert((select imei from products where id = :'p2') = '123456789012345', 'IMEI stored');
select tests.assert((select cost_price from product_costs where product_id = :'p1') = 3000, 'cost stored');
select tests.assert(
  (select count(*) from stock_movements where product_id = :'p1' and reason = 'initial' and delta = 5 and qty_after = 5) = 1,
  'initial movement logged');
select tests.assert(
  (select count(*) from stock_movements where product_id = :'p3' and reason = 'initial' and delta = 1) = 1,
  'initial movement logged for unit phone');

select tests.expect_error(
  $$select save_product(null, '{"name":"Clone","track_mode":"unit","imei":"123456789012345"}'::jsonb, 0, 0)$$,
  'already used');

-- adjust_stock ----------------------------------------------------------------
select adjust_stock(:'p1', 3, 'restock', 'New delivery');
select tests.assert((select qty from products where id = :'p1') = 8, 'restock adds stock');
select tests.assert(
  (select qty_after from stock_movements where product_id = :'p1' and reason = 'restock') = 8,
  'restock movement qty_after');

select tests.expect_error(
  format($$select adjust_stock(%L, -100, 'adjustment', null)$$, :'p1'),
  'Not enough stock');
select tests.expect_error(
  format($$select adjust_stock(%L, 1, 'restock', null)$$, :'p2'),
  'single phone');
select tests.expect_error(
  format($$select adjust_stock(%L, 1, 'sale', null)$$, :'p1'),
  'choose why');
select tests.expect_error(
  format($$select adjust_stock(%L, 0, 'adjustment', null)$$, :'p1'),
  'enter a stock change');
select tests.assert((select qty from products where id = :'p1') = 8, 'failed adjust_stock changes nothing');

select adjust_stock(:'p1', -2, 'damage', 'Broken');
select tests.assert((select qty from products where id = :'p1') = 6, 'damage lowers stock');
select tests.assert(
  (select qty_after from stock_movements where product_id = :'p1' and reason = 'damage') = 6,
  'damage movement logged');

-- save_product update -----------------------------------------------------------
select pg_sleep(0.05);
select save_product(:'p1', '{"notes":"Test note"}'::jsonb, null, null);
select tests.assert((select name from products where id = :'p1') = 'Samsung A12 panel', 'partial update keeps name');
select tests.assert((select notes from products where id = :'p1') = 'Test note', 'partial update sets note');
select tests.assert((select cost_price from product_costs where product_id = :'p1') = 3000, 'null cost keeps cost');
select tests.assert((select qty from products where id = :'p1') = 6, 'partial update keeps qty');
select tests.assert((select updated_at > created_at from products where id = :'p1'), 'updated_at moves on update');

select tests.expect_error(
  format($$select save_product(%L, '{"track_mode":"unit"}'::jsonb, null, null)$$, :'p1'),
  'Set stock to 1 first');

-- hide / show product -------------------------------------------------------------
select set_product_active(:'p1', false);
select tests.assert((select active from products where id = :'p1') = false, 'hide product');
select tests.expect_error(
  format($$select record_sale(%L, null, null, %L, null, %L::jsonb)$$,
    gen_random_uuid(), :'cash_id',
    format('[{"product_id":"%s","qty":1,"unit_price":4500}]', :'p1')),
  'not found or inactive');
select tests.assert((select count(*) from sales) = 0, 'sale of hidden product leaves no row');
select set_product_active(:'p1', true);
select tests.assert((select active from products where id = :'p1') = true, 'show product again');
select tests.assert((select qty from products where id = :'p1') = 6, 'hidden sale attempt did not change stock');

-- ============================================================================
-- Employee: RLS and RPC permissions
-- ============================================================================
reset role;
select set_config('request.jwt.claim.sub', :'emp', false);
set role authenticated;

select tests.assert((select count(*) from products) >= 3, 'employee can read products');
select tests.assert((select count(*) from categories) = 9, 'employee can read categories');
select tests.assert((select count(*) from payment_methods) = 4, 'employee can read payment methods');
select tests.assert((select count(*) from shop_settings) = 1, 'employee can read shop settings');
select tests.assert((select count(*) from product_costs) = 0, 'employee cannot read product_costs');
select tests.assert((select count(*) from stock_movements) = 0, 'employee cannot read stock_movements');
select tests.assert((select count(*) from sale_item_costs) = 0, 'employee cannot read sale_item_costs');
select tests.assert((select count(*) from profiles) = 1, 'employee sees only own profile');
select tests.assert((select count(*) from profiles where id = :'emp') = 1, 'employee sees own profile');

select tests.expect_error($$insert into products (name) values ('hack')$$, 'permission denied');
select tests.expect_error(format($$update products set qty = 999 where id = %L$$, :'p1'), 'permission denied');
select tests.expect_error($$delete from products$$, 'permission denied');
select tests.expect_error(
  $$insert into sales (client_ref, sold_by, payment_method_id, total)
    values (gen_random_uuid(), auth.uid(), (select id from payment_methods limit 1), 1)$$,
  'permission denied');
select tests.expect_error(
  $$insert into sale_items (sale_id, product_id, product_name, qty, unit_price, list_price)
    values (gen_random_uuid(), gen_random_uuid(), 'x', 1, 1, 1)$$,
  'permission denied');
select tests.expect_error($$insert into product_costs (product_id, cost_price) values (gen_random_uuid(), 1)$$, 'permission denied');
select tests.expect_error($$insert into stock_movements (product_id, delta, qty_after, reason) values (gen_random_uuid(), 1, 1, 'restock')$$, 'permission denied');
select tests.expect_error($$insert into categories (name) values ('Hack')$$, 'row-level security');
update shop_settings set shop_name = 'Hacked';
select tests.assert((select shop_name from shop_settings) = 'My Shop', 'employee cannot change shop settings');

select tests.expect_error($$select save_product(null, '{}'::jsonb, 0, 0)$$, 'not allowed');
select tests.expect_error($$select adjust_stock(gen_random_uuid(), 1, 'restock', null)$$, 'not allowed');
select tests.expect_error($$select set_product_active(gen_random_uuid(), false)$$, 'not allowed');
select tests.expect_error($$select void_sale(gen_random_uuid(), 'x')$$, 'not allowed');
select tests.expect_error($$select dashboard_summary(now(), now())$$, 'not allowed');

-- ============================================================================
-- Selling: record_sale (employee)
-- ============================================================================
select record_sale(
  'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa',
  null, null, :'cash_id', null,
  format($$[{"product_id":"%s","qty":2,"unit_price":4500},{"product_id":"%s","qty":1,"unit_price":55000}]$$, :'p1', :'p2')::jsonb
) as sale1 \gset

select tests.assert((select total from sales where id = :'sale1') = 64000, 'sale total');
select tests.assert((select qty from products where id = :'p1') = 4, 'stock decremented for p1');
select tests.assert((select qty from products where id = :'p2') = 0, 'stock decremented for p2');
select tests.assert(
  (select list_price from sale_items where sale_id = :'sale1' and product_id = :'p2') = 60000,
  'list price snapshot stored');
select tests.assert(
  (select unit_price from sale_items where sale_id = :'sale1' and product_id = :'p2') = 55000,
  'sold price stored');
select tests.assert(
  (select count(*) from sale_item_costs) = 0,
  'employee still sees no profit data after a sale');
select tests.assert(
  (select count(*) from stock_movements) = 0,
  'employee still sees no stock movements after a sale');

-- idempotent retry: same client_ref returns the same sale, no double decrement
select record_sale(
  'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa',
  null, null, :'cash_id', null,
  format($$[{"product_id":"%s","qty":1,"unit_price":4500}]$$, :'p1')::jsonb
) as sale1_again \gset
select tests.assert(:'sale1_again' = :'sale1', 'same client_ref returns same sale');
select tests.assert((select qty from products where id = :'p1') = 4, 'retry does not decrement twice');
select tests.assert((select count(*) from sales) = 1, 'retry does not create a second sale');

-- selling more than stock fails and changes nothing (whole sale rolls back)
select tests.expect_error(
  format($$select record_sale(%L, null, null, %L, null, %L::jsonb)$$,
    gen_random_uuid(), :'cash_id',
    format('[{"product_id":"%s","qty":1,"unit_price":4500},{"product_id":"%s","qty":1,"unit_price":55000}]', :'p1', :'p2')),
  'insufficient stock');
select tests.assert((select qty from products where id = :'p1') = 4, 'failed sale rolls back p1');
select tests.assert((select qty from products where id = :'p2') = 0, 'failed sale rolls back p2');
select tests.assert((select count(*) from sales) = 1, 'failed sale leaves no sales row');

-- ============================================================================
-- Admin sale + visibility (employee sees own sales only)
-- ============================================================================
reset role;
select set_config('request.jwt.claim.sub', :'admin', false);
set role authenticated;

select record_sale(
  'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb',
  'Walk-in', null, :'cash_id', null,
  format($$[{"product_id":"%s","qty":1,"unit_price":4500}]$$, :'p1')::jsonb
) as sale_admin \gset
select tests.assert((select qty from products where id = :'p1') = 3, 'admin sale decrements stock');

reset role;
select set_config('request.jwt.claim.sub', :'emp', false);
set role authenticated;
select tests.assert((select count(*) from sales) = 1, 'employee sees only own sales');
select tests.assert((select count(*) from sales where id = :'sale_admin') = 0, 'employee cannot see admin sale');
select tests.assert((select count(*) from sale_items) = 2, 'employee sees only own sale items');

-- ============================================================================
-- void_sale (admin)
-- ============================================================================
reset role;
select set_config('request.jwt.claim.sub', :'admin', false);
set role authenticated;

select tests.assert((select count(*) from sales) = 2, 'admin sees all sales');
select tests.assert((select count(*) from sale_items) = 3, 'admin sees all sale items');
select tests.assert((select count(*) from sale_item_costs) = 3, 'admin sees all costs');
select tests.assert(
  (select count(*) from stock_movements where product_id = :'p1' and reason = 'sale') = 2,
  'sale movements logged');
select tests.assert(
  (select count(*) from stock_movements where sale_id = :'sale1' and reason = 'sale') = 2,
  'sale movements linked to sale');

select void_sale(:'sale1', 'Customer returned items');
select tests.assert((select qty from products where id = :'p1') = 5, 'void restores stock (p1)');
select tests.assert((select qty from products where id = :'p2') = 1, 'void restores stock (p2)');
select tests.assert((select voided from sales where id = :'sale1'), 'sale marked cancelled');
select tests.assert((select voided_by from sales where id = :'sale1') = :'admin', 'voided_by set');
select tests.assert((select void_reason from sales where id = :'sale1') = 'Customer returned items', 'void reason stored');
select tests.assert(
  (select count(*) from stock_movements where sale_id = :'sale1' and reason = 'sale_void') = 2,
  'void movements logged');
select tests.assert(
  (select qty_after from stock_movements where sale_id = :'sale1' and product_id = :'p1' and reason = 'sale_void') = 5,
  'void movement qty_after correct');

select tests.expect_error(
  format($$select void_sale(%L, 'again')$$, :'sale1'),
  'already cancelled');
select tests.assert((select qty from products where id = :'p1') = 5, 'second void does not restore stock again');
select tests.assert((select qty from products where id = :'p2') = 1, 'second void leaves p2 unchanged');

-- ============================================================================
-- Concurrency: two sales of the last unit -> exactly one succeeds
-- ============================================================================
reset role;
select tests.concurrent_last_unit_test(:'emp', :'p3', :'cash_id');
select tests.assert((select qty from products where id = :'p3') = 0, 'last phone sold once');
select tests.assert(
  (select count(*) from sale_items where product_id = :'p3') = 1,
  'one sale item for the last phone');

-- ============================================================================
-- dashboard_summary (admin only)
-- ============================================================================
select set_config('request.jwt.claim.sub', :'admin', false);
set role authenticated;

select tests.assert(
  (dashboard_summary(now() - interval '1 day', now() + interval '1 day')->>'total_sales')::numeric = 29500,
  'dashboard total sales (admin 4500 + concurrent 25000)');
select tests.assert(
  (dashboard_summary(now() - interval '1 day', now() + interval '1 day')->>'sale_count')::int = 2,
  'dashboard sale count excludes voided sale');
select tests.assert(
  (dashboard_summary(now() - interval '1 day', now() + interval '1 day')->>'profit')::numeric = 8500,
  'dashboard profit');
select tests.assert(
  (dashboard_summary(now() - interval '1 day', now() + interval '1 day')->>'low_stock_count')::int = 2,
  'dashboard low stock count');
select tests.assert(
  exists (select 1 from jsonb_array_elements(
    dashboard_summary(now() - interval '1 day', now() + interval '1 day')->'by_payment') e
    where e->>'name' = 'Cash' and (e->>'total')::numeric = 29500 and (e->>'count')::int = 2),
  'dashboard split by payment method');
select tests.assert(
  exists (select 1 from jsonb_array_elements(
    dashboard_summary(now() - interval '1 day', now() + interval '1 day')->'by_employee') e
    where e->>'sold_by' = :'emp' and (e->>'total')::numeric = 25000 and e->>'full_name' = 'Ali'),
  'dashboard split by employee (employee)');
select tests.assert(
  exists (select 1 from jsonb_array_elements(
    dashboard_summary(now() - interval '1 day', now() + interval '1 day')->'by_employee') e
    where e->>'sold_by' = :'admin' and (e->>'total')::numeric = 4500),
  'dashboard split by employee (admin sale)');
select tests.assert(
  (dashboard_summary(now() + interval '1 day', now() + interval '2 days')->>'total_sales')::numeric = 0
  and (dashboard_summary(now() + interval '1 day', now() + interval '2 days')->>'sale_count')::int = 0,
  'dashboard empty range returns zeros');

-- ============================================================================
-- Inactive employee
-- ============================================================================
reset role;
select set_config('request.jwt.claim.sub', :'off', false);
set role authenticated;

select tests.assert((select count(*) from products) = 0, 'inactive employee sees no products');
select tests.assert((select count(*) from sales) = 0, 'inactive employee sees no sales');
select tests.assert((select count(*) from profiles) = 1, 'inactive employee still sees own profile');
select tests.expect_error(
  format($$select record_sale(%L, null, null, %L, null, %L::jsonb)$$,
    gen_random_uuid(), :'cash_id',
    format('[{"product_id":"%s","qty":1,"unit_price":4500}]', :'p1')),
  'not allowed');
select tests.expect_error($$select save_product(null, '{}'::jsonb, 0, 0)$$, 'not allowed');

-- ============================================================================
-- Anon key: no direct table access, no RPC calls
-- ============================================================================
reset role;
set role anon;

select tests.expect_error('select count(*) from products', 'permission denied');
select tests.expect_error($$select save_product(null, '{}'::jsonb, 0, 0)$$, 'permission denied');
select tests.expect_error(
  $$select record_sale(gen_random_uuid(), null, null, gen_random_uuid(), null, '[]'::jsonb)$$,
  'permission denied');
select tests.expect_error($$select dashboard_summary(now(), now())$$, 'permission denied');

-- ============================================================================
-- Storage policies (product-images)
-- ============================================================================
reset role;
select set_config('request.jwt.claim.sub', :'admin', false);
set role authenticated;
insert into storage.objects (bucket_id, name) values ('product-images', 'test.jpg');

reset role;
select set_config('request.jwt.claim.sub', :'emp', false);
set role authenticated;
select tests.expect_error(
  $$insert into storage.objects (bucket_id, name) values ('product-images', 'hack.jpg')$$,
  'row-level security');
update storage.objects set name = 'hacked.jpg' where name = 'test.jpg';
delete from storage.objects where name = 'test.jpg';

reset role;
select tests.assert((select count(*) from storage.objects where name = 'test.jpg') = 1, 'employee cannot update or delete product images');
select tests.assert((select count(*) from storage.objects where name = 'hack.jpg') = 0, 'employee cannot upload product images');

select set_config('request.jwt.claim.sub', :'admin', false);
set role authenticated;
delete from storage.objects where name = 'test.jpg';
reset role;
select tests.assert((select count(*) from storage.objects) = 0, 'admin can delete product images');

\o
select 'ALL PHASE 1 TESTS PASSED' as result;
