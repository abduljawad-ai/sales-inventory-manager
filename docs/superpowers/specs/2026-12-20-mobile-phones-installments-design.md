# Mobile Phones, Buy/Sell History & Installments — Design

Date: 2026-12-20
Status: Implemented and owner-approved for publishing (2026-12-21).
Scope: Local work; do not modify `ui design/uiv2/`.

## 1. Intent and why

Half of the shop's business is spare parts and accessories (the existing
Inventory). The other half is **used mobile phones: buying them from people,
selling them (cash or on monthly installments), taking them back in buy-back,
and knowing each individual phone's full life history by IMEI.** The current
app treats phones only as one-off "unit" products inside Inventory, has a
single IMEI field, has no dedicated Phones area, no Buy-phone flow, no CNIC
identity, and hides installments behind an "EMI" switch on Udhaar sales.

This design adds a first-class **Phones** section and a first-class
**Installment** payment option, while keeping Udhaar (plain pay-later) and all
existing parts/inventory/sales/report behaviour intact.

The app must also keep working through normal shop internet drops: after the
first online sign-in, both admin and employee devices open and browse the
core screens from saved data, take sales (including admin Installments) and
record customer payments offline with a clear **Pending** tag, and sync
automatically when internet returns.

Three phases, shipped and verified one at a time:

- **Phase 1 — Phones, Buy phone, IMEI history, Customers identity/history,
  visibility toggles, new 10-item sidebar.**
- **Phase 2 — Installment payment method, checkout month-by-month builder with
  automatic rebalancing, Installments section and plan management.**
- **Phase 3 — Offline-first reads, offline sales/payment queue with Pending /
  Needs fixing states, and clear online-only guards for setup edits.**

## 2. Goals

- Dedicated sidebar sections, in this order:
  **Dashboard · Sales · Inventory · Phones · Installments · Udhar · Customers ·
  Reports · More · Settings** (10 items).
  - **More** contains Employees (team), Account (password/sign out), Export.
  - Old "7th item switches between More and Settings" hack and the special
    `_goTo` target are removed.
- **Phones** lists available phones by default; a "Show sold phones" toggle
  reveals sold ones (like "show hidden files"). Each phone opens a complete
  IMEI-keyed history report across every buy/sell/buy-back cycle.
- **Buy phone** (buy from a customer) and **Add phone** (already-owned stock)
  flows. Phone needs name/model and IMEI 1 + IMEI 2 with **at least one**
  required; the same physical phone (same IMEI) keeps **one** record and one
  running history even after being bought back and resold repeatedly.
- **Inventory** keeps listing all products including phones (the Used Phones
  category chip stays), hides out-of-stock/sold products by default, and has
  a "Show all" toggle to reveal them. Inventory's Add stock keeps its "one
  phone" option and shares the same Name + IMEI 1 + IMEI 2 fields and rules
  with Phones → Add phone; editing a phone from Inventory uses that same
  phone form, so there is no second path that bypasses phone validation.
  Employee Stock Lookup hides out-of-stock by default with the same toggle.
  New Sale picker only offers products in stock.
- **Dashboard and Reports keep one combined credit figure** (plain Udhaar +
  Installment outstanding / collections) as today; only the dedicated Udhaar
  and Installments pages split them apart.
- **Customers**: CNIC and mobile are both searchable identity fields; CNIC is
  normalized and unique when filled. Customer profile shows phones bought from
  them, phones sold to them, and all installment plans/sales/payments.
- **Payment options at sale time**:
  - Normal methods (Cash, Bank Transfer, Easypaisa, JazzCash, admin-added) =
    ordinary sale, no advance/months.
  - **Udhaar (pay later)** = existing plain credit: due/reminder date and
    reminder nudges, no months/plan.
  - **Installment** = separate new payment method (admin only): customer with
    name + CNIC required, advance amount + how the advance was paid, number of
    months, first due date, live auto-calculated month-by-month schedule.
    Editing one month rebalances the other unpaid months automatically so the
    schedule total always equals total − advance. Works for any bill (phone +
    accessories, several items).
- **Installments** section: all installment plans with outstanding amount, next
  due, overdue, and a plan page with month list, edit month/date, push dates,
  record payment, and payment history.
- **Udhaar** stays its own section for plain pay-later only (no month plans).
- Employees: can sell phones for cash and see in-stock phones/stock without
  cost. Employees **never** see cost/profit, purchase history, CNIC, customer
  balances, Udhaar/Installment plans, and cannot sell on Installment.
- **Offline flow (both admin and employees)**:
  - First sign-in (or sign-in after an explicit sign-out) needs internet.
    After that, the app opens and browses core screens offline from data saved
    on the device (even after a cold start), with a banner saying offline and
    the saved time; it refreshes automatically when internet returns.
  - **All sales** (employee cash/Udhaar; admin cash/Udhaar/Installment with
    the month schedule computed on the device) and **Record payment** save
    immediately as **Pending**, show a Pending pill/indicator, and replay
    automatically when online. A server refusal becomes **Needs fixing** with
    a plain-English reason (Retry / Remove), never silently lost.
  - **Online-only setup edits** (Buy phone / Add phone / edit phone, customer
    add/edit/delete, editing installment months/dates or pushing dates, void
    sale, settings/team/password/export) show a clear "Needs internet for
    this" message instead of pretending to save.

## 3. Non-goals / anti-goals

- No separate "phones" tables or parallel sales/stock system (see Approaches).
- No employee access to Installment option, plan data, costs, CNIC, history.
- No interest/markup/late fees calculation in installment plans.
- No automatic scheduled push notifications for installments (existing manual
  reminder dates on Udhaar stay as they are; overdue state is shown in UI).
- No multi-quantity IMEI inventory (one phone = one record, qty 0 or 1).
- No offline editing of setup data or installments plans/dates in this scope;
  no automatic merge of conflicting multi-device edits. Offline sales do not
  reserve stock until sync; the server remains the source of truth and a
  lost race lands in Needs fixing with a clear stock reason.
- No encrypted local database and no new paid service: offline cache uses
  app-private local storage (SharedPreferences JSON); admin-device access is
  assumed to be the owner's device. Cache is cleared on sign-out.
- No changes to `ui design/uiv2/`, no web/iOS/store targets, no GitHub push, no
  paid services (running cost stays $0).
- No redesign of unrelated screens beyond what this document lists.

## 4. Constraints (non-negotiable project rules)

- Client **never writes** stock/sales/customer/payment/installment tables
  directly; all writes go through RPCs. Reads stay as RLS-protected selects
  (existing pattern) plus RPCs where needed.
- Every schema/RPC change is a **new numbered migration**
  (`supabase/migrations/0014_...sql`, `0015_...sql`); never edit applied
  migrations. Every migration ships with a SQL test in `supabase/tests/` and is
  run with `supabase/tests/run.sh`.
- Security: employees must never see cost, profit, stock movements, customer
  balances, history, CNIC, address, email, notes, EMI/installment plans.
  Offline cache stores only rows the signed-in user's own RLS-protected
  queries returned; it is namespaced per user, cleared on sign-out/account
  change, and never used to bypass a role check. Pending writes still go
  through the same RPCs and server authorization on replay.
- All user-visible text via `app/lib/l10n/app_en.arb` + `flutter gen-l10n`
  (simple everyday English).
- Platform code guarded (`Platform.isAndroid` / `Platform.isWindows`); web is
  the local verification harness only.
- No secrets in code. Web preview build uses cloud `--dart-define` URL/anon key.
- Local build/test verification only; nothing pushed to GitHub.

## 5. Decisions already made with the owner

- Phones stay inside the existing `products` records (`track_mode = 'unit'`,
  unique IMEI, `phone_purchases` events). No separate module.
- Sidebar order and role placement as in Goals; Settings is the 10th item.
- Inventory and Phones hide sold/out-of-stock by default, with "Show all" /
  "Show sold phones" toggle. Sold phones remain searchable/reportable when the
  toggle is on and come back into stock on buy-back.
- Udhaar = pay later (no months, reminder date). Installment = separate payment
  method option with month plan. Normal payment methods = plain sale.
- Installment covers the whole bill, not only phones.
- CNIC is required (with name) for every Installment customer.
- Buy phone/Add phone/Installment/history/cost are admin only. Employees can
  sell for cash and view in-stock phones without cost. Employees can still use
  Udhaar (existing behaviour) and normal methods, never Installment.
- Buy phone captures seller (existing customer or name + mobile/CNIC), phone
  identity, buying price, and (for an IMEI seen before) appends to the same
  phone record and history.
- Customer identity: searchable by CNIC or mobile; CNIC unique when filled.
  Legacy CNIC cleanup in migration: normalize all non-empty CNICs; if two or
  more customers collide, the oldest record keeps the CNIC and newer
  duplicates have their CNIC cleared (nothing else deleted, admin can fix).
- Buy phone seller matching: picked existing customer links directly. For a
  new seller, normalized CNIC match reuses that customer; else if normalized
  mobile matches exactly one customer, reuse them; if mobile matches several
  or CNIC/mobile point to different customers, stop and ask the admin to pick
  the existing customer (never guess or create a duplicate).
- Editing one month in a plan rebalances all other unpaid months (algorithm in
  section 9.2), and this is possible both in the checkout preview and later on
  the saved plan.
- Dashboard and Reports remain combined-credit (Udhaar + Installments); only
  Udhaar and Installments pages show separate totals/sections.
- Phones stay in the Inventory list and Inventory's one-phone Add stock option
  remains, sharing the same phone fields/validation as Phones → Add phone.
- Offline flow locked as in section 2 Goals and detailed in section 10:
  first login online; offline browse after that; all sales and Record payment
  queued as Pending with auto-sync; setup edits online-only with a clear
  message. Old queued Udhaar+EMI sales from the pre-Phase-2 app replay as
  Installment sales (equal split when no schedule; if customer lacks CNIC the
  entry becomes Needs fixing with the plain reason).

## 6. Current state (what exists today)

- **DB (`supabase/migrations/0001`–`0013`, applied to cloud)**
  - `products`: name, category_id, `track_mode` (`quantity`/`unit`), brand,
    compatible_models, condition, `imei` (single, normalized unique index),
    sale_price, qty (unit <= 1), low_stock_threshold, shelf, image/thumb, notes,
    active. `product_costs` (admin-only cost), `stock_movements` (admin-only).
  - `phone_purchases` (0009): product_id, seller_customer_id, seller_name,
    purchase_price, purchase_kind (`initial`/`buyback`/`old_stock`),
    purchased_at, note, created_by. RLS admin-only read.
  - `lookup_phone_by_imei` (RPC, admin) by single IMEI.
  - `save_product` (RPC, admin) creates/updates product; unit phones require
    IMEI, normalize it, record cost + initial stock movement + `phone_purchases`.
  - `buyback_phone` (RPC, admin) re-activates a sold phone record (qty 0 → 1)
    with new cost, movement and `buyback` purchase event.
  - `customers` (0004/0008): name, phone (not unique, optional), cnic (plain,
    not normalized/unique), address, email, notes, opening_balance + audit.
    Admin CRUD RPCs: `admin_create_customer`, `admin_update_customer`,
    `admin_delete_customer`; employee-safe `customer_picker()` (id, name, phone).
  - `customer_balances` view: opening + sum(on_credit sale total − down_payment)
    − payments; plus `next_reminder_date`.
  - `payment_methods`: name, sort_order, active, `is_credit` (seeded "Udhaar
    (pay later)", is_credit true). Settings screen lets admin add/rename/
    toggle/delete non-credit methods; credit method is locked.
  - Installment tables (0011): `installment_plans` (sale_id unique, customer_id,
    total_price, down_payment, down_payment_method_id, financed_amount,
    months, first_due_date, status active/cancelled), `installments` (plan_id,
    seq, due_date, amount, paid_amount, paid_date), `installment_payments`
    (installment_id, payment_id, amount, paid_date). RLS admin-only read.
  - `record_sale` v5: accepts down payment, down method, emi_months,
    emi_first_due; only for is_credit methods; equal split (rounded monthly,
    last month remainder); creates plan + installments.
  - `record_customer_payment`: records payment and auto-allocates to oldest
    unpaid installments first.
  - `edit_installment`: edits due date / amount of unpaid installment; amount
    change adjusts only the last unpaid installment (old rule; to be replaced).
  - `shift_installment_dates`, `void_sale` (blocks void when down payment or
    paid installments exist), `dashboard_summary`, `top_buyers`, `0012`
    realtime on `installment_plans`/`installments`.
- **App**
  - Admin shell: 7 destinations (Dashboard, Sales, Inventory, Udhaar, Employees,
    Reports, More↔Settings hack). Employee shell: 5 (My Shift, New Sale, Stock
    Lookup, My Sales, Udhar Lookup).
  - `checkout_sheet.dart`: admin payment method pills; Udhaar requires saved
    customer; admin "Sale options" panel has reminder date/note and an "EMI
    setup" toggle (`_emiEnabled`) with down payment, months, first due; calls
    `record_sale` via `sales_providers.dart` (and offline queue). Existing
    offline queue (`offline_sale_queue.dart`) only queues sales for the
    signed-in user under `queued_sales_v1_<userId>`; there is no read cache,
    no queued payments, and cold-start offline profile restore currently falls
    back to the sign-in screen.
  - Inventory (`stock_screen.dart`) shows all products incl. out-of-stock, with
    KPIs/filter pills; `product_form_screen.dart` for add/edit; phone history
    search + timeline (`phone_history_screen.dart`, `phone_providers.dart`,
    admin-only, reachable via More → Phones); `buyback_dialog.dart` for
    previously-sold phones.
  - Customers (`customers_screen.dart`, `customer_profile_screen.dart`,
    `customer_form_dialog.dart`), Udhaar (`udhaar_screen.dart`,
    `udhaar_customer_screen.dart` with `_EmiPlanCard` and edit-month dialog),
    Reports, More, Settings.
  - v2 UI kit: `shared/widgets/v2_ui.dart`, theme tokens `core/theme.dart`;
    screen zoom in `main.dart` (login 0.85, desktop 1.2, mobile 1.0).
  - Tests: 101 Flutter tests passing; SQL tests 01–10; analyze clean.

## 7. Approaches considered

- **A. Extend existing records (chosen).** Phones remain `products` (unit) with
  `imei` + new `imei2`, purchase events in `phone_purchases`; new Phones UI and
  Buy-phone RPC build on `save_product`/`buyback_phone` logic; Installment is a
  new `payment_methods` flag (`is_installment`) backed by the existing
  installment-plan tables. Trades off: products table carries two kinds of
  stock (already true today); gains: one stock/sale/report pipeline, existing
  history and buy-back data keep working, smallest risk.
- **B. Separate phone tables and sales flow (rejected).** Clean separation on
  paper, but duplicates stock/sale/report/void logic, requires migrating
  existing phone records and history, and phones would not appear in Dashboard,
  Sales activity or Reports without extra wiring everywhere.

Delivery in three phases (Phase 1: section/data/identity/nav; Phase 2:
installments; Phase 3: offline-first browsing/outbox) — each phase ends with
analyze/tests/SQL tests + web preview verification before starting the next.

## 8. Phase 1 — Phones, Buy phone, history, customers, toggles, navigation

### 8.1 Migration `0014_phones_buy_and_cnic.sql`

1. **Helpers**
   - `normalize_cnic(text) returns text` immutable: strip spaces and `-`,
     uppercase (same style as `normalize_phone_id`).
2. **Second IMEI on products**
   - `alter table products add column imei2 text;`
   - Normalized unique partial index on `imei2` (`normalize_phone_id(imei2)`
     where non-empty).
   - Replace the unit-IMEI check constraint: for `track_mode = 'unit'`, at
     least one of `imei` / `imei2` must be non-blank (keep NOT VALID only if
     legacy rows fail; otherwise validate).
   - Cross-column identity rule enforced in every write path (`save_product`,
     `buy_phone`, `buyback_phone`): the normalized IMEI1 and IMEI2 values of a
     phone must be non-empty, distinct from each other when both present, and
     not used as IMEI1 **or** IMEI2 by any other product. Friendly errors.
   - `lookup_phone_by_imei` v2: match either column, return existing payload +
     `imei2`.
3. **`save_product` v3 (admin RPC, used by Add phone / product edit)**
   - Accepts `imei2` in `p_fields`; applies the rules above; unit phone without
     either IMEI rejected ("Please enter IMEI 1 or IMEI 2.").
   - Existing behaviour otherwise unchanged (cost, stock movement, first
     `phone_purchases` event with kind `old_stock` when no seller, `initial`
     when seller given). Record `seller_name` snapshot when seller present.
   - `buyback_phone` v3: same, keep IMEIs immutable (reject attempts to change
     either), update `imei2` only if previously empty; rest unchanged.
4. **Buy phone RPC (new, admin-only)**
   ```sql
   buy_phone(
     p_phone   jsonb,              -- name, category_id, brand, compatible_models,
                                   -- condition, sale_price, shelf_location,
                                   -- image_path, thumb_path, notes, low_stock_threshold
     p_imei1   text,
     p_imei2   text,
     p_cost    numeric,
     p_seller_customer_id uuid default null,
     p_seller  jsonb default null, -- {name, phone, cnic} when not picking existing
     p_note    text default null
   ) returns jsonb                 -- {product_id, customer_id, reused: bool, purchase_kind}
   ```
   - Validate name, condition, sale_price >= 0, cost >= 0, at least one IMEI,
     cross-identity uniqueness.
   - Seller resolution: existing customer id, or resolve from `p_seller`
     (name required; at least one of mobile/CNIC required). Normalized CNIC
     match reuses that customer. With no CNIC match, normalized mobile matching
     exactly one customer reuses that customer; mobile matching several
     customers, or CNIC and mobile pointing to different customers, raises a
     plain message asking the admin to pick the existing customer instead of
     guessing. Otherwise create a customer; duplicate CNIC handling same as
     customer RPCs. Store `seller_name` on the purchase event.
   - If an IMEI matches an existing unit product:
     - qty >= 1 → error ("This phone is already in stock.").
     - qty = 0 (sold before) → **reuse the same product row**: fill missing
       IMEI2 if previously only one IMEI, update editable details/prices from
       `p_phone`, set qty = 1, active = true, update `product_costs`, insert
       `restock` stock movement ("Bought from customer"), insert `phone_purchases`
       kind `buyback` with seller + cost + note. Return `reused: true`.
     - track_mode != unit → error.
   - Otherwise create a new unit product (qty 1), cost row, `initial` stock
     movement, `phone_purchases` kind `initial` with seller. `reused: false`.
   - All admin checks (`is_admin()`), security definer, no direct client writes.
5. **Customers CNIC**
   - Normalize existing non-empty `cnic` values with `normalize_cnic`, then
     clear normalized duplicates on newer records (oldest by `created_at`,
     tie-break `id` keeps the value; nothing else deleted or merged).
   - Normalized unique partial index on `normalize_cnic(cnic)` where non-empty.
   - `admin_create_customer` / `admin_update_customer` v2: reject duplicate
     CNIC with friendly message; trim inputs; unchanged otherwise.
6. **Products visibility** needs no schema change (client-side filtering of
   `qty > 0` for available views; `qty = 0` shown only with toggle).

### 8.2 Data models / providers (Flutter)

- `Product`: add `imei2`; `ProductDraft`/form models add `imei2`.
- `PhoneHistoryProvider` (exists) extended:
  - product row (+ cost), `phone_purchases` with seller customer (name, phone,
    cnic), `sale_items` + `sales` + `sale_item_costs` + buyer customer +
    payment method (name, `is_credit`, `is_installment` once Phase 2 lands) +
    `installment_plans` with `installments` (embed via FK `sale_id`).
  - Build a cycle-based report: for each purchase event (kind, date, cost,
    seller), the following sale event(s) for that product (date, price, buyer,
    payment method, voided flag + reason, profit, plan summary if any). Sorted
    newest first for display, totals computed (times bought/sold, total cost,
    total sold, total profit, currently in stock/sold).
- `phoneLookupProvider` (calls `lookup_phone_by_imei`) for Buy phone screen and
  phone search.
- Admin customers provider: client-side search includes normalized CNIC and
  phone (digits) besides name. Employee `customer_picker` stays id/name/phone
  only.

### 8.3 Routes & navigation

- Admin shell (`router.dart` + `app_shell.dart`) becomes 10 fixed branches:
  1. `/home` Dashboard
  2. `/sales` (subroutes `new`, `:id`)
  3. `/stock` (subroutes `new`, `product/:id`, `product/:id/edit`)
  4. `/phones` (subroutes `add`, `buy`, `:productId`, `:productId/edit`)
  5. `/installments` (Phase 1: active plans list using existing data;
     Phase 2 adds `:planId`)
  6. `/udhaar` (subroutes `:id`)
  7. `/customers` (subroute `:id` profile)
  8. `/reports`
  9. `/more` (subroutes `team`, `export`; tiles: Employees, Account, Export)
  10. `/settings`
  - Remove the 7th-item More/Settings swap in router and `app_shell.dart`
    (`_goTo` special target; length==7 check). Destination index maps directly
    to branch index. Old paths `/more/customers`, `/more/phones` redirect to
    the new routes; `/more/team` stays reachable from More.
  - Admin area guard must include the new `/phones`, `/installments`,
    `/customers` routes so employees are redirected to `/sell`.
- Employee shell unchanged (5 branches: `/sell`, `/new-sale`, `/stock-lookup`,
  `/my-sales`, `/udhar-lookup`). Employees "see phones in stock" through Stock
  Lookup (in-stock only, no cost, no history).
- Navigation labels via ARB: `navPhones` ("Phones"), `navInstallments`
  ("Installments"), `navCustomers` ("Customers"); More tiles keep Employee/team
  entries.

### 8.4 Screens

**Phones page (`/phones`, admin)**
- v2 header: title "Phones", subtitle e.g. "Used phones in stock and sold",
  actions: "Add phone" (secondary) and "Buy phone" (primary blue).
- KPI cards (admin): Phones in stock, Stock value (cost), Sold phones (count),
  maybe sale value — keep v2 card style.
- Toolbar: search by name / model / either IMEI (normalized); filter chips
  (All, In stock, Sold) plus the **"Show sold phones"** toggle (off by default:
  list shows only qty > 0; toggle on reveals qty = 0/sold). Sold pills/badges
  on rows when visible.
- Table/list rows: photo/placeholder, phone name, model/brand, IMEI 1 · IMEI 2,
  condition, selling price, status badge, action "Open"/"History" → phone
  history; edit action. Mobile: cards.
- Tapping a phone opens `/phones/:productId` (history report).

**Add phone (`/phones/add`) / Edit phone (`/phones/:productId/edit`)**
- Admin form in v2 style: Name/model* ("e.g. Samsung Galaxy A12 64GB"), IMEI 1,
  IMEI 2 (helper: "At least one IMEI is required"), condition chips
  (Used/New/Refurbished, default Used), buying price (cost), selling price,
  optional brand/shelf/notes/photo (existing image storage), low stock
  threshold hidden/default. Category auto-set to "Used Phones" if that category
  exists.
- Client validation mirrors server (at least one IMEI, numbers >= 0). Save via
  `save_product`; edit keeps `track_mode = unit`.

**Buy phone (`/phones/buy`, admin)**
- Sections: Seller, Phone, Price.
- Seller: toggle "Existing customer" (search picker by name/phone/CNIC via
  admin picker) vs "New seller": Name*, Mobile, CNIC (at least one of Mobile /
  CNIC required; CNIC uniqueness validated).
- Phone lookup: entering IMEI 1 or IMEI 2 and leaving the field checks
  `lookup_phone_by_imei`.
  - Found in stock → red banner "This phone is already in stock." with link to
    its history; save blocked.
  - Found sold → info banner "This phone was here before — this purchase will
    be added to its history." with link to history; phone fields prefilled
    from existing record (editable name/details/sale price; identity IMEIs not
    changeable, missing IMEI2 may be filled).
  - Not found → fresh phone fields.
- Fields: Name/model*, IMEI 1, IMEI 2 (at least one), condition, Selling price,
  Buying price* (paid to seller), optional photo/notes.
- Save calls `buy_phone`; on success open the phone's history (with a back
  path to Phones; mobile returns to Phones with the new history pushed).
- Editing the seller customer later (e.g. CNIC) uses existing customer dialog.

**Phone history report (`/phones/:productId`, admin)**
- Header: phone name, IMEI 1 / IMEI 2 chips, condition, status badge (In stock
  / Sold), buying price, selling price, Edit button.
- Summary cards: times bought, times sold, total bought, total sold, total
  profit, current status.
- Timeline (cycles) newest first:
  - Purchase event: "Bought from <seller name>" (or "Added stock"), date, price,
    kind label (Bought from customer / Added stock / Buy-back / Old stock),
    seller contact link → customer profile (if linked), note.
  - Sale event: "Sold to <buyer name / Walk-in>", date, price, profit, payment
    method, voided badge + reason if voided, link to sale detail and buyer
    profile. If the sale has an installment plan: advance, financed, months,
    paid/remaining, status, expandable month list (due date, amount, paid,
    status). If Udhaar: reminder/due date note.
- All admin-only (cost/profit/CNIC/buyer data), RLS already restricts
  `phone_purchases`, `product_costs`, `sales`, `installment_plans`.

**Inventory defaults (`stock_screen.dart`)**
- Phones remain listed in Inventory alongside parts/accessories (the Used
  Phones category chip stays); the Phones section is a dedicated phone-focused
  view over the same product rows, not a separate stock pool.
- Default list filters to `qty > 0` (available) in "All items" and other
  category/filter pills. Add a v2 toggle "Show all" (off by default) beside
  filters/search; when on, shows out-of-stock rows with an "Out of stock"
  badge. KPI cards/Out-of-stock counts stay correct (they count all products).
  Low-stock filter respects the toggle. Restocking/editing an out-of-stock
  product is done with toggle on.
- Add stock keeps the "one phone" option. It shares the same phone fields
  widget and validation as Phones → Add phone (Name + IMEI 1/IMEI 2, at least
  one required, unique identity rules) and saves through `save_product`; when
  editing a `unit` phone from Inventory, open the same shared phone form as
  `/phones/:id/edit` so there is no second bypass path.

**Employee Stock Lookup (`stock_lookup_screen.dart`)**
- Hide `qty = 0` by default with a "Show out of stock" toggle; select fields
  include `imei2`; no cost, notes or history. New Sale product picker excludes
  `qty = 0` products (both admin and employee).

**Customers (`/customers`, `/customers/:id`)**
- List: search matches name, phone, or CNIC (normalized, e.g. "35202..." finds
  "35202-1234567-1"). Shows balance etc. as today.
- Add/Edit dialog: CNIC field validated (normalized uniqueness from server);
  phone optional as today.
- Profile additions: "Phones" section — **Bought from this customer**
  (`phone_purchases.seller_customer_id`, admin only): phone name + IMEI, date,
  buying price, link to phone history; **Sold to this customer**: sales
  containing unit phones (`sale_items` joined products unit), phone name +
  IMEI, date, price, payment method/plan, links to sale/phone history. Keep
  existing sales/payments/plans sections; show plain Udhaar and installment
  plans clearly.
- Admin checkout customer picker searches name/phone/CNIC too.

**Sale detail (`sale_detail_screen.dart`)**
- Show phone IMEI(s) where relevant; for installment sales show plan summary
  (advance, months, remaining) and link to installments once Phase 2 lands.

### 8.5 Phase 1 l10n

New ARB keys for: nav (Phones, Installments, Customers), Phones page (title,
subtitle, actions, KPIs, search hint, toggle, statuses, empty states), phone
form (name, imei1, imei2, helper, condition, prices, errors), Buy phone (seller
sections, lookup banners, buttons, success), phone history report labels, show
out-of-stock toggle, customer CNIC errors, "Phones" section labels on profile,
sidebar More items. Run `flutter gen-l10n`.

### 8.6 Phase 1 tests

- SQL (`supabase/tests/11_v2_phones_cnic_test.sql`):
  - imei2 save + at least one IMEI rule + duplicate across imei/imei2 columns
    rejected; lookup by IMEI2 works.
  - `buy_phone`: new phone creates seller customer + product + cost + purchase
    event; second buy of sold phone reuses same product id, appends buyback
    purchase, keeps history; buying an in-stock phone rejected; new seller vs
    existing seller; missing mobile+CNIC rejected; duplicate CNIC rejected.
  - CNIC normalization + uniqueness on create/update; employee RLS checks
    (cannot see phone_purchases/costs/customers; cannot call buy_phone /
    save_product; `customer_picker` exposes only id/name/phone).
  - `buyback_phone` identity immutability; `lookup_phone_by_imei` admin only.
- Flutter tests:
  - Phone form validation (needs IMEI1 or IMEI2, both allowed, duplicates
    blocked by server error path); Inventory's one-phone Add stock uses the
    same fields/validation and Inventory still lists phones.
  - Phones list hides sold by default and reveals with toggle; Inventory same
    for out-of-stock; Stock Lookup same.
  - Router/sidebar test: 10 destinations order; admin routes redirect employee;
    More holds Employees; old routes redirect.
  - Customer search by CNIC; customer profile phones section renders purchase
    and sale links.
- Verification: `flutter analyze` clean, `flutter test` all green,
  `supabase/tests/run.sh` all pass, web preview (cloud defines) Playwright tour
  admin + employee, visual check against v2 style, sidebar at 120% zoom
  desktop and mobile drawer.

## 9. Phase 2 — Installments

### 9.1 Migration `0015_installment_payment_method.sql`

1. **Payment method flag**
   - `alter table payment_methods add column is_installment boolean not null
     default false;`
   - Constraint: `check (not is_installment or is_credit)` (installment implies
     credit).
   - Seed one locked row:
     `insert into payment_methods (name, sort_order, active, is_credit,
     is_installment) values ('Installment', 6, true, true, true) on conflict
     (name) do update set is_credit = true, is_installment = true, active =
     true;` (sort_order placed near Udhaar; final number builder's call but
     fixed once chosen).
   - Settings payment methods list: lock the Installment row like Udhaar
     (cannot rename/deactivate/delete); admin-created methods keep
     `is_installment = false`.
2. **`record_sale` v6 (replace v5)**
   - Adds parameter `p_installment_amounts jsonb default null` (JSON array of
     numbers, one per month, in rupees).
   - Look up payment method (`is_credit`, `is_installment`).
   - **If `is_installment`:**
     - `is_admin()` required (employees rejected).
     - Saved customer required AND customer CNIC non-empty (else raise
       "Installment sales need a customer with a CNIC.").
     - `p_emi_months` 1..120, `p_emi_first_due` required, down payment
       `0 <= down < total`; if down > 0 require valid `p_down_payment_method_id`
       that is active and neither credit nor installment.
     - Schedule: if `p_installment_amounts` is null → equal split (server
       computes: monthly = round(financed / months, 2) for first months−1, last
       = remainder). Else JSON array length must equal months, every value
       > 0, sum must equal `total − down` within 0.005 (compare in cents);
       each stored rounded to 2 decimals. (Server recomputes `total` from
       items, so tampering fails.)
     - Insert `installment_plans` + `installments` (due dates = first_due +
       (seq−1) months, same date arithmetic as today).
     - `sales.next_reminder_date` / `reminder_note` left null (plan due dates
       drive installment tracking).
   - **Else (not installment):**
     - Reject if `p_emi_months` not null, `p_down_payment` <> 0,
       `p_installment_amounts` not null, or `p_down_payment_method_id` not
       null ("Installment plan details are only for Installment sales.").
     - Udhaar (`is_credit`) unchanged: saved customer required, reminder
       date/note stored, no plan.
     - Ordinary methods unchanged; no plan.
   - Stock handling, items, costs, movements, idempotent `client_ref` unchanged.
   - Existing rows/plans created by the old Udhaar+EMI toggle remain valid and
     visible in Installments.
3. **`edit_installment` v2 (rebalancing)**
   - Admin only; lock plan + installments. Paid installment (`paid_amount >=
     amount − 0.005`) cannot be changed (existing rule).
   - Due date edit: as today (any unpaid installment).
   - Amount edit (`p_amount` present, differs > 0.005):
     - New amount must be > `paid_amount` (and > 0) for the edited month.
     - `others` = all other installments of the plan still unpaid
       (`paid_amount < amount − 0.005`), sorted by `seq`.
     - If `others` is empty → raise "This is the only unpaid month left, so
       its amount cannot be changed."
     - Work in integer cents (rupees × 100): `totalOthersCents = sum(others
       amounts) − (newEditedCents − oldEditedCents)`.
     - If `totalOthersCents < n` (n = others count; every other month needs at
       least 0.01) → raise "That amount is too high for this plan."
     - Shares: `base = totalOthersCents / n` (integer division); each other
       month gets `base`, except the last (highest seq) gets `totalOthersCents
       − base × (n − 1)`.
     - For every other month, if its share (in cents) `<=` its already paid
       cents → raise "That change would make another month less than what is
       already paid." (A month must stay strictly above what was paid so it
       never silently becomes "paid" without a payment record.)
     - Update edited installment amount and each other installment amount in
       the same transaction; update plan `updated_by`/`updated_at`.
     - Invariant: `sum(all installment amounts) = plan.financed_amount` always.
   - `shift_installment_dates`, `void_sale`, `record_customer_payment`
     unchanged (oldest unpaid installment allocated first; remainder reduces
     plain balance).
   - Realtime (0012) already publishes plans/installments.

### 9.2 Shared installment math (Dart + SQL identical)

New Dart helper `lib/features/sales/installment_math.dart` (pure, unit-tested),
mirroring SQL exactly in integer cents:

- `equalSplitCents(int financedCents, int months)`: `base = financedCents ~/
  months`; first `months − 1` entries = `base`; last = `financedCents −
  base × (months − 1)`.
- `rebalanceCents({required List<int> amountsCents, required List<int>
  paidCents, required int editedIndex, required int newAmountCents})`:
  - Validate edited month unpaid (`paid < amount` or equals allowed?), new >
    paid; collect other unpaid indexes (paid < amount); if none → error
    `onlyUnpaid`; compute `totalOthersCents`; if `< n` → error `tooHigh` (too
    large); distribute `base` + remainder on last unpaid; if any other share
    `<=` its paid → error `belowPaid`; return new amounts list.
- Error types map to ARB messages. Checkout (paid all 0), plan edit dialog,
  and any preview call this helper; server repeats the same math (tests keep
  them aligned).
- Numbers: display/format via existing `formatMoney`; inputs accept commas.

### 9.3 Checkout (New Sale) — Installment option

- Payment method pills: admin sees all active methods (normal + Udhaar +
  Installment); employees see active methods **excluding** `is_installment`
  (they can still pick Udhaar and normal methods). `PaymentMethod` model adds
  `isInstallment`.
- Selecting a normal method: unchanged plain sale. Selecting **Udhaar**:
  existing customer requirement + reminder date/note (no month fields).
- Selecting **Installment** (admin only; server also rejects employees):
  - Customer required with CNIC: if no saved customer or customer lacks CNIC,
    block completion with inline error and actions "Choose customer" / "Add
    CNIC" (opens existing customer dialog; after save refresh selection).
  - Remove old "EMI setup" switch and rewrite panel into the installment
    builder:
    - **Advance** amount field (0 allowed), plus advance payment method pills
      when advance > 0 (active, non-credit, non-installment methods).
    - **Months** numeric field + quick chips (3 / 6 / 12) and any custom 1..120.
    - **First due date** date picker (default one month from today, existing
      clamping helper).
    - **Live schedule** list: rows Month 1..N | due date | amount. Tapping a
      row opens an edit dialog ("Change month N amount"); on save the helper
      rebalances all other months evenly and the list updates live. Editing
      errors (too high, etc.) shown inline in dialog.
    - Summary line: Advance + N months total = bill total; "Reset to equal
      split" link appears when schedule is edited.
    - Changing months, advance, or cart contents resets the schedule to equal
      split (show a subtle note "Schedule reset").
  - Complete sale → `record_sale` with `p_payment_method_id` = Installment
    method id, `p_customer_id`, advance + method, `p_emi_months`,
    `p_emi_first_due`, `p_installment_amounts` (array) — one atomic RPC.
  - Offline sale payload: serialize the new installment fields (including the
    full `installment_amounts` schedule and method name) in the existing
    queued sale so an admin Installment sale retries through `record_sale`
    v6. Legacy queued Udhaar+EMI entries are converted on replay per section
    10.4 (equal split if no schedule; needs fixing with plain reason if
    customer lacks CNIC). Employees never queue installments.
  - Sale detail: shows payment method Installment, advance, financed, months,
    paid/remaining and link to the plan/Installments.
- Validation errors use ARB text; no silent fallbacks.

### 9.4 Installments section (admin)

**Installments page (`/installments`)**
- Header: "Installments", subtitle ("Phone and item payment plans"), actions:
  maybe "New sale" shortcut and search.
- KPI cards: Active plans (count), Outstanding (sum unpaid amounts), Due this
  week (sum of unpaid installments due within 7 days), Overdue (count/sum).
- Filters: Active (default) / Overdue / Paid off / All; search by customer
  name, CNIC, phone, or phone IMEI/item name.
- List/table (wide) rows: Customer (name + CNIC/phone, link to customer),
  Items (first item + count), Plan (N months · started), Next due date /
  worst overdue chip, Remaining, Action "Collect" (opens record-payment dialog)
  and "Open" → plan detail. Mobile: cards.
- Data: `installment_plans` + `installments` + `sales` + `customers`
  (admin RLS), realtime refresh (0012).

**Plan detail (`/installments/:planId`)**
- Header: customer (link), sale link, items summary (phone names/IMEIs), plan
  status (Active / Paid off / Cancelled), total price, advance (+ method),
  financed, months, first due date.
- Progress: paid vs financed (paid = sum installment paid_amount), remaining.
- Month list: # | Due date | Amount | Paid | Status (Paid / Partly paid /
  Due soon / Overdue / Upcoming) | action Edit (unpaid only: change amount via
  rebalancing helper preview → `edit_installment`; change due date).
- Actions: Record payment (dialog amount, method, paid date, note → existing
  `record_customer_payment`; oldest unpaid month first allocation),
  Push unpaid dates (+ days → `shift_installment_dates`).
- Payment history: payments allocated to this plan (`installment_payments` +
  `customer_payments` + method).
- Links: customer profile, sale detail, phone history for each unit phone.

**Udhaar page separation**
- Udhaar ledger shows only plain-udhaar customers: `plain = balance − unpaid
  installments sum > 0.005`; KPIs/totals computed on plain amounts; KPI label
  wording stays Udhaar/credits. Plain reminder/due dates from
  `sales.next_reminder_date` as today. Customers with only installment plans do
  not appear here (they appear in Installments).
- Customer profile shows total balance, plain udhaar sales and installment
  plans together.
- Record payment behavior stays shared (oldest unpaid installment first, then
  plain balance); when a customer has both, both pages note it.
- Recent repayments panel unchanged.
- **Dashboard and Reports stay combined**: Dashboard's Udhaar outstanding /
  due-soon list and Reports' credit/recovery figures keep using the combined
  customer balance (Udhaar + Installments) as today. Do not add a separate
  Installments card or split these screens in this work; only the Udhaar and
  Installments pages split the two.

**Customer profile / plan card**
- Reuse the existing `_EmiPlanCard` (extract to shared widget) inside customer
  profile and plan detail; update its edit dialog to the new rebalancing rule
  via the shared helper (preview must match server result).

### 9.5 Phase 2 l10n

New ARB keys: payment method name comes from DB ("Installment"), checkout
builder labels (advance, advance method, months, quick chips, first due date,
schedule title, month n, edit month, reset equal split, schedule reset note,
errors: months/advance/amount too high/only unpaid/customer needs CNIC),
Installments page labels/KPIs/filters/statuses, plan detail labels/actions,
Udhaar separation notes. Run `flutter gen-l10n`.

### 9.6 Phase 2 tests

- SQL (`supabase/tests/12_v2_installments_test.sql`):
  - Seeded Installment method has flags; constraint rejects non-credit
    installment.
  - `record_sale` with Installment: admin + customer with CNIC + months +
    advance + custom schedule → plan/installments stored with exact amounts and
    due dates; sum mismatch rejected; months <= 0 / > 120 rejected; missing
    CNIC rejected; non-admin rejected; equal split default works; advance 0
    works; down method validation.
  - `record_sale` with Udhaar + emi args rejected; plain Udhaar still works;
    cash still works; old plans readable.
  - `edit_installment` rebalancing: editing one month re-splits other unpaid
    months evenly with remainder on last unpaid; sum invariant holds; partially
    paid edited month rules; below-paid rejection; only-unpaid rejection; too
    high rejection; due date edit unaffected; paid month rejected; non-admin
    rejected.
  - Udhaar/installment separation query math (plain balance) test via view/RPC
    if SQL-level filtering added (else Flutter test).
  - `record_customer_payment` allocation to installments still works; void
    rules unchanged.
- Flutter tests:
  - `installment_math_test.dart`: equal split rounding, rebalancing examples
    (e.g. financed 15,000 over 5 → edit month 1 to 6,000 → others 2,250 each;
    10,000 over 3 → 3,333.33/3,333.33/3,333.34; errors for only-unpaid,
    too-high, below-paid).
  - Checkout widget tests: Installment pill hidden for employee and shown for
    admin; Udhaar has reminder fields only; Installment panel requires CNIC
    customer; schedule edits update rows; complete sale passes amounts list.
  - Installments page/detail tests: list filters, plan month edit preview,
    collect action.
  - Udhaar page excludes installment-only customers.
- Verification: analyze clean, all Flutter tests, SQL tests pass, web preview
  Playwright tour (admin: select phone → Installment → advance 5,000, 5 months,
  edit month 1 to 6,000 → others become 2,250 → complete; view plan; employee:
  no Installment option), visual check v2 style.

## 10. Phase 3 — Offline-first browsing, pending sales/payments, sync

Owner-approved flow: first login needs internet; after that the app opens and
browses offline (even cold start) from saved data, takes sales (all methods,
including admin Installments) and records payments with a Pending tag, and
syncs automatically when internet returns. Setup edits stay online-only with a
clear message. No DB schema change is expected for this phase because
`record_sale` (v6) and `record_customer_payment` (current version, migration
0011) already accept a unique `client_ref` idempotency key.

### 10.1 Session and offline startup

- Persist the signed-in profile snapshot per user
  (`auth_profile_v1_<userId>`: id, full name, role, active) on every successful
  online login/profile verification.
- `AuthController` cold start:
  - With a saved Supabase session, try the online profile check as today.
  - If that check fails with a **network failure** and a cached profile exists
    for that session's user id, start signed in offline using the cached
    profile. If no cached profile exists, show sign-in (needs internet).
  - Non-network outcomes stay authoritative: missing/inactive profile → sign
    out / turned-off as today.
  - When internet returns, revalidate the profile. If the account was turned
    off, sign out, clear cache/queue, and show turned-off; otherwise continue.
- Explicit sign-out: if the outbox has any Pending or Needs fixing items, block
  with a clear message ("Waiting to sync. Connect to internet and finish or
  remove pending items before signing out."). Otherwise sign out and clear all
  cached snapshots and profile for that user id. Next login needs internet.
- Role/namespace safety: every cache/outbox key includes the user id and only
  data that user's own RLS queries returned is stored. Employees never fetch or
  cache costs, CNIC, balances, history or plans. Switching accounts never
  exposes the previous user's cache.

### 10.2 Local cache (read browsing)

- New `OfflineCacheStore` backed by existing `shared_preferences` JSON
  (no new dependency): one key per snapshot
  `cache_v1_<userId>_<snapshotKey>` storing `{saved_at, data}`; a schema/version
  bump discards incompatible snapshots; `clearUser(userId)` removes all
  snapshots and outbox keys.
- Add a small cached-read helper used by the providers:
  - Online success: update state from fresh server data and write the snapshot
    (timestamp `saved_at`).
  - Network failure: if a snapshot exists, show its parsed data marked stale
    and record its `saved_at` for the offline banner; if no snapshot exists,
    show the normal error/empty state with "Not saved on this device yet.
    Connect to internet to load it."
  - Non-network server/RLS errors are not hidden behind cache.
- Warm cache after successful online sign-in and after sync/reconnect so the
  first offline cold start is useful:
  - **Admin:** dashboard summary + feed, categories, all payment methods,
    products with costs (Inventory + Phones), product detail/costs/movements,
    phone histories, customers list + profiles (sales, payments, plans, phone
    purchases/sales), Udhaar ledger, Installments list + plan details,
    Reports summary, outbox.
  - **Employee:** profile, My Shift summary, safe in-stock product list
    (Stock Lookup fields only, including IMEI 2), My Sales, safe customer
    picker (id/name/phone only), active payment methods excluding
    installment, outbox.
- Details (phone history, customer profile, plan detail, product detail, sale
  detail) are cached both when fetched on demand and during warm-up for rows in
  the cached lists. Search/filter/sort run client-side on cached lists, so no
  per-query cache keys are needed.
- Cache contains only rows/fields the screens need (no image bytes; image
  paths only). Pending optimistic objects are never written into server
  snapshots; UI merges them from the outbox.
- Banner: `AppConnectivityFrame` offline banner shows saved time (e.g.
  "Offline · showing saved data from 10:42" or with date if older). Online
  refresh updates cache and saved time; "Online again" note stays.
- Reports/Exports: Reports summary/list reads from cache offline; Export,
  file download/share, Team/Employees changes, Settings changes, password
  change and phone/customer/plan/void edits remain online-only (below).

### 10.3 Outbox — queued sales and payments

- Replace/extend `offline_sale_queue.dart` with one user-id-keyed outbox
  (`outbox_v1_<userId>`) containing typed entries: `QueuedSale` and
  `QueuedPayment`. On first load, migrate legacy `queued_sales_v1_<userId>`
  entries into it and remove the old key.
- `QueuedSale` keeps all current fields plus:
  - `installmentAmounts` (`List<double>?`, exact month schedule),
  - display snapshots needed in lists (customer/phone names if useful).
  - Replay calls `record_sale` v6 with exact params:
    `p_client_ref`, `p_payment_method_id`, items, customer, note,
    `p_next_reminder_date`, `p_reminder_note`, `p_down_payment`,
    `p_down_payment_method_id`, `p_emi_months`, `p_emi_first_due`,
    `p_installment_amounts`.
- `QueuedPayment` fields: `clientRef`, `customerId`, `customerName`, `amount`,
  `paymentMethodId`, `paymentMethodName`, `paidDate` (ISO date, default
  today), `note`, `createdAt`, `status` (`pending` / `needs_fixing`), `error`.
  Replay calls `record_customer_payment(p_client_ref, p_customer_id,
  p_amount, p_payment_method_id, p_note, p_paid_date)` (server allocates
  oldest unpaid installment first, then plain balance, as today).
- One outbox controller/provider (`offlineOutboxProvider`) with single-flight
  flush and automatic triggers: connectivity change to online, app resume,
  every 30s while items are pending, manual Retry, and sign-in. Flush order is
  oldest first:
  - success → remove entry, refresh affected providers/cache;
  - network failure → stop flush, keep entries Pending;
  - server refusal (`PostgrestException`/plain validation message) → mark
    **Needs fixing** with plain reason, continue with other entries. Never
    auto-drop.
  - After a successful flush or reconnect, refresh Dashboard/Sales/Stock/
    Phones/Customers/Udhaar/Installments/Reports caches so the UI becomes live
    again.
- Submit path for sales and payments always validates client-side (as online),
  writes to outbox immediately as Pending, then triggers flush (so online
  submission shows Pending briefly and becomes real when server accepts).
  `client_ref` is generated once and reused on every retry (idempotent).
- Preconditions offline: product/customer/payment-method data must exist in
  cache (warmed). Offline Installment checkout uses cached customer CNIC +
  cached active advance methods + local installment math; full schedule is
  queued. Offline Record payment can use cached customer balance to pre-check
  `amount <= cached balance minus other pending payments for that customer`;
  server re-checks on sync. Offline sales do not decrement cached stock;
  later sales may lose a stock race on sync and land in Needs fixing with
  "Not enough stock for <item>".
- Legacy queued sale conversion: if a migrated entry has `emiMonths` (old
  Udhaar+EMI toggle) and its payment method is the old credit/Udhaar method,
  replay it as an Installment sale using the seeded `is_installment` method
  id, `installmentAmounts = null` (server equal split), preserving down
  payment/method/months/first due. If customer lacks CNIC or other validation
  fails, it becomes Needs fixing with the server's plain reason.
- Pending UI:
  - New `PendingTag` pill (small spinner/dot + "Pending") and `NeedsFixingTag`
    (warning + "Needs fixing").
  - Global sync strip inside `AppConnectivityFrame` when online with outbox
    items: "N waiting to sync" with spinner; if needs fixing: "N need fixing"
    with tap opening a **Pending queue sheet** listing all entries (type,
    items/customer, amount, time, status, reason, Retry / Remove).
  - Pending sales merge into My Sales and admin Sales list as Pending rows
    (not included in server KPIs/totals until synced); pending payments merge
    into Udhaar recent repayments, Installments plan payment history, and
    customer profile payments as Pending rows (not counted in server totals
    until synced). Needs fixing rows show the reason and Retry/Remove.
  - Existing employee My Sales queued rows keep working through the outbox
    and can open the same detail sheet.
- Online-only guard (clear ARB text "Needs internet for this. Connect and try
  again."): Buy phone / Add phone / Edit phone (including Inventory's phone
  form), customer add/edit/delete, updating a sale's customer, installment
  plan edits (month amount/due date, push dates), void sale, payment-method/
  category/team/settings changes, password change, export. Attempting while
  offline (or network failure on submit) shows the message and preserves form
  input; these actions are never written to the outbox.

### 10.4 Phase 3 l10n

New ARB keys: offline saved-time banner, online again, pending, needs fixing,
waiting to sync count, need fixing count, pending queue sheet labels/actions,
needs internet for this, not saved on this device yet, sign-out blocked while
pending, payment pending labels, sync retry/remove, legacy/needs-fixing
reasons fallback. Run `flutter gen-l10n`.

### 10.5 Phase 3 tests

- Dart unit tests:
  - `OfflineCacheStore`: user namespacing, save/read/savedAt, schema version
    discard, `clearUser` removes cache/profile/outbox, non-network error not
    masked by cache.
  - Outbox: serialization/deserialization of Installment sale fields and
    `QueuedPayment`, migration from `queued_sales_v1_`, single-flight flush
    order, network failure leaves Pending, server refusal marks Needs fixing
    and continues, idempotent clientRef reuse, legacy Udhaar+EMI conversion to
    Installment.
- Widget tests:
  - Cold start offline with saved session+profile opens correct admin/employee
    shell; no cached profile shows sign-in.
  - Offline banner shows saved time; cached screens render; missing detail
    shows "Not saved..." message.
  - Offline New Sale (cash/Udhaar/Installment) and Record payment enqueue and
    show Pending; sync replaces with live rows; Needs fixing shows reason +
    Retry/Remove.
  - Online-only phone/customer/plan edits show "Needs internet" and do not
    enqueue.
  - Pending queue sheet counts/actions; sign-out blocked with pending items;
    sign-out clears user cache.
  - Employee provider/cache tests assert no cost/CNIC/balance/history/plan
    fields or tables are queried or stored.
- SQL regression (`supabase/tests/13_offline_idempotency_test.sql`, no schema
  change): replaying `record_sale` v6 with the same `p_client_ref` (including
  an Installment sale with custom schedule) returns the same sale and creates
  no duplicate sale/plan/installments; replaying `record_customer_payment`
  with the same `p_client_ref` returns the same payment and allocates only
  once.
- Verification: analyze clean, all Flutter tests, SQL tests pass; web preview
  Playwright flow with cloud build: login online, verify screens cached, go
  offline (browser offline + reload/cold start), browse Dashboard/Inventory/
  Phones/Customers/Udhaar/Installments, queue an admin Installment sale and a
  payment with Pending tags, go online and see the Pending tags clear and data
  refresh automatically; employee offline cash/Udhaar sale + no Installment;
  online-only edit shows needs-internet; v2 style check. Real Android/Windows
  airplane-mode cold start remains an owner-device manual check.

## 11. Rollout / order of work

1. Phase 1 migration + SQL tests → RPC/RLS done; apply migration to cloud
   (`supabase db push`) after local SQL tests pass (confirm before pushing to
   cloud DB).
2. Phase 1 Flutter models/providers → router/sidebar 10 items → Phones/Add/Buy/
   History screens → Inventory visibility toggles + shared phone form → Stock
   Lookup toggles + picker filtering → Customers CNIC search/profile phones →
   l10n → Flutter tests.
3. Verify Phase 1: analyze, tests, web build (cloud defines), Playwright admin
   + employee tour, v2 visual comparison (incl. 120% desktop zoom & mobile).
4. Phase 2 migration + SQL tests → apply to cloud after pass.
5. Phase 2 math helper + tests → payment method model/flag → checkout
   Installment builder (replace EMI toggle) → Installments page + plan detail →
   Udhaar separation → customer profile/plan card rebalancing → sale detail →
   serialize installment fields in existing sale queue → l10n → Flutter tests.
6. Verify Phase 2 the same way (analyze, tests, web build, Playwright admin and
   employee tours, manual flow with example numbers above).
7. Phase 3 cache/session store + outbox (sales + payments + legacy migration)
   → provider cached-read refactor + warm-up → Pending/Needs fixing UI + sync
   strip/queue sheet → online-only guards → l10n → Flutter tests + SQL
   idempotency test.
8. Verify Phase 3: analyze, all tests, SQL tests, web build, Playwright offline
   cold-start/browse/queue/online-sync tour for admin and employee, v2 visual
   check. Note real-device offline tests on Android/Windows need owner
   hardware.
9. Do not commit/push to GitHub unless the owner asks. Do not touch
   `ui design/uiv2/`.

## 12. Left to the builder (small calls)

- Exact `sort_order` value for the Installment payment method, and final
  column widths/card layouts consistent with the v2 kit.
- How much of the old EMI wording remains in ARB (reuse keys where safe; new
  keys for Installment wording; remove dead EMI toggle code and unused keys).
- Phones page KPI set (at minimum In stock + Stock value + Sold).
- Plan detail route presentation on mobile (full screen) vs wide (same screen
  with two-column layout) following v2 patterns.
- Whether old `/more/phones` timeline entry stays as a redirect or is removed
  (redirect preferred so no dead links).
- Employee Udhar Lookup stays locked as today (does not expose balances).
- Exact snapshot key breakdown and cache warm-up parallelism (keep storage
  compact; per-screen keys, no image bytes), and pending-row styling details
  within the v2 kit.
- How much of the Pending queue is shown inline vs in the global sheet (must
  keep Pending/Needs fixing visible on list rows and global strip).
