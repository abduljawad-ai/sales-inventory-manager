-- ShopStock — Database webhooks for push/Windows-adjacent alerts (Release).
--
-- The live project already has these triggers. Run this template only on a
-- fresh Supabase project (SQL editor or psql as the postgres role).
--
-- Before running:
--   1. Deploy notify-admin Edge Function:
--        npx supabase functions deploy notify-admin --no-verify-jwt --use-api --yes
--   2. Generate a long random secret and set it on the function:
--        npx supabase secrets set NOTIFY_WEBHOOK_SECRET=<same secret> --yes
--   3. Replace __PROJECT_URL__ and __WEBHOOK_SECRET__ below.
--
-- pg_net sends the HTTP request asynchronously, so saving a sale is never
-- slowed down or blocked by notification failures.

create extension if not exists pg_net;

create or replace function public.notify_admin_webhook() returns trigger
language plpgsql security definer set search_path = public, extensions, net as $$
declare
  v_payload jsonb;
begin
  if tg_table_name = 'sales' and tg_op = 'INSERT' then
    v_payload := jsonb_build_object(
      'type', 'INSERT', 'table', 'sales', 'schema', 'public',
      'record', to_jsonb(new)
    );
  elsif tg_table_name = 'products' and tg_op = 'UPDATE' then
    v_payload := jsonb_build_object(
      'type', 'UPDATE', 'table', 'products', 'schema', 'public',
      'record', to_jsonb(new), 'old_record', to_jsonb(old)
    );
  else
    return coalesce(new, old);
  end if;

  perform net.http_post(
    url := '__PROJECT_URL__/functions/v1/notify-admin',
    body := v_payload,
    headers := jsonb_build_object(
      'Content-Type', 'application/json',
      'x-webhook-secret', '__WEBHOOK_SECRET__'
    ),
    timeout_milliseconds := 5000
  );
  return coalesce(new, old);
end $$;

revoke all on function public.notify_admin_webhook() from public, anon, authenticated;

drop trigger if exists notify_admin_sale_insert on public.sales;
create trigger notify_admin_sale_insert
  after insert on public.sales
  for each row execute function public.notify_admin_webhook();

drop trigger if exists notify_admin_product_stock on public.products;
create trigger notify_admin_product_stock
  after update of qty on public.products
  for each row
  when (old.qty is distinct from new.qty)
  execute function public.notify_admin_webhook();
