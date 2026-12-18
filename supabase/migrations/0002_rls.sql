-- ShopStock — RLS, grants, realtime and storage (plan section 8)

create or replace function is_staff() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from profiles where id = auth.uid() and active);
$$;

create or replace function is_admin() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from profiles where id = auth.uid() and active and role = 'admin');
$$;

alter table profiles         enable row level security;
alter table categories       enable row level security;
alter table payment_methods  enable row level security;
alter table shop_settings    enable row level security;
alter table products         enable row level security;
alter table product_costs    enable row level security;
alter table stock_movements  enable row level security;
alter table sales            enable row level security;
alter table sale_items       enable row level security;
alter table sale_item_costs  enable row level security;
alter table device_tokens    enable row level security;

-- Read access
create policy profiles_read  on profiles for select using (id = auth.uid() or is_admin());
create policy cat_read       on categories for select using (is_staff());
create policy pay_read       on payment_methods for select using (is_staff());
create policy settings_read  on shop_settings for select using (is_staff());
create policy products_read  on products for select using (is_staff());
create policy costs_read     on product_costs for select using (is_admin());
create policy moves_read     on stock_movements for select using (is_admin());
create policy sales_read     on sales for select using (is_admin() or sold_by = auth.uid());
create policy items_read     on sale_items for select using (
  exists (select 1 from sales s where s.id = sale_id and (is_admin() or s.sold_by = auth.uid())));
create policy itemcosts_read on sale_item_costs for select using (is_admin());

-- Low-risk admin CRUD directly from the app
create policy cat_admin  on categories      for all using (is_admin()) with check (is_admin());
create policy pay_admin  on payment_methods for all using (is_admin()) with check (is_admin());
create policy set_admin  on shop_settings   for update using (is_admin()) with check (is_admin());

-- Own push tokens
create policy tokens_own on device_tokens for all
  using (user_id = auth.uid()) with check (user_id = auth.uid());

-- No INSERT/UPDATE/DELETE policies on: products, product_costs, stock_movements,
-- sales, sale_items, sale_item_costs, profiles  → writes happen ONLY via RPCs (section 9).

-- Realtime
alter publication supabase_realtime add table products, sales;

-- Grants: start from zero (RLS still decides which rows are visible)
revoke all on all tables in schema public from anon, authenticated;

grant select on profiles, categories, payment_methods, shop_settings,
                products, product_costs, stock_movements,
                sales, sale_items, sale_item_costs, device_tokens
  to authenticated;

-- Direct writes only on the low-risk admin tables + own tokens;
-- the row restrictions come from the policies above
grant insert, update, delete on categories, payment_methods, device_tokens to authenticated;
grant update on shop_settings to authenticated;

-- RPCs are for signed-in staff only; the anon key can't call them
revoke execute on all functions in schema public from public, anon;
grant execute on all functions in schema public to authenticated, service_role;

-- Storage bucket `product-images`: public read, admin-only write/delete
insert into storage.buckets (id, name, public)
values ('product-images', 'product-images', true)
on conflict (id) do nothing;

-- Public read; also required so UPDATE/DELETE can see the rows they target
create policy product_images_public_read on storage.objects
  for select using (bucket_id = 'product-images');

create policy product_images_admin_insert on storage.objects
  for insert to authenticated
  with check (bucket_id = 'product-images' and public.is_admin());

create policy product_images_admin_update on storage.objects
  for update to authenticated
  using (bucket_id = 'product-images' and public.is_admin())
  with check (bucket_id = 'product-images' and public.is_admin());

create policy product_images_admin_delete on storage.objects
  for delete to authenticated
  using (bucket_id = 'product-images' and public.is_admin());
