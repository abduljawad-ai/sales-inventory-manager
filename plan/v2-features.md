# ShopStock — V2 feature plan (Customers, IMEI phone history, Udhaar reminders, EMI)

**Status:** All V2 phases built and verified (V2-0 to V2-5), plus a full debug audit pass. Migrations `0008`–`0012` applied to cloud; app version `0.2.0+2`; Flutter analyze/tests and SQL tests pass. Real-device checks and owner handover remain.
**Last updated:** 2026-12-19
**Baseline:** main at `a3b9b58` (v1 release, `0.1.0+1`, Supabase-only backend, Firebase removed).

This file is the single tracker for the V2 discussion. Update it as decisions change so
a long or interrupted session never loses agreed requirements.

---

## 0. What exists today (v1 baseline)

- Flutter app for Android + Windows; Supabase-only (Auth, Postgres/RLS/RPCs,
  Storage, Realtime, `manage-employee` Edge Function). No Firebase/FCM.
- Customers table has only `name`, optional unique `phone`, `opening_balance`.
  Customers are created only by udhaar sales / opening-balance import.
- Admin Udhaar tab shows only customers whose balance is > 0; customer history shows
  only credit sales and customer payments.
- Cash sales store loose `customer_name`/`customer_phone` text; they are not linked to
  a customer account and do not appear in customer history.
- Employees cannot read customers. Selling is on the employee **Sell** tab (remaining
  unchanged until V2 work starts); admin has Home / Stock / Sales / Udhaar / More.
  Admin Home has **+ Add product** but no New Sale button. The shell currently shows
  a static green **Live** badge (decorative, not real connectivity) and a dark-mode
  toggle at the bottom of the Windows rail / mobile top bar.
- Used phones are individual product rows (`track_mode = unit`, max qty 1) with
  **optional** IMEI. Sold phones stay as qty 0 rows. There is no purchase/buy-back
  record and no ownership timeline.
- Udhaar has no due/reminder date, no EMI schedule.
- All schema changes are new numbered migrations + SQL tests; client writes only via
  RPCs. Employees must never see cost/profit, balances/dues, customer history or
  purchase prices.
- Live app is version `0.1.0+1`. V2 features will be released as a later version
  (e.g. `0.2.0+2`) once built and tested.

---

## 1. Agreed decisions

### 1.1 Customer records (admin-managed only)

- **Customer list is added / edited / reviewed by the admin only** from the admin side.
- Customer fields, in this order:
  1. **Name — required**
  2. **CNIC — optional** (second field; commonly used in Pakistan)
  3. **Mobile number — optional**
  4. **Address — optional**
  5. **Email — optional**
  6. **Notes — optional**
- **No customer tags/types** (no Normal / Regular / Shop owner).
- **No Shop / Business field**.
- **No merge feature and no auto-merge** by CNIC, mobile, name or anything else.
  Two owners of the same shop are simply separate customers with separate histories;
  the owner/manager handles them manually.
- CNIC and mobile are not unique constraints. Duplicate/near-duplicate entries are
  managed manually by the admin (edit names/details, link sales via the sale editor).
- Admin can delete an empty accidental customer; never delete a customer with history
  (keep history intact).
- Admin customer list search: **name, mobile, address, CNIC, email**.
- Admin customer profile shows:
  - Total business and outstanding balance / advance
  - All linked sales — cash and credit — items, date, amount, employee, payment method
  - All customer payments
  - All phones bought from this customer and sold to this customer, with dates and links
  - Opening balance
  - Notes/contact fields
  - Active udhaar reminder and EMI plan(s)
- Unlinked free-text sales are **not** part of a customer profile until linked via the
  sale editor (see §1.3).

### 1.2 Employee customer behaviour

- Employees **cannot add, edit or delete saved customers**.
- At sale time (New Sale popup / Sell flow), the employee can:
  1. **Select an existing saved customer** from the admin's customer list.
     - Employee picker shows **name + mobile only** (search by name/mobile).
     - Never shows CNIC, address, email, notes, balance, dues, history, EMI.
     - Selecting a saved customer links the sale (`sales.customer_id`) so it appears
       in that customer's history.
  2. **Type a customer name as free text and press Enter**.
     - This does **not** create a saved customer.
     - It is stored on the sale only as `customer_name` text (unlinked), even if a
       saved customer happens to have the same name. The app may show matching saved
       customers as suggestions, but only choosing a suggestion links the customer.
     - The name appears in the sale/phone history as a free-text buyer.
  3. **Leave customer blank → "Unknown customer"**.
     - No customer record, no customer history.
     - Shown as **Unknown customer** in Sales, live feed and phone history.
     - Stored with `customer_id = null` and empty `customer_name`.
- Saved-customer picker must work from cached list offline; free-text name and Unknown
  also work offline.
- **Udhaar/EMI rule:** a udhaar or installment sale must use a **saved customer**
  selected from the admin's list (a free-text or Unknown sale cannot carry a balance
  because there is no customer ledger to hold the debt). Owner/admin adds the customer
  first if missing. *(Assumption; confirm at start of build if not already agreed.)*

### 1.3 Editing a sale's customer after completion

- Clicking a sale opens its full detail. Add an **Edit customer / Update sale** path:
  - Customer **name** is editable.
  - A saved customer can be **selected** (link) or cleared (unlink) where allowed.
  - Press **Update sale** to save.
- Purpose: if the employee typed a free-text name instead of selecting the saved
  customer, the sale can be linked later so it appears in the right customer history.
- Updating the customer link updates derived histories automatically:
  - Customer profile (sale moves into that customer's history, or out when unlinked)
  - Phone history (Sold to customer name/Unknown updates)
  - Balances for credit sales (credit re-link is admin-only because it moves dues)
- Permissions (proposed, confirm if needed):
  - **Admin:** can change customer name/link on any sale.
  - **Employee:** can fix customer name / select a saved customer on their **own
    non-credit sales** (e.g. from My sales). Re-linking a credit sale is admin-only.
  - Record `customer_updated_by` / `customer_updated_at` for audit.
- Sale items, prices, payment method and quantities are not editable through this
  customer edit (cancel/void sale remains the way to reverse a completed sale).

### 1.4 New Sale popup (admin and employee)

- Add **+ New Sale**:
  - **Owner Home dashboard:** next to **+ Add product**.
  - **Employee screen:** visible **New Sale** button opening the same popup.
- Both roles use the same sale popup component:
  1. **Customer**: search/select saved customer, type free-text name + Enter, or leave
     blank for Unknown customer. (Admin may also add a customer in the customer
     portal; employee cannot create saved customers.) For udhaar, saved customer required.
  2. **Products**: search by name, model/brand or **IMEI**; used phones show IMEI;
     out-of-stock/sold phones not selectable; add parts with qty.
  3. **Cart**: lines, qty (parts), price per existing sell rules, remove line, total.
  4. **Payment**: Cash / JazzCash / EasyPaisa / Bank Transfer / Udhaar + note.
     - Udhaar: optional next reminder date (admin manages/extensions later);
       admin can set up EMI plan (details §1.7).
  5. **Confirm sale** button at the bottom.
  6. Success/saved confirmation dialog with **OK** button showing sale summary
     (sale reference, total, customer, payment method). Offline: saved message and
     queued; OK closes/resets.
- Uses existing `record_sale` idempotent/offline queue behaviour; no duplicate selling
  system.
- Used-phone sales may still be Unknown customer if no customer is selected/typed;
  phone history shows Sold to Unknown customer. Linking can be corrected later via
  sale editor.
- Existing employee Sell tab stays available; the New Sale button opens the shared
  popup from both sides. (After OK, sale lists/stock/home refresh as today.)

### 1.5 Used phones — IMEI identity, buy-back and phone history

- **All used phones require an IMEI / unique phone ID.**
  - IMEI is required on used-phone add/edit; must be unique across phone records.
  - If a very old phone has no IMEI, the owner enters any unique number/code as its
    phone ID; app only enforces non-empty + uniqueness, not strict 15 digits.
  - Normalize by trimming spaces/dashes (e.g. store digits/uppercase; compare
    normalized) before duplicate checks.
  - Multiple phones of the same model/company are separate records distinguished by
    IMEI; stock/search displays model + IMEI so they never mix.
  - Existing `products` row per physical phone is reused across cycles (one record =
    one IMEI/phone ID). Selling decrements qty to 0; buy-back reactivates the same
    record with qty 1 and updated current cost/condition/photo/notes; historical sale
    snapshot rows stay untouched.
- **Adding a new used phone** (admin, existing Add product form):
  - Required: IMEI/phone ID, model/name, sale price, buying price, condition.
  - Existing optional fields remain: company/brand, compatible models, photo, notes,
    category, shelf, low-stock setting (unit is fixed qty 1).
  - **Bought from customer** selector (saved admin customer list; optional
    "Old stock / seller not recorded"): records purchase event and links seller to
    customer history when chosen.
  - Adds first timeline event: **Bought from <seller> — Rs price — date** (or
    Old stock).
- **Selling a used phone** via New Sale popup / Sell:
  - Selecting the unit phone in cart and completing sale records linked customer,
    free-text name or Unknown customer.
  - Timeline event: **Sold to <customer/free text/Unknown> — Rs price — date (sale link)**.
- **Buying the same phone back** (admin):
  - Admin uses **Add product** again, enters the same IMEI/phone ID.
  - If that IMEI is currently in stock (`qty = 1`): block with
    “This IMEI is already in stock.”
  - If that IMEI exists on a sold/previous record (`qty = 0`): open buy-back mode
    showing existing phone history; admin enters seller customer (or old stock/unknown),
    buying price, condition/photo/notes updates, confirms.
  - App inserts a purchase/buy-back event, sets qty back to 1, updates current cost,
    keeps same product/phone record. Adds timeline event:
    **Bought back from <seller> — Rs price — date**.
  - If a different person brings the same phone later, chain can look like:
    `Sold to B → (outside shop) → Bought from C → Sold to D`.
    We only record transactions at our shop; outside ownership gaps are not invented.
- **Phone history screen / search** (admin-only full history):
  - Search phones by **IMEI/phone ID or model/name/company**.
  - Complete timeline: purchases, buy-backs, sales, cancelled/voided sales, customers
    (or free text/Unknown), dates, prices, sale links.
  - Admin-only profit per cycle (sale price − cost at that sale); employees never see
    buying prices/profit.
  - Same timeline accessible from product detail and linked from sale detail/customer
    profile.
- **Voided sale** in phone history: shown as cancelled; stock returns as today;
  later buy-back/sale continues the chain.
- **Void/cancel and sale editing** keep phone history derived from purchase + sale
  rows (no duplicate manual history table drift).

### 1.6 Udhaar due dates / reminders

- On a credit (udhaar) sale, optional **next reminder / due date** + small note.
- Admin Udhaar screen adds **Overdue / Due today / Due soon (upcoming)** grouping or
  filter sorted by date; customer profile shows next due date.
- Admin can **Extend next date** when customer asks for more time:
  - enter new date + note; previous date/note recorded in a small history log
    (or audit) so repeated extensions are visible.
- Actions from due/customer: **Call** (existing) and optional **WhatsApp reminder**
  (opens WhatsApp chat with prefilled text; user presses send — no paid API).
- Local reminders: in-app due list + Windows toast/tray while app running; Android
  local notification/scheduled where OS allows. With Supabase-only, no guaranteed
  alert when app is fully closed or PC is off. No SMS/WhatsApp API cost.
- Reminders are admin-managed; employees only select saved customer for udhaar sale
  and cannot view balances/dues.

### 1.7 EMI / installment plans (admin, for udhaar sales)

Applies to any udhaar sale (phone or parts). A credit sale can have a simple reminder
or an EMI plan.

- **Plan creation fields (admin):**
  - Total price — from sale items total (fixed to sale total).
  - **Down payment** — default 0, allowed 0; recorded with its own non-credit payment
    method (Cash/JazzCash/EasyPaisa/Bank); cannot exceed total.
  - Amount financed = total − down payment.
  - **Number of monthly installments** (positive integer).
  - **First due date.**
  - Auto-calculated monthly amount; rounding difference adjusted on the last
    installment. Preview schedule before saving.
- **Schedule:**
  - Generates one row per installment with sequence, due date, amount.
  - All future installment dates are monthly from first due date and stay as created
    unless the admin explicitly edits.
  - Statuses: Unpaid / Partly paid / Paid; plus Overdue / Due today / Upcoming.
  - Paid installment tag comparing actual payment date vs due date:
    **Paid early** / **Paid late** (days late) / **On time**.
    Tags always visible so owner knows payment did not land on the scheduled date.
- **Payments:**
  - Recording “Customer paid”/marking installment paid:
    - records actual payment date (default today; admin can correct date when entering
      a late-recorded payment),
    - payment method + optional note (existing flow),
    - pays the **oldest unpaid installment first**; partial payments allowed
      (installment shows Partly paid, remainder carried on that installment),
    - reduces customer remaining balance automatically; remaining installment due dates
      stay unchanged.
  - Remaining balance = total − down payment − payments; must equal sum of unpaid
    installment amounts (last unpaid installment adjusted as needed).
  - Customer udhaar balance/views remain the single source of truth for what customer
    owes; EMI schedule links to it.
- **Admin editing (unpaid only):**
  - Paid installments are locked.
  - Admin can edit due date and amount of any unpaid installment. Suggested rule:
    editing one amount auto-adjusts the last unpaid installment so unpaid total equals
    remaining balance; screen shows total, paid, remaining and recalculated final
    schedule.
  - Quick action **Push all remaining dates by X days** (optional useful for extension)
    plus individual date edits; dates otherwise unchanged.
  - Editing dates/amounts after partial payment follows same remaining-balance rule.
- **Plan lifecycle:**
  - When plan is active, customer payment marks allocations automatically.
  - Voiding a credit sale with an active plan: cancels unpaid plan; if payments/down
    payment already received, warn/block void until owner handles refund/adjustment
    (rule to implement safely in RPC; confirm screen wording at build time).
  - Cancelling plan converts/returns sale to normal udhaar? (decide at build; likely
    admin action with warning).
- Month frequency is monthly as requested. No interest/late-fee math added by app;
  owner controls amounts manually.

### 1.8 Searches summary

- **Admin customers:** name, mobile, address, CNIC, email.
- **Phones / Stock / Phone history:** IMEI/phone ID, model/name, brand/company.
- Selecting result opens full customer history or full phone timeline.
- **Sales list:** existing search/filters plus customer link/name visibility and
  edit customer from sale detail.

### 1.9 Permissions / security

- Admin-only:
  - Customer list create/edit/review/delete-empty; all full customer data/balances.
  - Add/edit products & used phones, buy-back, purchase prices, costs, profit.
  - Udhaar reminders, extensions, EMI plan create/edit/payment allocation.
  - Full phone history.
- Employees:
  - Select saved customer (limited picker: name + mobile only) at sale.
  - Type free-text customer name or Unknown customer; cannot create/edit saved customer.
  - Fix customer name/select saved customer on own non-credit sales via sale editor
    (credit re-link admin-only).
  - Never see CNIC/address/email/notes, balances, dues, history, EMI, cost, profit,
    or purchase prices.
- All writes via RPCs; new numbered migrations + SQL tests; RLS limited picker RPC so
  employees never read `customers` table directly.
- Offline: existing sale queue/idempotency preserved; saved customer picker cached;
  free-text/Unknown work offline; customer link edit later requires internet.

### 1.10 Shell Wi-Fi connection indicator (replaces Live badge + dark-mode toggle)

**Status:** Implemented in Phase V2-0 (client-only, tested).

- Remove the useless static **Live** badge on Admin Home and the shell top bar — it
  was always green and did not reflect real connectivity.
- Replace the dark-mode toggle in the shell (bottom footer of Windows rail next to
  the signed-in user; top bar on Android) with a small animated **Wi-Fi signal**
  indicator near the shop name / footer.
- States and colours:
  - **Green** — connected: internet is working and Supabase is reachable/live sync
    is working (green signal animation).
  - **Orange/yellow** — connecting: checking after launch, network change or
    reconnect.
  - **Red** — disconnected: no internet, or backend unreachable and not syncing with
    other devices/employees; red signal with clear "off" mark.
- Animated signal bars/waves (lightweight; no blur), colour-tinted container, tooltip
  and screen-reader label ("Connected", "Connecting…", "No internet").
- Updates automatically on network change and app resume, with a small periodic
  backend reachability probe.
- Does not change offline sale queue or the existing offline banner.
- Implementation is client-side only — no database migration needed. Other screen
  header toggles are unchanged unless the owner asks to remove them.

---

## 2. Technical plan (conceptual — finalize when building)

### 2.1 Migrations / schema changes

- **New migration after `0007`** (one per logical phase, numbered `0008+`):
  - `customers`: add `cnic`, `address`, `email`, `notes`, `created_by`, `updated_by`,
    `updated_at`; make `phone` nullable / drop unique constraint (no merge/dedupe
    identity constraints). Keep `opening_balance`.
  - Optional `sale_reminder_logs` (sale_id, old_date, new_date, note, created_by,
    created_at) for extension history; current next date stored on sale/customer view.
  - `sales`: allow `customer_id` for all sales (cash and credit); `customer_name`
    stays free-text snapshot for unlinked/Unknown; add `customer_updated_by/at`;
    add down-payment fields (or equivalent) for EMI: `down_payment`,
    `down_payment_payment_method_id`.
  - `phone_purchases`: id, product_id, seller_customer_id nullable, seller_name
    nullable, purchase_price numeric, purchase_kind (`initial` / `buyback` /
    `old_stock`), purchased_at, note, created_by, created_at. Phone timeline derived
    from this + `sale_items`/`sales` (+ `sale_item_costs` admin profit).
  - `installment_plans`: sale_id unique, customer_id, total_price, down_payment,
    down_payment_method_id, financed_amount, months, first_due_date, status, audit.
  - `installments`: plan_id, seq, due_date, amount, plus payment allocation/paid data
    (or `installment_payments` allocation table) to track actual payment date and
    derive paid/partial/early/late/overdue statuses.
  - `sales.next_reminder_date`, `sales.reminder_note` (simple udhaar).
  - Existing `payment_methods` credit flag stays; down payment uses only non-credit
    methods.
- Keep existing migrations immutable; all updates via new migrations.
- Update `customer_balances` view for down payments / linked all sales; ensure
  voided sales excluded and EMI remaining matches.

### 2.2 RPC / RLS / views

- Admin customer CRUD RPCs (create, update, delete-if-empty) with search fields.
- Limited `customer_picker` RPC/view for authenticated staff returning only id, name,
  phone (no balances, no CNIC/address/email/notes).
- Update `record_sale` (new version):
  - accepts optional saved `customer_id`, free-text `customer_name`, or neither
    (Unknown);
  - enforces saved customer for credit payment method (udhaar);
  - links `customer_id` for all sales when selected;
  - supports down payment / credit fields if plan created at sale or via separate RPC;
    creates phone sale events naturally from sale_items;
  - keeps offline idempotency `client_ref`.
- Admin-only `update_sale_customer` RPC:
  - update customer_id/customer_name; permissions admin any, employee own non-credit;
  - audit fields; histories derived automatically.
- Phone buy-back RPC (admin): validate IMEI, check existing record/qty, insert
  `phone_purchases`, reactivate product qty=1, update current cost, stock movement.
- Update Add product/save_product RPC for used phones: require IMEI/phone ID, unique
  normalized, record initial purchase/bought-from seller; keep unit qty constraint.
- `record_customer_payment` v2: optionally allocate to EMI installments oldest-first,
  actual payment date param, no overpay, tags derived.
- EMI RPCs (admin): create plan/schedule, edit unpaid installment/auto-adjust last,
  shift remaining dates, cancel/void-safe handling.
- Update `dashboard_summary` / Udhaar queries/providers for due reminders, all-sales
  customer history, phone history searches (admin-only).
- New SQL tests `06_...` etc covering every new RPC/RLS/permission/edge case.

### 2.3 UI / screens (Flutter)

- **Admin More / Customers:** new Customers list screen (search all fields) + add/edit
  customer + customer profile (summary, all sales, payments, phones, dues, reminders,
  EMI). Link from Udhaar/customer names.
- **New Sale popup:** shared responsive dialog/sheet widget used from Admin Home and
  Employee screen; customer picker/free text/Unknown; product/IMEI search; cart;
  payment/udhaar/EMI fields; Confirm sale; OK dialog.
- **Sale detail:** show linked customer/free-text/Unknown; Edit customer action for
  allowed roles; Update sale; sale list displays customer correctly.
- **Stock / Add product used-phone form:** required IMEI/phone ID, seller customer
  selector, buy-back detection flow for existing sold IMEI, link to phone history.
- **Phone history screen/detail:** timeline with customer/date/price/sale links and
  admin profit per cycle; search by IMEI/model.
- **Udhaar:** due/overdue/due-today filters, extend reminder date with note/log,
  call + WhatsApp prefill button, EMI plan section with schedule/payment status/tags
  and edit controls (admin).
- **Shell connection indicator:** animated Wi-Fi status widget in the shell (green
  connected / orange connecting / red no internet) replacing the static Live badge
  and shell dark-mode toggle; uses connectivity stream + lightweight Supabase probe
  + periodic retry; no migration.
- All user-visible strings in simple everyday English via `app_en.arb`; run
  `flutter gen-l10n` after l10n changes.
- Add unit/widget tests for customer picker logic, sale popup validation, EMI
  calculations, late/early tags, unknown/free-text handling.

### 2.4 Release checks (after build)

- `flutter analyze` clean; `flutter test`; SQL tests via `supabase/tests/run.sh`;
  new migration applied to cloud; existing artifacts rebuilt via `build-apps.yml`;
  docs updated (`docs/ops.md`, `docs/cheat-sheet.md`, `docs/windows-day.md` if needed).
- Bump version (e.g. `0.2.0+2`) when shipping.
- Test on real Android + Windows PC given limited client Windows time.

---

## 3. Build phases (suggested order)

0. **Phase V2-0 — Shell Wi-Fi connection indicator (done, no migration)**
   - Remove static Live badge; replace shell dark-mode toggle with animated Wi-Fi
     signal (green connected / orange connecting / red disconnected), tooltip/
     semantics, periodic reachability probe + network change/resume refresh; tests.
1. **Phase V2-1 — Customers foundation + sale linking (done, migration 0008)**
   - Admin customers list/CRUD/search/profile; fields/order; no merge/tags/shop.
   - Employee limited picker; free-text name/Unknown; saved customer required for
     udhaar.
   - New Sale popup on Admin Home and Employee screen (+ Confirm/OK).
   - Sale detail edit customer/update sale; history linking; SQL tests.
2. **Phase V2-2 — IMEI used phones & buy-back history (done, migration 0009)**
   - Required unique IMEI/phone ID; same-model separation; Add product initial
     purchase/seller; buy-back detection/flow for sold IMEI; phone timeline;
     customer phone history; search by IMEI/model; admin profit.
3. **Phase V2-3 — Udhaar reminder dates (done, migration 0010)**
   - Due date/reminder on credit sales; due/overdue lists; extend date + log; call/
     WhatsApp manual; local alerts while running.
4. **Phase V2-4 — EMI installment plans (done, migration 0011)**
   - Plan create fields, schedule, down payment, payment allocation, tags early/late/
     on-time, edit unpaid dates/amounts with last-adjust, remaining balance sync.
5. **Phase V2-5 — Verification & release (done: analyze/tests/SQL/cloud migrations/build 0.2.0+2; manual device checks remain)**
   - ARB/wording, tests, cloud migration, rebuild APK/Windows, docs, device checks.
   - Final debug audit: employee Sell screen got the same grid/list toggle as admin
     Stock; responsive detail rows; live EMI Realtime updates (migration 0012);
     platform-specific update links; offline/validation/empty-state fixes.

---

## 4. Open / to-confirm at build start

These are minor defaults; confirm before coding or proceed with recommended choices:

1. **Udhaar/EMI with saved customer only** — free-text/Unknown cannot be credit.
   *(Recommended/assumed yes.)*
2. **Employee sale-customer edit permission** — allow employee to edit customer on
   their own non-credit sales; admin any sale. *(Recommended; confirm.)*
3. **Admin inline add customer from New Sale popup** — allowed in addition to customer
   portal; employees never create saved customers. *(Recommended yes.)*
4. **Customer delete** — admin can delete only customers with no sales/payments/plans;
   otherwise must keep (maybe hide/archive not needed). *(Recommended.)*
5. **EMI void with payments taken** — block/warn until payments handled; exact UI
   wording at build. *(Recommended safe rule.)*

Resolved decisions (do not revisit unless owner changes them):
- No customer tags, no shop/business field, no merging feature/auto-merge.
- Employee cannot add/edit/delete saved customers; can select saved customer or type
  free-text name; blank = Unknown customer.
- Sale customer name/link editable later via sale editor + Update sale.
- New Sale popup on both admin owner and employee side with Confirm sale + OK.
- All used phones require unique IMEI/phone ID; buy-back auto-detected on Add product
  by IMEI; complete phone/customer history.
- EMI full schedule with down payment, monthly installments, editable unpaid dates/
  amounts, payment marking, early/late/on-time tags, remaining balance sync.
- Supabase-only; no paid push/SMS/WhatsApp API; local reminders only while app/tray
  active; Android local scheduled where allowed.
- Shell Wi-Fi indicator (green connected, orange connecting, red no internet)
  replaces the static Live badge and shell dark-mode toggle; lightweight animation +
  tooltip/semantics; client-side only.
