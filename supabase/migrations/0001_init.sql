-- ShopStock — initial schema (plan section 7)
-- Run order: 0001_init.sql, 0002_rls.sql, 0003_rpcs.sql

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
