-- V2-1 backend tests: customer records, limited picker, sale customer linking
-- Runs after earlier tests with all migrations applied.

\set ON_ERROR_STOP on
\o /dev/null

\set admin 'a1111111-1111-1111-1111-111111111111'
\set emp   'a2222222-2222-2222-2222-222222222222'
\set emp2  'a3333333-3333-3333-3333-333333333333'

reset role;
select set_config('request.jwt.claim.sub', '', false);

insert into auth.users (id, email) values
  (:'admin', 'owner-cust@shop.local'),
  (:'emp',   'ali-cust@shop.local'),
  (:'emp2',  'sara-cust@shop.local');

insert into profiles (id, full_name, role, active) values
  (:'admin', 'Owner Cust', 'admin',    true),
  (:'emp',   'Ali Cust',   'employee', true),
  (:'emp2',  'Sara Cust',  'employee', true);

select id as credit_id from payment_methods where is_credit and not is_installment \gset
select id as cash_id from payment_methods where name = 'Cash' \gset

-- ============================================================================
-- Admin customer CRUD + validation
-- ============================================================================
select set_config('request.jwt.claim.sub', :'admin', false);
set role authenticated;

select tests.expect_error(
  $$select admin_create_customer(null)$$,
  'details are missing');
select tests.expect_error(
  $$select admin_create_customer('{"name":"  "}'::jsonb)$$,
  'customer''s name');
select tests.expect_error(
  $$select admin_create_customer('{"name":"Bad","opening_balance":-5}'::jsonb)$$,
  'Opening balance cannot be less than 0');

select admin_create_customer(jsonb_build_object(
  'name', 'Bilal Trader',
  'cnic', '35202-1234567-1',
  'phone', '03001234567',
  'address', 'Shop 12 Main Bazaar',
  'email', 'bilal@example.com',
  'notes', 'Buys panels often',
  'opening_balance', 250
)) as c1 \gset

select tests.assert(
  (select name = 'Bilal Trader' and cnic = '3520212345671'
      and phone = '03001234567' and address = 'Shop 12 Main Bazaar'
      and email = 'bilal@example.com' and notes = 'Buys panels often'
      and opening_balance = 250 and created_by = :'admin' and updated_by = :'admin'
   from customers where id = :'c1'),
  'admin creates customer with all fields and audit');
select tests.assert(
  (select balance from customer_balances where customer_id = :'c1') = 250,
  'opening balance shows in customer balances');

-- Second customer with optional fields blank / null phone allowed
select admin_create_customer('{"name":"Second Customer"}'::jsonb) as c2 \gset
select tests.assert(
  (select phone is null and cnic is null and opening_balance = 0
   from customers where id = :'c2'),
  'optional customer fields can be empty');
-- Duplicate phone is allowed (no merge / unique identity)
select admin_create_customer('{"name":"Same Phone Customer","phone":"03001234567"}'::jsonb) as c3 \gset
select tests.assert(
  (select count(*) from customers where phone = '03001234567') = 2,
  'duplicate phone numbers are allowed');

select tests.expect_error(
  format($$select admin_update_customer(%L, '{"name":"  "}'::jsonb)$$, :'c1'),
  'customer''s name');
select tests.expect_error(
  format($$select admin_update_customer(%L, '{"opening_balance":-1}'::jsonb)$$, :'c1'),
  'Opening balance cannot be less than 0');
select tests.expect_error(
  $$select admin_update_customer(gen_random_uuid(), '{"name":"Nope"}'::jsonb)$$,
  'Customer not found');

select admin_update_customer(:'c1', jsonb_build_object(
  'name', 'Bilal Trader Updated',
  'cnic', '35202-0000000-9',
  'phone', '03009998888',
  'address', 'New Address',
  'email', 'new@example.com',
  'notes', 'Updated note',
  'opening_balance', 300
));
select tests.assert(
  (select name = 'Bilal Trader Updated' and cnic = '3520200000009'
      and phone = '03009998888' and address = 'New Address'
      and email = 'new@example.com' and notes = 'Updated note'
      and opening_balance = 300 and updated_by = :'admin'
   from customers where id = :'c1'),
  'admin updates all customer fields');

-- Clearing optional fields works
select admin_update_customer(:'c2', '{"phone":"03001110000","email":"a@b.c"}'::jsonb);
select admin_update_customer(:'c2', '{"phone":"","email":"  "}'::jsonb);
select tests.assert(
  (select phone is null and email is null from customers where id = :'c2'),
  'blank optional fields clear to null');

-- Empty accidental customer can be deleted
select admin_delete_customer(:'c3');
select tests.assert(
  (select count(*) from customers where id = :'c3') = 0,
  'empty customer can be deleted');

-- Customer with opening balance/history cannot be deleted
select tests.expect_error(
  format($$select admin_delete_customer(%L)$$, :'c1'),
  'has history and cannot be deleted');

-- ============================================================================
-- Products for sales
-- ============================================================================
select save_product(
  null,
  '{"name":"Customer link panel","track_mode":"quantity","sale_price":1000,"low_stock_threshold":2}'::jsonb,
  600, 10
) as p \gset

-- ============================================================================
-- Employee: limited picker + no customer/admin RPC access
-- ============================================================================
reset role;
select set_config('request.jwt.claim.sub', :'emp', false);
set role authenticated;

select tests.assert(
  (select count(*) from customer_picker() where id = :'c1' and name = 'Bilal Trader Updated'
     and phone = '03009998888') = 1,
  'employee sees saved customer in limited picker');
select tests.assert(
  (select count(*) from customers) = 0,
  'employee cannot read full customers table');
select tests.assert(
  (select count(*) from customer_balances) = 0,
  'employee cannot read customer balances');

select tests.expect_error(
  $$select admin_create_customer('{"name":"Hack"}'::jsonb)$$,
  'not allowed');
select tests.expect_error(
  format($$select admin_update_customer(%L, '{"name":"Hack"}'::jsonb)$$, :'c1'),
  'not allowed');
select tests.expect_error(
  format($$select admin_delete_customer(%L)$$, :'c1'),
  'not allowed');

-- Employee free-text cash sale: unlinked even if the name matches a saved customer
select record_sale(
  'e1111111-1111-1111-1111-111111111111',
  'Bilal Trader Updated', '03009998888', :'cash_id', null,
  format('[{"product_id":"%s","qty":1,"unit_price":1000}]', :'p')::jsonb
) as s_free \gset
select tests.assert(
  (select customer_id is null and customer_name = 'Bilal Trader Updated'
   from sales where id = :'s_free'),
  'free-text sale is not linked automatically');

-- Employee can link a saved customer on their own non-credit sale
select update_sale_customer(:'s_free', :'c1', null);
select tests.assert(
  (select customer_id = :'c1' and customer_name = 'Bilal Trader Updated'
      and customer_phone = '03009998888'
      and customer_updated_by = :'emp' and customer_updated_at is not null
   from sales where id = :'s_free'),
  'employee links saved customer on own cash sale with audit');

-- Employee can unlink back to free text on own non-credit sale
select update_sale_customer(:'s_free', null, 'Typed Name');
select tests.assert(
  (select customer_id is null and customer_name = 'Typed Name'
      and customer_phone is null
   from sales where id = :'s_free'),
  'employee unlinks own cash sale to free text');

-- Unknown customer works (both null)
select record_sale(
  'e2222222-2222-2222-2222-222222222222',
  null, null, :'cash_id', null,
  format('[{"product_id":"%s","qty":1,"unit_price":1000}]', :'p')::jsonb
) as s_unknown \gset
select tests.assert(
  (select customer_id is null and customer_name is null and customer_phone is null
   from sales where id = :'s_unknown'),
  'unknown customer sale stores empty fields');

-- Credit sale requires a saved customer; naming a customer is not enough
select tests.expect_error(
  format($$select record_sale(%L, 'Bilal', '03009998888', %L, null, %L::jsonb)$$,
    gen_random_uuid(), :'credit_id',
    format('[{"product_id":"%s","qty":1,"unit_price":1000}]', :'p')),
  'Please choose a saved customer for udhaar');
select tests.expect_error(
  format($$select record_sale(%L, null, null, %L, null, %L::jsonb, %L)$$,
    gen_random_uuid(), :'credit_id',
    format('[{"product_id":"%s","qty":1,"unit_price":1000}]', :'p'),
    gen_random_uuid()),
  'Customer not found');

-- Employee creates a credit sale for a saved customer
select record_sale(
  'e3333333-3333-3333-3333-333333333333',
  null, null, :'credit_id', null,
  format('[{"product_id":"%s","qty":1,"unit_price":1000}]', :'p')::jsonb,
  :'c1'
) as s_credit \gset
select tests.assert(
  (select customer_id = :'c1' and on_credit and customer_name = 'Bilal Trader Updated'
   from sales where id = :'s_credit'),
  'employee links saved customer on credit sale');

-- Another employee cannot edit Ali's sale
reset role;
select set_config('request.jwt.claim.sub', :'emp2', false);
set role authenticated;
select tests.expect_error(
  format($$select update_sale_customer(%L, %L, null)$$, :'s_free', :'c1'),
  'not allowed');
select tests.expect_error(
  format($$select update_sale_customer(%L, %L, null)$$, :'s_credit', :'c1'),
  'not allowed');

-- ============================================================================
-- Admin can update customer links on any non-voided sale
-- ============================================================================
reset role;
select set_config('request.jwt.claim.sub', :'admin', false);
set role authenticated;

-- Linking a cash sale does not change the balance; still opening 300 + credit 1000.
select tests.assert(
  (select balance from customer_balances where customer_id = :'c1') = 1300,
  'balance = opening balance + credit sale');

-- Admin links the free-text sale to another customer
select update_sale_customer(:'s_free', :'c2', null);
select tests.assert(
  (select customer_id = :'c2' and customer_name = 'Second Customer'
      and customer_updated_by = :'admin'
   from sales where id = :'s_free'),
  'admin links any sale to a customer');

-- Admin re-links a credit sale; balances move automatically
select update_sale_customer(:'s_credit', :'c2', null);
select tests.assert(
  (select balance from customer_balances where customer_id = :'c1') = 300,
  'old customer balance loses credit sale');
select tests.assert(
  (select balance from customer_balances where customer_id = :'c2') = 1000,
  'new customer balance gains credit sale');

-- A credit sale cannot be unlinked to free text
select tests.expect_error(
  format($$select update_sale_customer(%L, null, 'No Customer')$$, :'s_credit'),
  'Udhaar sale needs a saved customer');
select tests.expect_error(
  $$select update_sale_customer(gen_random_uuid(), null, 'No Sale')$$,
  'Sale not found');
select tests.expect_error(
  format($$select update_sale_customer(%L, %L, null)$$, :'s_credit', gen_random_uuid()),
  'Customer not found');

-- Customer with linked sales cannot be deleted
select tests.expect_error(
  format($$select admin_delete_customer(%L)$$, :'c2'),
  'has history and cannot be deleted');

-- Voided sale cannot have its customer edited
select void_sale(:'s_free', 'Testing void edit block');
reset role;
select set_config('request.jwt.claim.sub', :'admin', false);
set role authenticated;
select tests.expect_error(
  format($$select update_sale_customer(%L, %L, null)$$, :'s_free', :'c1'),
  'This sale is cancelled');

-- ============================================================================
-- Employee/anon direct table protections
-- ============================================================================
reset role;
select set_config('request.jwt.claim.sub', :'emp', false);
set role authenticated;
select tests.assert((select count(*) from customers) = 0, 'employees still read zero customers');
select tests.assert((select count(*) from customer_balances) = 0, 'employees still read zero balances');

reset role;
set role anon;
select tests.expect_error('select count(*) from customers', 'permission denied');
select tests.expect_error(
  $$select admin_create_customer('{"name":"Anon"}'::jsonb)$$, 'permission denied');
select tests.expect_error(
  format($$select update_sale_customer(%L, null, 'Anon')$$, :'s_credit'),
  'permission denied');

reset role;
select set_config('request.jwt.claim.sub', '', false);

\o
select 'ALL V2 CUSTOMER TESTS PASSED' as result;
