-- Supabase-only alerts: Firebase push plumbing is gone (migration 0007).
-- Sales/stock flows still work (earlier tests record sales after all
-- migrations are applied).

\set ON_ERROR_STOP on
\o /dev/null

select tests.assert(
  to_regclass('public.device_tokens') is null,
  'device_tokens table removed');
select tests.assert(
  to_regprocedure('public.notify_admin_webhook()') is null,
  'notify_admin_webhook function removed');
select tests.assert(
  (select count(*)
     from pg_trigger t
     join pg_class c on c.oid = t.tgrelid
     join pg_namespace n on n.oid = c.relnamespace
    where n.nspname = 'public'
      and not t.tgisinternal
      and t.tgname in ('notify_admin_sale_insert', 'notify_admin_product_stock')) = 0,
  'notify-admin triggers removed');

\o
select 'ALL SUPABASE-ONLY TESTS PASSED' as result;
