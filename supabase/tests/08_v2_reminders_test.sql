-- V2-3 backend tests: Udhaar reminder dates, extension log and next due view

\set ON_ERROR_STOP on
\o /dev/null

\set admin 'e1111111-1111-1111-1111-111111111111'
\set emp   'e2222222-2222-2222-2222-222222222222'

reset role;
select set_config('request.jwt.claim.sub', '', false);

insert into auth.users (id, email) values
  (:'admin', 'owner-rem@shop.local'),
  (:'emp',   'ali-rem@shop.local');

insert into profiles (id, full_name, role, active) values
  (:'admin', 'Owner Rem', 'admin',    true),
  (:'emp',   'Ali Rem',   'employee', true);

select id as cash_id from payment_methods where name = 'Cash' \gset
select id as credit_id from payment_methods where is_credit and not is_installment \gset

select set_config('request.jwt.claim.sub', :'admin', false);
set role authenticated;

select admin_create_customer('{"name":"Reminder Customer","phone":"03220000001"}'::jsonb) as cust \gset
select save_product(
  null,
  '{"name":"Reminder part","track_mode":"quantity","sale_price":1000,"low_stock_threshold":2}'::jsonb,
  600, 10
) as p \gset

-- Credit sale with next reminder + note
select record_sale(
  'a1111111-1111-1111-1111-111111111111',
  null, null, :'credit_id', null,
  format('[{"product_id":"%s","qty":1,"unit_price":1000}]', :'p')::jsonb,
  :'cust',
  '2026-12-25'::date,
  'Call after 25th'
) as sale1 \gset

select tests.assert(
  (select next_reminder_date = '2026-12-25' and reminder_note = 'Call after 25th'
   from sales where id = :'sale1'),
  'credit sale saves reminder date and note');
select tests.assert(
  (select next_reminder_date = '2026-12-25' from customer_balances where customer_id = :'cust'),
  'customer balance view shows next reminder date');

-- Non-credit sale ignores reminder fields
select record_sale(
  'a2222222-2222-2222-2222-222222222222',
  'Cash buyer', null, :'cash_id', null,
  format('[{"product_id":"%s","qty":1,"unit_price":1000}]', :'p')::jsonb,
  null,
  '2026-12-20'::date,
  'Should be ignored'
) as sale_cash \gset
select tests.assert(
  (select next_reminder_date is null and reminder_note is null
   from sales where id = :'sale_cash'),
  'non-credit sale has no reminder');

-- Second credit sale with an earlier date becomes the customer's next due
select record_sale(
  'a3333333-3333-3333-3333-333333333333',
  null, null, :'credit_id', null,
  format('[{"product_id":"%s","qty":1,"unit_price":1000}]', :'p')::jsonb,
  :'cust',
  '2026-12-20'::date,
  'First call'
) as sale2 \gset
select tests.assert(
  (select next_reminder_date = '2026-12-20' from customer_balances where customer_id = :'cust'),
  'customer next date is the earliest upcoming reminder');

-- Extend sale2 (earlier) -> next date becomes sale1's date
select extend_sale_reminder(:'sale2', '2027-01-05'::date, 'Asked for more time');
select tests.assert(
  (select next_reminder_date = '2027-01-05' and reminder_note = 'Asked for more time'
   from sales where id = :'sale2'),
  'extend updates reminder date and note');
select tests.assert(
  (select count(*) = 1 and bool_and(old_date = '2026-12-20'
      and old_note = 'First call' and new_date = '2027-01-05'
      and note = 'Asked for more time' and created_by = :'admin')
   from sale_reminder_logs where sale_id = :'sale2'),
  'extension log records previous date/note and new date/note');
select tests.assert(
  (select next_reminder_date = '2026-12-25' from customer_balances where customer_id = :'cust'),
  'customer next date updates after extension');

-- Repeated extension logs both entries
select extend_sale_reminder(:'sale1', '2027-01-10'::date, 'Pay after salary');
select extend_sale_reminder(:'sale1', '2027-01-20'::date, 'One more week');
select tests.assert(
  (select count(*) from sale_reminder_logs where sale_id = :'sale1') = 2,
  'repeated extensions are all logged');
select tests.assert(
  (select old_date = '2026-12-25' and old_note = 'Call after 25th'
      and new_date = '2027-01-10' and note = 'Pay after salary'
   from sale_reminder_logs where sale_id = :'sale1' order by id asc limit 1),
  'first extension keeps original note');
select tests.assert(
  (select old_date = '2027-01-10' and old_note = 'Pay after salary'
      and new_date = '2027-01-20' and note = 'One more week'
   from sale_reminder_logs where sale_id = :'sale1' order by id desc limit 1),
  'second extension keeps prior extension note');
select tests.assert(
  (select next_reminder_date = '2027-01-05' from customer_balances where customer_id = :'cust'),
  'customer next date follows the earliest extended sale');

-- Validation
select tests.expect_error(
  format($$select extend_sale_reminder(%L, null, 'x')$$, :'sale1'),
  'Please choose a date');
select tests.expect_error(
  format($$select extend_sale_reminder(%L, '2027-01-01'::date, 'x')$$, :'sale_cash'),
  'Reminders are only for udhaar sales');
select tests.expect_error(
  $$select extend_sale_reminder(gen_random_uuid(), '2027-01-01'::date, 'x')$$,
  'Sale not found');

-- Voided sale reminder cannot be extended; voiding clears next due
select void_sale(:'sale2', 'Cancelled sale');
select tests.expect_error(
  format($$select extend_sale_reminder(%L, '2027-01-01'::date, 'x')$$, :'sale2'),
  'This sale is cancelled');
select tests.assert(
  (select next_reminder_date = '2027-01-20' from customer_balances where customer_id = :'cust'),
  'voided sale ignored in customer next date');

-- ============================================================================
-- Permissions
-- ============================================================================
reset role;
select set_config('request.jwt.claim.sub', :'emp', false);
set role authenticated;

select tests.expect_error(
  format($$select extend_sale_reminder(%L, '2027-02-01'::date, 'Hack')$$, :'sale1'),
  'not allowed');
select tests.assert(
  (select count(*) from sale_reminder_logs) = 0,
  'employee cannot read reminder log');
select tests.expect_error(
  $$insert into sale_reminder_logs (sale_id, new_date) values (gen_random_uuid(), '2027-01-01')$$,
  'permission denied');

-- Employee can still record a udhaar sale choosing a saved customer
select tests.assert(
  (select count(*) from customer_picker() where id = :'cust') = 1,
  'employee can pick saved customer');

reset role;
set role anon;
select tests.expect_error(
  $$select extend_sale_reminder(gen_random_uuid(), '2027-02-01'::date, 'Anon')$$,
  'permission denied');
select tests.expect_error('select count(*) from sale_reminder_logs', 'permission denied');

reset role;
select set_config('request.jwt.claim.sub', '', false);

\o
select 'ALL V2 REMINDER TESTS PASSED' as result;
