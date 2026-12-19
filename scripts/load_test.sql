-- ShopStock — load test data (2,000 products, 3 months of sales).
--
-- Run ONLY on a local or throwaway Supabase test project. Never run it on the
-- shop's live project: it inserts thousands of demo products and sales.
--
-- Usage (connection string with the postgres role):
--   psql "$TEST_DB_URL" -v ON_ERROR_STOP=1 -v load_test_ok=yes -f scripts/load_test.sql
--
-- You need an owner account first (run supabase/local_seed.sh locally or add
-- the owner in a test project). Then open the app on Android/Windows and check:
--   - Stock grid scrolling + search with 2,000 products
--   - Home tiles / Sales list with ~90 days of history
--   - Export CSV while the data is large

\set ON_ERROR_STOP on

\if :{?load_test_ok}
\else
  \echo 'Refusing to run. Pass -v load_test_ok=yes and use a THROWAWAY test project only.'
  SELECT 1 / 0;
\endif

begin;

do $$
declare
  v_admin        uuid;
  v_emp          uuid;
  v_cats         uuid[];
  v_pays         uuid[];
  v_credit       uuid;
  v_cash         uuid;
  v_product      uuid;
  v_pname        text;
  v_price        numeric;
  v_cost         numeric;
  v_sale         uuid;
  v_item         uuid;
  v_created      timestamptz;
  v_total        numeric;
  v_item_count   int;
  v_k            int;
  v_days         int := 90;
  v_per_day      int := 20;
  v_products     int := 2000;
  v_customers    int := 150;
  v_i            int;
  v_day          int;
  v_sale_no      int;
  v_cust         record;
begin
  select id into v_admin
    from profiles where role = 'admin' and active
    order by created_at limit 1;
  if v_admin is null then
    raise exception 'Create the owner account first (e.g. supabase/local_seed.sh locally).';
  end if;

  select id into v_emp
    from profiles where role = 'employee' and active
    order by created_at limit 1;

  select array_agg(id) into v_cats from categories where active;
  if v_cats is null or array_length(v_cats, 1) = 0 then
    raise exception 'No categories found.';
  end if;

  select array_agg(id), max(id) filter (where is_credit), max(id) filter (where not is_credit)
    into v_pays, v_credit, v_cash
    from payment_methods where active;
  v_pays := array_remove(v_pays, null);
  if array_length(v_pays, 1) is null then
    raise exception 'No payment methods found.';
  end if;

  -- Products -------------------------------------------------------------
  for v_i in 1..v_products loop
    insert into products (
      name, category_id, track_mode, brand, condition, sale_price, qty,
      low_stock_threshold, shelf_location, notes, created_by, created_at
    ) values (
      'Load test product #' || lpad(v_i::text, 4, '0') || ' ' ||
        (array['Battery','Panel','Charging port','Glass','Back cover',
               'Charger','Motherboard','Used phone'])[1 + (v_i % 8)],
      v_cats[1 + (v_i % array_length(v_cats, 1))],
      'quantity',
      'Brand ' || (1 + (v_i % 12)),
      (array['new','used','refurbished'])[1 + (v_i % 3)],
      round((500 + random() * 24500)::numeric, 0),
      floor(random() * 31)::int,
      2 + (v_i % 4),
      'Shelf ' || (1 + (v_i % 12)),
      'Load test data',
      v_admin,
      now() - interval '100 days'
    )
    returning id into v_product;

    insert into product_costs (product_id, cost_price)
    values (v_product, round((250 + random() * 18000)::numeric, 0));

    insert into stock_movements (
      product_id, delta, qty_after, reason, note, created_by, created_at
    )
    select v_product, qty, qty, 'initial', 'Load test data', v_admin,
           now() - interval '100 days'
      from products where id = v_product;
  end loop;

  -- Customers (some with opening balances) -------------------------------
  insert into customers (name, phone, opening_balance)
  select 'Load customer ' || lpad(g::text, 3, '0'),
         '0300' || lpad(g::text, 7, '0'),
         case when g % 5 = 0 then round((random() * 5000)::numeric, 0) else 0 end
    from generate_series(1, v_customers) g;

  -- Sales across the last 90 days ----------------------------------------
  for v_day in 0..(v_days - 1) loop
    for v_sale_no in 1..v_per_day loop
      v_created := now()
        - make_interval(days => v_day)
        - (random() * interval '1 day');

      insert into sales (
        client_ref, sold_by, payment_method_id, total, created_at
      ) values (
        gen_random_uuid(),
        case when v_emp is not null and random() < 0.7 then v_emp else v_admin end,
        v_pays[1 + floor(random() * array_length(v_pays, 1))::int],
        0,
        v_created
      )
      returning id into v_sale;

      v_total := 0;
      v_item_count := 1 + floor(random() * 3)::int;
      for v_k in 1..v_item_count loop
        select id, name, sale_price into v_product, v_pname, v_price
          from products
         offset floor(random() * v_products)::int
         limit 1;
        select cost_price into v_cost from product_costs where product_id = v_product;

        insert into sale_items (
          sale_id, product_id, product_name, qty, unit_price, list_price
        ) values (
          v_sale,
          v_product,
          v_pname,
          case when random() < 0.8 then 1 else 2 end,
          case when random() < 0.12
               then round((v_price * (0.85 + random() * 0.1))::numeric, 0)
               else v_price end,
          v_price
        )
        returning id into v_item;

        insert into sale_item_costs (sale_item_id, unit_cost)
        values (v_item, coalesce(v_cost, 0));

        v_total := v_total + (
          select qty * unit_price from sale_items where id = v_item
        );
      end loop;

      if v_credit is not null and random() < 0.15 then
        select id, name, phone into v_cust
          from customers offset floor(random() * v_customers)::int limit 1;
        update sales set
          total = v_total,
          on_credit = true,
          customer_id = v_cust.id,
          customer_name = v_cust.name,
          customer_phone = v_cust.phone,
          payment_method_id = v_credit
        where id = v_sale;
      else
        update sales set total = v_total where id = v_sale;
      end if;
    end loop;
  end loop;

  -- Some customer payments against udhaar --------------------------------
  if v_cash is not null then
    for v_i in 1..250 loop
      select id into v_cust
        from customers offset floor(random() * v_customers)::int limit 1;
      insert into customer_payments (
        client_ref, customer_id, amount, payment_method_id, received_by,
        created_at
      ) values (
        gen_random_uuid(),
        v_cust.id,
        round((300 + random() * 3000)::numeric, 0),
        v_cash,
        v_admin,
        now() - (random() * interval '90 days')
      );
    end loop;
  end if;

  raise notice 'Inserted % products, % sales over % days, % customers',
    v_products, v_days * v_per_day, v_days, v_customers;
end $$;

commit;

analyze;

\echo 'Load test data ready. Open the app on Android/Windows and check Stock, Sales, Udhaar and CSV export.'
