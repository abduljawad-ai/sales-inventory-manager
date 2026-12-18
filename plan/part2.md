## 4. Tech stack

| Layer | Choice | Why |
|-------|--------|-----|
| App | **Flutter** (Dart), one codebase → Android + Windows | One project instead of two; stable Windows desktop support |
| State / routing | Riverpod + go_router | Simple, testable, well supported by AI coding agents |
| Backend | **Supabase free plan** (Postgres, Auth, Realtime, Storage, Edge Functions) | Realtime built in, relational data fits inventory, **no card needed** |
| Push | **Firebase Cloud Messaging (FCM)**, Spark plan | Free, no billing. Used ONLY for push — not for database or storage |
| Image storage | Supabase Storage (1 GB free) | Firebase Storage now needs the paid Blaze plan (card) — rejected |
| Distribution | Android APK (sideload), Windows installer (Inno Setup) | Free; no Play Store fee |
| CI / ops | GitHub (free): Actions for keep-alive, weekly backup, release builds | Free |

**Rejected alternatives (and why):** Firebase-only (Storage requires card/Blaze), self-hosted server (cost + maintenance for a non-technical client), Google Sheets/Airtable (no real-time push, poor images/UX), PWA-only (client explicitly wants Windows + Android apps).

## 5. Free-tier budget

Limits below were checked in Dec 2026 against Supabase's pricing page and Firebase's docs. **Re-verify at project start** — free tiers change.

| Resource | Free limit | Expected use | Notes |
|----------|-----------|--------------|-------|
| Postgres size | 500 MB | ~40 MB/year at 100 sales/day | Each sale ≈ 1.2 KB incl. items + movements. Udhaar adds very little |
| File storage | 1 GB | ~300 MB for 2,000 products | ~120 KB full image + ~15 KB thumbnail each |
| Bandwidth | 5 GB / month | < 2 GB | Thumbnails + local image cache are mandatory (section 11) |
| Realtime connections | 200 | ~6 devices | |
| Edge Function calls | 500k / month | < 2k | One per sale + one per low-stock event |
| Auth users | 50k MAU | 4–5 | |
| Inactivity | **Project pauses after 7 days idle** | Shop uses it daily | Keep-alive job covers long closures (section 16) |
| Backups | **None on free plan** | — | Weekly dump + CSV export (section 16) |
| FCM | Free | — | Needs Firebase project, no billing |

If the client ever outgrows this, the paid step is Supabase Pro ($25/month). Nothing in the design blocks that.

## 6. Architecture

```
 Android (Owner)     Android (Employee)     Windows PC (Owner/Employee)
        \                    |                     /
         \---- Flutter app, one codebase, role-based UI ----/
                             |  HTTPS + WebSocket
              ┌──────────────▼───────────────────┐
              │ Supabase (free)                  │
              │  Auth · Postgres + RLS · RPCs    │
              │  Realtime · Storage · Edge Fns   │
              └───────┬──────────────────┬───────┘
        DB webhook    │                  │ images
   (sales INSERT,     ▼                  ▼
    products UPDATE)  Edge Function      Storage bucket
                      `notify-admin`     `product-images`
                          │ FCM HTTP v1
                          ▼
                  Owner's Android phone(s)
```

**Golden rule:** the client apps can only READ business tables. Every write goes through a server-side function (RPC) that checks the role, keeps stock correct, and logs the change.

## 7. Data model (PostgreSQL)

Put this in `supabase/migrations/0001_init.sql`. (Udhaar tables come later in `0004_udhaar.sql`, section 7b.)

```sql
create extension if not exists pgcrypto;

create type user_role as enum ('admin', 'employee');
create type track_mode as enum ('quantity', 'unit');   -- parts = quantity, single phone = unit
create type movement_reason as enum ('initial','restock','sale','sale_void','adjustment','damage');

-- People -------------------------------------------------------------
create table profiles (
  id          uuid primary key references auth.users(id) on delete cascade,
  full_name   text not null,
  role        user_role not null default 'employee',
  active      boolean not null default true,
  created_at  timestamptz not null default now()
);

-- Reference data -----------------------------------------------------
create table categories (
  id          uuid primary key default gen_random_uuid(),
  name        text not null unique,
  sort_order  int  not null default 0,
  active      boolean not null default true
);

create table payment_methods (
  id          uuid primary key default gen_random_uuid(),
  name        text not null unique,
  sort_order  int  not null default 0,
  active      boolean not null default true
);

create table shop_settings (
  id                  int primary key default 1 check (id = 1),   -- single row
  shop_name           text not null default 'My Shop',
  currency_symbol     text not null default 'Rs',
  timezone            text not null default 'Asia/Karachi',
  latest_version      text,           -- for in-app update check
  min_version         text,           -- force-update floor
  android_url         text,
  windows_url         text
);
insert into shop_settings default values;

-- Products -----------------------------------------------------------
create table products (
  id                  uuid primary key default gen_random_uuid(),
  name                text not null,
  category_id         uuid references categories(id),
  track_mode          track_mode not null default 'quantity',
  brand               text,
  compatible_models   text,                      -- free text: "Samsung A12, A02s"
  condition           text not null default 'new'
                        check (condition in ('new','used','refurbished')),
  imei                text unique,               -- only for single phones
  sale_price          numeric(12,2) not null default 0 check (sale_price >= 0),
  qty                 integer not null default 0 check (qty >= 0),
  low_stock_threshold integer not null default 2 check (low_stock_threshold >= 0),
  constraint unit_phone_one_piece check (track_mode <> 'unit' or qty <= 1),
  shelf_location      text,
  image_path          text,                      -- storage path, full image
  thumb_path          text,                      -- storage path, thumbnail
  notes               text,
  active              boolean not null default true,
  created_by          uuid references profiles(id),
  created_at          timestamptz not null default now(),
  updated_at          timestamptz not null default now()
);
create index products_category_idx on products (category_id) where active;

-- Keep updated_at current on every write, whichever code path does it
create or replace function touch_products_updated_at() returns trigger
language plpgsql as $$
begin
  new.updated_at := now();
  return new;
end $$;
create trigger products_set_updated_at
  before update on products
  for each row execute function touch_products_updated_at();

-- Admin-only (employees must never see cost)
create table product_costs (
  product_id  uuid primary key references products(id) on delete cascade,
  cost_price  numeric(12,2) not null default 0 check (cost_price >= 0)
);

-- Audit trail of every quantity change
create table stock_movements (
  id          bigint generated always as identity primary key,
  product_id  uuid not null references products(id),
  delta       integer not null,
  qty_after   integer not null,
  reason      movement_reason not null,
  sale_id     uuid,
  note        text,
  created_by  uuid references profiles(id),
  created_at  timestamptz not null default now()
);
create index stock_movements_product_idx on stock_movements (product_id, created_at desc);

-- Sales --------------------------------------------------------------
create table sales (
  id                 uuid primary key default gen_random_uuid(),
  client_ref         uuid not null unique,          -- idempotency key made on the device
  sold_by            uuid not null references profiles(id),
  customer_name      text,                          -- optional
  customer_phone     text,                          -- optional
  payment_method_id  uuid not null references payment_methods(id),
  total              numeric(12,2) not null,
  note               text,
  voided             boolean not null default false,
  voided_by          uuid references profiles(id),
  voided_at          timestamptz,
  void_reason        text,
  created_at         timestamptz not null default now()
);
create index sales_created_idx on sales (created_at desc);
create index sales_sold_by_idx on sales (sold_by, created_at desc);

create table sale_items (
  id            uuid primary key default gen_random_uuid(),
  sale_id       uuid not null references sales(id) on delete cascade,
  product_id    uuid not null references products(id),
  product_name  text not null,                      -- snapshot at time of sale
  qty           integer not null check (qty > 0),
  unit_price    numeric(12,2) not null check (unit_price >= 0),
  list_price    numeric(12,2) not null              -- product's price at that moment, to flag discounts
);

create table sale_item_costs (                      -- admin-only profit data
  sale_item_id  uuid primary key references sale_items(id) on delete cascade,
  unit_cost     numeric(12,2) not null default 0
);

-- Push tokens (Android only) -----------------------------------------
create table device_tokens (
  token       text primary key,
  user_id     uuid not null references profiles(id) on delete cascade,
  platform    text not null default 'android',
  updated_at  timestamptz not null default now()
);

-- Seed ---------------------------------------------------------------
insert into categories (name, sort_order) values
  ('Used Phones',1),('Motherboards',2),('Charging Jacks / Ports',3),('Batteries',4),
  ('Panels / Displays',5),('Glass',6),('Back Covers / Frames',7),('Chargers & Cables',8),('Other',99);
insert into payment_methods (name, sort_order) values
  ('Cash',1),('JazzCash',2),('Easypaisa',3),('Bank Transfer',4);
```

> Edit the seed lists to match what the client actually sells and uses. Both are editable later from Settings.
> **Changed in v1.1:** the "Credit (pay later)" payment method is no longer seeded here. It is added by the udhaar migration (7b), so employees can't pick it before the ledger exists.
> **Enforced by the schema:** `unit_phone_one_piece` stops a phone tracked as one unit from ever holding more than 1 in stock; `products_set_updated_at` keeps `updated_at` honest no matter which write path touched the row.

### 7b. Udhaar (customer credit) — `supabase/migrations/0004_udhaar.sql` *(Demo 2)*

How it works: a sale paid with the credit method belongs to a customer (matched by phone). The customer's balance is **credit sales not cancelled, minus payments received**. Cancelling a credit sale lowers the balance automatically.

```sql
create table customers (
  id          uuid primary key default gen_random_uuid(),
  name        text not null,
  phone       text unique,                 -- customers are matched by phone number
  created_at  timestamptz not null default now()
);

alter table payment_methods add column is_credit boolean not null default false;
insert into payment_methods (name, sort_order, is_credit) values ('Udhaar (pay later)', 5, true);

alter table sales add column customer_id uuid references customers(id);
alter table sales add column on_credit   boolean not null default false;   -- set by record_sale
create index sales_customer_idx on sales (customer_id) where customer_id is not null;

create table customer_payments (
  id                 uuid primary key default gen_random_uuid(),
  client_ref         uuid not null unique,                 -- safe retries
  customer_id        uuid not null references customers(id),
  amount             numeric(12,2) not null check (amount > 0),
  payment_method_id  uuid not null references payment_methods(id),
  note               text,
  received_by        uuid not null references profiles(id),
  created_at         timestamptz not null default now()
);
create index customer_payments_customer_idx on customer_payments (customer_id, created_at desc);

create view customer_balances with (security_invoker = true) as
select c.id as customer_id, c.name, c.phone,
       coalesce((select sum(s.total) from sales s
                  where s.customer_id = c.id and s.on_credit and not s.voided), 0)
     - coalesce((select sum(p.amount) from customer_payments p
                  where p.customer_id = c.id), 0) as balance
from customers c;

alter table customers         enable row level security;
alter table customer_payments enable row level security;
create policy customers_read on customers         for select using (is_admin());
create policy cpay_read      on customer_payments for select using (is_admin());
-- No write policies: writes happen only through RPCs (section 9).

-- Realtime: the admin's customer list and balances update in place
alter publication supabase_realtime add table customers, customer_payments;

-- Grants: reads only (RLS above limits them to the admin)
revoke all on customers, customer_payments, customer_balances from anon, authenticated;
grant select on customers, customer_payments, customer_balances to authenticated;
```

The `customer_balances` view is not a subscribable table: the app subscribes to `sales`, `customers` and `customer_payments` and refetches the view on any change. Payments recorded by the admin, new credit sales and voids therefore move the balance live on every admin device (this is what makes Phase 6's "balance drops live on Windows" check work).

