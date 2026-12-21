-- Phase 7 backend tests: employee access toggle + admin settings (plan section 18)

\set ON_ERROR_STOP on
\o /dev/null

\set admin '66666666-6666-6666-6666-666666666666'
\set emp   '77777777-7777-7777-7777-777777777777'

reset role;
select set_config('request.jwt.claim.sub', '', false);

insert into auth.users (id, email) values
  (:'admin', 'owner3@shop.local'),
  (:'emp',   'ali3@shop.local');

insert into profiles (id, full_name, role, active) values
  (:'admin', 'Owner Three', 'admin',    true),
  (:'emp',   'Ali Three',   'employee', true);

select tests.assert(
  (select default_low_stock from shop_settings where id = 1) = 2,
  'default low stock starts at 2');

-- ============================================================================
-- set_employee_active
-- ============================================================================
reset role;
select set_config('request.jwt.claim.sub', :'emp', false);
set role authenticated;

select tests.expect_error(
  format($$select set_employee_active(%L, false)$$, :'emp'),
  'not allowed');

reset role;
select set_config('request.jwt.claim.sub', :'admin', false);
set role authenticated;

select tests.expect_error(
  format($$select set_employee_active(%L, false)$$, :'admin'),
  'cannot turn off an owner account');
select tests.expect_error(
  format($$select set_employee_active(%L, false)$$, '11111111-1111-1111-1111-111111111111'),
  'cannot turn off an owner account');
select tests.expect_error(
  $$select set_employee_active(gen_random_uuid(), false)$$,
  'Employee not found');

select set_employee_active(:'emp', false);
select tests.assert((select active from profiles where id = :'emp') = false, 'employee turned off');

reset role;
select set_config('request.jwt.claim.sub', :'emp', false);
set role authenticated;

select tests.assert((select count(*) from products) = 0, 'turned-off employee sees no products');
select tests.assert((select count(*) from sales) = 0, 'turned-off employee sees no sales');
select tests.assert((select count(*) from categories) = 0, 'turned-off employee sees no categories');
select tests.assert((select count(*) from payment_methods) = 0, 'turned-off employee sees no payment methods');
select tests.assert((select count(*) from shop_settings) = 0, 'turned-off employee sees no shop settings');
select tests.assert((select count(*) from profiles) = 1, 'turned-off employee still sees own profile');
select tests.assert((select active from profiles where id = :'emp') = false, 'own profile shows turned off');
select tests.expect_error(
  $$select record_sale(gen_random_uuid(), null, null,
      (select id from payment_methods limit 1), null, '[]'::jsonb)$$,
  'not allowed');
select tests.expect_error(
  $$select adjust_stock(gen_random_uuid(), 1, 'restock', null)$$,
  'not allowed');

-- Turn access back on
reset role;
select set_config('request.jwt.claim.sub', :'admin', false);
set role authenticated;
select set_employee_active(:'emp', true);
select tests.assert((select active from profiles where id = :'emp') = true, 'employee turned back on');

reset role;
select set_config('request.jwt.claim.sub', :'emp', false);
set role authenticated;
select tests.assert((select count(*) from products) > 0, 're-enabled employee sees products again');
select tests.assert((select count(*) from categories) = 9, 're-enabled employee sees categories again');

-- Employee cannot change profiles or toggle access
select tests.expect_error(
  format($$select set_employee_active(%L, false)$$, :'emp'),
  'not allowed');
select tests.expect_error(
  format($$update profiles set active = false where id = %L$$, :'emp'),
  'permission denied');

-- ============================================================================
-- Admin settings: shop settings, categories, payment methods
-- ============================================================================
select tests.expect_error(
  $$insert into categories (name) values ('Employee category')$$,
  'row-level security');
select tests.expect_error(
  $$insert into payment_methods (name) values ('Employee method')$$,
  'row-level security');
update categories set name = 'Hacked' where name = 'Glass';
delete from payment_methods where name = 'Cash';
reset role;
select tests.assert((select count(*) from categories where name = 'Glass') = 1, 'employee cannot rename categories');
select tests.assert((select count(*) from categories where name = 'Hacked') = 0, 'employee rename blocked');
select tests.assert((select count(*) from payment_methods where name = 'Cash') = 1, 'employee cannot delete payment methods');
reset role;
select set_config('request.jwt.claim.sub', :'emp', false);
set role authenticated;
update shop_settings set shop_name = 'Hacked', default_low_stock = 99;
reset role;
select tests.assert((select shop_name from shop_settings where id = 1) = 'My Shop', 'employee cannot change shop name');
select tests.assert((select default_low_stock from shop_settings where id = 1) = 2, 'employee cannot change default low stock');

-- Admin can edit settings, categories and payment methods directly
select set_config('request.jwt.claim.sub', :'admin', false);
set role authenticated;

update shop_settings set shop_name = 'Gopang Mobiles', default_low_stock = 3 where id = 1;
select tests.assert((select shop_name from shop_settings where id = 1) = 'Gopang Mobiles', 'admin changes shop name');
select tests.assert((select default_low_stock from shop_settings where id = 1) = 3, 'admin changes default low stock');
select tests.expect_error(
  $$update shop_settings set default_low_stock = -1 where id = 1$$,
  'check constraint');

insert into categories (name, sort_order) values ('Test category', 50) returning id as cat \gset
update categories set name = 'Test category renamed' where id = :'cat';
select tests.assert((select name from categories where id = :'cat') = 'Test category renamed', 'admin renames category');
update categories set active = false where id = :'cat';
select tests.assert((select active from categories where id = :'cat') = false, 'admin hides category');
delete from categories where id = :'cat';
select tests.assert((select count(*) from categories where id = :'cat') = 0, 'admin deletes unused category');

insert into payment_methods (name, sort_order) values ('Test method', 50) returning id as pay \gset
update payment_methods set name = 'Test method renamed', active = false where id = :'pay';
select tests.assert(
  (select name from payment_methods where id = :'pay') = 'Test method renamed'
  and (select active from payment_methods where id = :'pay') = false,
  'admin edits payment method');
delete from payment_methods where id = :'pay';
select tests.assert((select count(*) from payment_methods where id = :'pay') = 0, 'admin deletes unused payment method');

-- Restore defaults for any later runs
update shop_settings set shop_name = 'My Shop', default_low_stock = 2 where id = 1;

select tests.assert(
  (select count(*) from payment_methods where is_credit) = 2
  and (select count(*) from payment_methods where is_installment) = 1,
  'still exactly one udhaar and one installment credit method');

\o
select 'ALL PHASE 7 TESTS PASSED' as result;
