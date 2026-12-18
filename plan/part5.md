## 15. Build phases

### Milestones

| Milestone | Phases | What the client can do at the end |
|-----------|--------|-----------------------------------|
| **Demo 1** (first, quick) | 0–5 | Owner adds products with photos. Employee sells in a few taps. Admin screen updates live. Android APK + Windows zip |
| **Demo 2** | 6–7 | Udhaar ledger, sales list + cancel sale, team screen, settings, CSV export |
| **Release** | 8–9 | Push alerts, Windows tray/toasts, selling without internet, backups, installer, real stock imported |

Effort assumes AI agents do most implementation and you review. These are estimates, not promises: **Demo 1 ≈ 1–1.5 weeks, Demo 2 ≈ +1 week, Release ≈ +1–1.5 weeks.** Each phase ends with a working, demoable state.

### Phase 0 — Accounts and scaffolding (½ day) · Demo 1
- [ ] Create Supabase project (closest region to the shop; Mumbai or Singapore), disable public sign-ups and email confirmation
- [ ] Create Firebase project (Spark) for FCM only *(can wait until Phase 8)*
- [ ] Create private GitHub repo with structure from section 14
- [ ] Create Flutter project; verify it runs on Android device and Windows

**Done when:** blank app launches on both platforms and connects to Supabase (a test query succeeds).

### Phase 1 — Backend core (2 days) · Demo 1
- [ ] Migrations: schema (section 7), RLS + grants (section 8), `publication` for realtime
- [ ] RPCs: `record_sale`, `void_sale`, `save_product`, `adjust_stock`, `set_product_active`, `dashboard_summary`
- [ ] Storage bucket + policies
- [ ] Create the owner's admin profile manually (first user) via SQL/dashboard; create employee accounts by hand in the dashboard (the `manage-employee` function comes in Phase 7)

**Done when (SQL tests pass):**
- Employee cannot `select` from `product_costs`, `stock_movements`, `sale_item_costs`
- Employee cannot insert/update/delete on `products` or `sales` directly
- `record_sale` twice with same `client_ref` → one sale, stock decremented once
- Selling more than stock → error, nothing changed
- Two concurrent sales of the last unit → exactly one succeeds
- `void_sale` restores stock exactly once

### Phase 2 — App shell (1–2 days) · Demo 1
- [ ] Theme (light/dark), responsive scaffold (bottom nav vs left rail), router with role-based guards
- [ ] Login (username + password), session persistence, logout
- [ ] Shared widgets: product card, price text, empty/error states, offline banner
- [ ] Wording guide (section 13) applied to every string from the start

**Done when:** admin and employee each log in and land on the right (empty) shell on Android and Windows.

### Phase 3 — Admin stock (3 days) · Demo 1
- [ ] Stock list/grid with live updates, search, category + low-stock filters
- [ ] Add/Edit product screen (all fields, save & add another, copy last product, single-phone toggle)
- [ ] Image pipeline (resize, thumbnail, upload, cache)
- [ ] Product detail with stock history; Add stock / Fix count; Hide product

**Done when:** adding a product with photo on Android shows up on the Windows app within 2 s without refresh; thumbnails load from cache on second open.

### Phase 4 — Employee selling, online only (2 days) · Demo 1
- [ ] Sell grid (search, chips, in-stock toggle), cart, checkout sheet
- [ ] `record_sale` integration with generated `client_ref`
- [ ] My Sales list
- [ ] Clear plain-words message when there is no internet or not enough stock

**Done when:** a sale takes ≤ 3 taps + confirm; selling more than stock shows a plain message; stock updates live on the admin screen.

### Phase 5 — Live home screen (1.5 days) · Demo 1
- [ ] Home tiles via `dashboard_summary` (today's sales, number of sales, profit, low stock)
- [ ] Live activity feed from Realtime, with "Sold below price" chip
- [ ] Refetch on app resume so nothing is missed

**Done when:** employee confirms a sale → admin Android and Windows show the feed entry in < 2 s (app open) and the tiles update.

> **Demo 1 ends here.** Build the Android APK and a zipped Windows folder, show the client, collect his feedback before starting Phase 6.

### Phase 6 — Udhaar ledger (2 days) · Demo 2
- [ ] Migration `0004_udhaar.sql` (section 7b); `record_sale` v2; `record_customer_payment`
- [ ] "Udhaar (pay later)" option at checkout with required name + phone
- [ ] Admin **Udhaar** tab: customer list with balances, customer history, **Customer paid** flow, Call button
- [ ] Home tile "Udhaar owed"

**Done when (SQL tests pass + app):**
- Employee cannot read `customers`, `customer_payments` or `customer_balances` rows
- Udhaar sale without customer name or phone → rejected
- Same phone on two udhaar sales → one customer, balance = both sales
- Payment above the balance → rejected; same payment `client_ref` twice → one payment
- Cancelling an udhaar sale lowers the balance exactly once
- Owner records a payment on Android and the balance drops live on Windows

### Phase 7 — Admin extras (2 days) · Demo 2
- [ ] Sales list + filters + detail + Cancel sale flow
- [ ] Team screen (add employee, turn access on/off, reset password) + Edge Function `manage-employee` + RPC `set_employee_active`
- [ ] Settings (categories, payment methods, shop name, default low stock)
- [ ] CSV export (stock, sales, udhaar)

**Done when:** owner can create an employee account and that employee can log in and sell, with no developer involved.

> **Demo 2 ends here.**

### Phase 8 — Alerts and selling without internet (3–4 days) · Release
- [ ] Edge Function `notify-admin` + DB webhooks (sales INSERT, products UPDATE)
- [ ] Android: FCM token registration, foreground + background notifications, tap-to-open
- [ ] Windows: toast on events, system tray, start-with-Windows option
- [ ] Offline sale queue + retry + "Needs fixing" state (moved here from the original Phase 4)

**Done when:** employee confirms a sale → admin Android receives push in < 10 s (app closed) and Windows shows toast + feed entry in < 2 s (app open); low-stock alert fires once when the limit is crossed, not on every later sale; an airplane-mode sale shows ⏳ *Waiting for internet*, syncs on reconnect, no duplicate.

### Phase 9 — Hardening and release (2–3 days) · Release
- [ ] Keep-alive and weekly backup workflows (section 16)
- [ ] In-app update check using `shop_settings` version fields
- [ ] Build release APK + Windows installer; test on the client's real devices
- [ ] Load test with realistic data (2,000 products, 3 months of sales)
- [ ] On-site/remote walkthrough with owner and employees (30 minutes); one-page cheat sheet
- [ ] Import the client's existing stock (see below)

**Done when:** client uses it for a full real shop day with no developer help.

**Initial stock import:** easiest path is a one-time CSV import script (name, category, price, cost, qty) run by the developer; photos added afterward from the Add/Edit screen, or in bulk by the owner over the first week. Existing udhaar balances can be entered the same way (customer name, phone, amount owed) as an opening balance, if the client wants this.

## 16. Free-tier survival (ops)

| Risk | Mitigation |
|------|-----------|
| Project pauses after 7 idle days (e.g. long shop closure) | `keepalive.yml`: GitHub Action every 3 days sends a tiny REST request with the anon key |
| No automatic backups on free plan | `backup.yml`: weekly `pg_dump` via the Supabase connection pooler string, stored as a private GitHub Actions artifact (90-day retention). Plus admin **Export CSV** anytime. Udhaar data is included in the dump |
| Bandwidth creeping up | Thumbnails only in lists, disk image cache, select only needed columns, refetch lists on resume rather than polling |
| Storage creeping up | Delete replaced images; cap image sizes (section 11) |
| Credentials leaking | Service-role key and FCM JSON only in Edge Function secrets / GitHub Secrets; never in the Flutter app |

Document in `docs/ops.md`: where each account lives, who owns it, how to restore a backup. **The client should own the Supabase, Firebase and GitHub accounts (or you hold them in a shared, documented way)** so the project isn't stranded.

## 17. Distribution and updates

- **Android:** build a release APK, send via link/WhatsApp/Drive; employees allow "install unknown apps" once. No Play Store.
- **Windows (demo):** a zipped folder containing the app; unzip and run.
- **Windows (release):** Inno Setup installer (`ShopStock-Setup.exe`). The installer is unsigned (signing costs money), so Windows SmartScreen shows *"Windows protected your PC"* once → **More info → Run anyway**. Put this in the cheat sheet. The demo zip may show the same warning.
- **Updates (Release):** on launch the app compares its version with `shop_settings.latest_version`. If newer: dialog "Update available" with the download link. If below `min_version`: blocking dialog. After each release the developer updates those fields.

## 18. Testing checklist

**Backend (SQL tests):** everything listed under Phase 1 and Phase 6, plus: inactive employee can't call RPCs; non-admin can't call admin RPCs (incl. `set_employee_active`) or the `manage-employee` Edge Function; an admin can't turn off an admin account; a turned-off employee can't read anything or call RPCs and sees the "account turned off" message at login; cancel (void) by employee rejected; employee can't record a customer payment.

**App:**
- Two devices open at once: add product / sell on one → other updates live
- Employee login never reveals buying price, profit or udhaar balances anywhere (inspect network responses too)
- Thumbnails not re-downloaded on second launch
- 2,000 products: grid scroll stays smooth, search feels instant
- Urdu/long-name product names don't break layouts
- Time display correct around midnight in shop timezone
- Every screen uses the wording guide (no technical words visible)
- *(Release)* Airplane-mode sale → waiting → syncs once
- *(Release)* App killed → push still arrives (Android); battery-saver on
- *(Release)* Windows app in tray → toast appears

**Acceptance (with the client):** run one real day side-by-side with his current method and compare totals. Check a few udhaar balances against his notebook.

## 19. Risks

| Risk | Impact | Mitigation |
|------|--------|-----------|
| Android battery optimizers (Xiaomi/Vivo/Oppo/Infinix etc.) delay or kill push | Late notifications | In-app first-run guide: disable battery optimization + allow auto-start for the app; FCM high-priority messages |
| Stock counts start wrong, so sales get blocked at "0 stock" | Employees frustrated | Careful initial import + easy admin "Fix stock count"; consider an "allow negative stock" setting if it becomes a problem |
| Employee mistypes a sale | Wrong totals | Admin cancels + re-enter; stock history shows everything |
| Same customer entered with different phone numbers → two udhaar accounts | Wrong balances | Customers are matched by phone; admin sees the full list; merge-customers tool parked for v2 |
| Free tier terms change | Surprise limits | Re-verify at start; design is portable (standard Postgres); Pro is $25/month if ever needed |
| Developer-only knowledge | Client stranded | Client-owned accounts, `docs/ops.md`, backups |
| Scope creep | Bloat | Section 2 non-goals; every new request goes to the v2 list |
| Selling needs internet until the Release milestone | A sale can't be saved during an outage in Demos 1–2 | Acceptable for demos; offline selling is Phase 8 and must be done before real daily use |

## 20. Assumptions

Status: **Confirmed** = owner said yes in the review session. **To confirm** = still an assumption; cheap to change now, costlier later.

| # | Assumption | Status |
|---|-----------|--------|
| 1 | One shop, one currency (PKR), ≤ ~5,000 products, ≤ ~150 sales/day | To confirm |
| 2 | UI language is **English** for v1 in **simple, non-technical words**; strings structured so Urdu can be added | Confirmed |
| 3 | Used phones are individual units (optional IMEI); parts are counted by quantity | Confirmed |
| 4 | Udhaar is a **full ledger** (customer balances, payments, history), built after Demo 1 *(replaces the old "label only" assumption)* | Confirmed |
| 5 | Employees may edit the unit price at sale time (bargaining); below-list prices are flagged to the admin | Confirmed |
| 6 | Only the admin can cancel (void) sales or change stock | To confirm |
| 7 | Sales are blocked when stock is 0 | To confirm |
| 8 | Windows 10/11 PC at the shop; Android 8+ phones | To confirm |
| 9 | The owner is the only admin; employees never see buying price or profit | To confirm |
| 10 | Daily use means the free project never idles for 7 days (keep-alive covers holidays anyway) | To confirm |
| 11 | Only the admin sees the udhaar list and balances; employees can only choose "Udhaar" at checkout | To confirm |
| 12 | An udhaar sale is the full amount on credit (no part-payment at the counter); the customer pays back later in one or more payments | To confirm |
| 13 | A payment can't be larger than the amount the customer owes | To confirm |
| 14 | Customers are matched by phone number | To confirm |
| 15 | Profit is counted on the day of the sale, even if the udhaar is not paid yet | To confirm |
| 16 | Push alerts and selling without internet are built after Demo 2 (Release), not in the demos | To confirm |
| 17 | Demo delivery is APK + Windows zip (recommended by the assistant, not objected to) | To confirm |

## 21. Rules for AI coding agents working on this repo

1. **Follow this plan.** If something isn't in section 2 "In v1", don't build it. Ask the human instead.
2. **Build only the current milestone** (section 15). Items marked *Demo 2* or *Release* wait until the human says to start them.
3. **Never write stock, sales, customer or payment tables from the client.** Use the RPCs. No direct `update products set qty …` anywhere in app code.
4. **Never expose `product_costs`, `sale_item_costs`, `stock_movements`, `customers`, `customer_payments` or `customer_balances` to employee-role code paths.** Hide in UI *and* rely on RLS.
5. Every migration is a new numbered file in `supabase/migrations/`; never edit an applied migration.
6. Every RPC and RLS change ships with a SQL test from section 18.
7. No secrets in code. Service-role key and FCM credentials only in Edge Function secrets.
8. Keep UI minimal: no extra screens, charts, animations beyond what section 13 lists.
9. Use thumbnails in lists; never load full images in grids.
10. Guard platform code (`Platform.isAndroid` / `Platform.isWindows`); Firebase must not initialize on Windows.
11. All user-visible strings go through ARB localization **and follow the wording guide in section 13** (simple English, no technical words).
12. Small PRs per task checkbox in section 15; each PR states which "Done when" it satisfies.

## 22. Later (v2 ideas — do not start)

Barcode/IMEI scanning · printable receipts · a separate Buy screen (who sold it to us, price, date) · supplier purchases and cost tracking per batch · Urdu UI · udhaar payment reminders by WhatsApp · merge duplicate customers · part-payment at the counter for udhaar · weekly summary message to owner · simple profit-by-category report · allow-negative-stock setting · employee "undo last sale" within 5 minutes.
