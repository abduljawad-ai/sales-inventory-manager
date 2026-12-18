## 8. Security (RLS + grants) — `supabase/migrations/0002_rls.sql`

```sql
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
```

The udhaar tables (`customers`, `customer_payments`) get the same treatment in migration 0004 (section 7b): admin-only read, no direct writes, added to the realtime publication.

`profiles` is read-only for clients (select grant + read policy only): rows are created by the `manage-employee` Edge Function (service role) and turned on/off by `set_employee_active` (security definer). No policy or grant ever lets a user change their own role or reactivate themselves.

**Storage bucket `product-images`:** public read (paths are random UUIDs, photos are not sensitive); write/delete allowed only when `is_admin()`.

**Auth settings:** public sign-ups OFF, email confirmation OFF, minimum password length 6+.

## 9. Server functions (RPCs) — SQL in `supabase/migrations/0003_rpcs.sql`

All are `security definer`, `set search_path = public`, and check `is_staff()` / `is_admin()` first.

| RPC | Who | What it does | Milestone |
|-----|-----|--------------|-----------|
| `record_sale(...)` | staff | Creates sale + items, decrements stock, logs movements. Idempotent on `client_ref`. Blocks if stock is insufficient | Demo 1 |
| `void_sale(p_sale_id, p_reason)` | admin | Marks voided, restores stock, logs `sale_void` movements. Cannot void twice | Demo 1 (screen in Demo 2) |
| `save_product(p_id, p_fields jsonb, p_cost numeric, p_initial_qty int)` | admin | Create or update product + its cost. On create, writes an `initial` movement | Demo 1 |
| `adjust_stock(p_product_id, p_delta, p_reason, p_note)` | admin | Add stock / fix count / damage. Rejects result < 0. Logs movement | Demo 1 |
| `set_product_active(p_id, p_active)` | admin | Soft delete = "Hide product" (never hard-delete products with history) | Demo 1 |
| `dashboard_summary(p_from, p_to)` | admin | Returns total sales, count, profit, split by payment method and by employee, low-stock count (Demo 2 adds total udhaar owed) | Demo 1 |
| `record_sale(...)` **v2** | staff | Replaces v1 in migration 0004 (`create or replace`). If the payment method `is_credit`: customer name + phone are **required**; finds the customer by phone or creates it; sets `sales.customer_id` and `on_credit = true` | Demo 2 |
| `record_customer_payment(p_client_ref, p_customer_id, p_amount, p_payment_method_id, p_note)` | **admin only** | Locks the customer row, rejects an amount above the balance, inserts the payment. Idempotent on `client_ref` | Demo 2 |
| `manage-employee` (Edge Function) | admin | Verifies caller is admin, then does one action: `create` (auth user `username@shop.local` + profile, password set by the admin) or `reset_password` (sets a new password the admin types for an existing employee). Service-role key stays in Edge Function secrets | Demo 2 |
| `set_employee_active(p_employee_id, p_active)` | admin | Turns an employee's access on/off (`profiles.active`). Rejects targeting an admin account. A turned-off employee keeps their login but `is_staff()` / `is_admin()` are false, so every read and RPC is refused | Demo 2 |

Until `manage-employee` exists (Demo 2), the developer creates employee accounts by hand in the Supabase dashboard.

### `record_sale` reference implementation (v1, used for Demo 1)

```sql
create or replace function record_sale(
  p_client_ref        uuid,
  p_customer_name     text,
  p_customer_phone    text,
  p_payment_method_id uuid,
  p_note              text,
  p_items             jsonb      -- [{"product_id":"…","qty":1,"unit_price":3500}, …]
) returns uuid
language plpgsql security definer set search_path = public as $$
declare
  v_sale_id uuid;
  v_item    jsonb;
  v_prod    products%rowtype;
  v_item_id uuid;
  v_qty     int;
  v_price   numeric(12,2);
  v_total   numeric(12,2) := 0;
begin
  if not is_staff() then raise exception 'not allowed'; end if;

  -- Idempotency: same client_ref → return the existing sale (safe retries)
  select id into v_sale_id from sales where client_ref = p_client_ref;
  if v_sale_id is not null then return v_sale_id; end if;

  if p_items is null or jsonb_array_length(p_items) = 0 then
    raise exception 'sale needs at least one item';
  end if;

  -- Pre-compute total so the sales row is complete on INSERT (webhook fires once, with real data)
  for v_item in select * from jsonb_array_elements(p_items) loop
    v_total := v_total + (v_item->>'qty')::int * (v_item->>'unit_price')::numeric;
  end loop;

  insert into sales (client_ref, sold_by, customer_name, customer_phone,
                     payment_method_id, total, note)
  values (p_client_ref, auth.uid(), nullif(trim(p_customer_name), ''),
          nullif(trim(p_customer_phone), ''), p_payment_method_id, v_total, p_note)
  returning id into v_sale_id;

  for v_item in select * from jsonb_array_elements(p_items) loop
    v_qty   := (v_item->>'qty')::int;
    v_price := (v_item->>'unit_price')::numeric;

    select * into v_prod from products
      where id = (v_item->>'product_id')::uuid and active
      for update;                                   -- row lock: no double-selling
    if not found then raise exception 'product not found or inactive'; end if;
    if v_prod.qty < v_qty then
      raise exception 'insufficient stock for %', v_prod.name;
    end if;

    update products set qty = qty - v_qty, updated_at = now() where id = v_prod.id;

    insert into sale_items (sale_id, product_id, product_name, qty, unit_price, list_price)
    values (v_sale_id, v_prod.id, v_prod.name, v_qty, v_price, v_prod.sale_price)
    returning id into v_item_id;

    insert into sale_item_costs (sale_item_id, unit_cost)
    select v_item_id, coalesce((select cost_price from product_costs where product_id = v_prod.id), 0);

    insert into stock_movements (product_id, delta, qty_after, reason, sale_id, created_by)
    values (v_prod.id, -v_qty, v_prod.qty - v_qty, 'sale', v_sale_id, auth.uid());
  end loop;

  return v_sale_id;
end $$;
```

Notes for implementers:
- If two devices retry the same `client_ref` at the same instant, the second hits the unique constraint → client treats that as "already saved" and fetches the sale.
- A sale tagged below list price (`unit_price < list_price`) shows a small "Discount" chip in the admin feed. No approval flow.
- `void_sale`, `save_product`, `adjust_stock` follow the same pattern: role check → lock rows `for update` → change → write `stock_movements`.
- Error messages that reach the screen must be in plain words (see the wording guide, section 13), e.g. *"Not enough stock for Samsung A12 panel."*

## 10. Realtime and notifications

| Event | Source | Who | How delivered |
|-------|--------|-----|---------------|
| New sale | `INSERT` on `sales` | Admin | Live feed update (all platforms, app open) *(Demo 1)* · toast + FCM push (Android) *(Release)* |
| Low stock | `UPDATE` on `products` where qty crosses `low_stock_threshold` downward | Admin | Same as above |
| Product / stock changed | Realtime on `products` | Everyone | Silent: lists update in place, no refresh button needed *(Demo 1)* |
| Void | `UPDATE` on `sales` | Admin | Feed entry |
| Udhaar payment / customer added | Realtime on `customer_payments`, `customers` (+ `sales` for credit sales and voids) | Admin | Udhaar list, customer history and "Udhaar owed" tile update in place; balances come from refetching `customer_balances`, never computed on-device *(Demo 2)* |

**What is in Demo 1:** live in-app updates only (feed, tiles, stock lists). **Push notifications, the Windows tray and Windows toasts are built at the Release milestone** (Phase 8), after Demo 2.

**Pipeline (Release)**
1. Supabase Database Webhooks on `sales` (INSERT) and `products` (UPDATE) call Edge Function `notify-admin`.
2. For a sale: function loads sale + items + employee name with the service role, builds the message, e.g. **"Ali sold 2 items · Rs 4,500 · Cash"**, sends to every admin token in `device_tokens` via FCM HTTP v1.
3. For low stock: compare `old_record.qty` vs `record.qty` — notify only when the threshold is crossed (not on every later sale).
4. Remove a token from `device_tokens` when FCM reports it invalid.
5. Tapping a push opens the sale detail screen.

**Windows:** FCM is not used on Windows. The Windows app keeps its Realtime connection open, minimizes to the system tray, shows a Windows toast on new sale / low stock, and has an optional "start with Windows" setting. If the app is fully closed, no alert — documented limitation.

**Secrets:** FCM service-account JSON lives only in Edge Function secrets, never in the app or repo. The Android app ships only `google-services.json`.

**Reconnect behavior:** on app resume or network return, re-subscribe and refetch products + today's sales so nothing is missed while asleep.

## 11. Images

- Source: camera or gallery on Android; file picker (and drag-and-drop if easy) on Windows.
- On the device, before upload: resize to **max 1024 px long edge, JPEG q≈80** (~100–150 KB) and a **256 px thumbnail** (~10–20 KB). Run in an isolate so the UI doesn't freeze. Do not rely on server-side resizing (not available on the free plan).
- Upload both to `product-images/{product_id}/{uuid}.jpg` and `…_thumb.jpg`; save paths on the product.
- Grids and lists show **thumbnails only**; detail screens show the full image.
- Cache with `cached_network_image` (disk cache) so each image downloads once per device. This is what keeps bandwidth inside the 5 GB limit.
- No image → category icon placeholder. Replacing an image deletes the old files.

## 12. Bad internet behavior

Internet drops are normal in shops. Rules:
- **Reading:** show the last loaded product list from the local cache with a small offline banner.
- **Demo 1 and Demo 2:** selling needs internet. If the connection is down, the Confirm button shows a plain message ("No internet. Please try again when connected.") and nothing is saved.
- **Selling offline *(Release, Phase 8)*:** the sale is saved to a local queue (JSON file / small local store) with its `client_ref`, shown in "My sales" with a ⏳ *Waiting for internet* badge. A background retry (on connectivity change, app resume, and every 30 s with backoff) calls `record_sale`.
- **Business errors** (e.g. not enough stock) are NOT retried: the item moves to a "Needs fixing" state with the server's message, and the employee is told plainly.
- **Admin writes** (add/edit product, add stock, record udhaar payment) require internet; show a clear error instead of queueing.
- Never decrement stock locally for waiting sales; the server is the single source of truth.

