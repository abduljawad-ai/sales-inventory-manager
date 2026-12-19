-- ShopStock — remove unused Firebase/FCM push plumbing (Supabase-only alerts)
--
-- Alerts are delivered from Supabase Realtime to local notifications while
-- the app is running (Windows toast/tray, Android notification). No Firebase
-- project, device tokens, database webhooks or notify-admin Edge Function are
-- needed. Safe on fresh installs too (drop if exists).

drop trigger if exists notify_admin_sale_insert on public.sales;
drop trigger if exists notify_admin_product_stock on public.products;
drop function if exists public.notify_admin_webhook();
drop table if exists public.device_tokens;
