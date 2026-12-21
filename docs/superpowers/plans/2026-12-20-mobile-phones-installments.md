# Mobile Phones, Buy/Sell History, Installments & Offline Sync — Implementation Plan

> **For agentic workers:** Use superpowers:executing-plans to implement task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. This repo is complete and owner-approved for publishing on 2026-12-21 (commit + GitHub release build; do not modify `ui design/uiv2/`).

**Goal:** Add a Phones section with IMEI-keyed buy/sell history, CNIC customer identity, a separate Installment payment flow with editable auto-rebalanced schedules, and offline-first browsing/queued sales & payments.

**Architecture:** Extend existing products/unit phones, phone_purchases, sales, payment_methods and installment tables (migration 0014 + 0015). Flutter screens reuse the v2 kit and existing Riverpod providers; a new shared installment math helper mirrors SQL. Phase 3 adds a SharedPreferences snapshot cache, cached profile startup and a user-scoped outbox for sales + payments.

**Tech Stack:** Flutter/Dart, Riverpod, GoRouter, Supabase/Postgres RLS + RPC migrations, SQL tests via `supabase/tests/run.sh`, Flutter tests via `flutter test`.

**Spec:** `docs/superpowers/specs/2026-12-20-mobile-phones-installments-design.md`

## Global Constraints

- $0 running cost, one Flutter codebase (Android + Windows), Supabase only; web is local preview harness.
- Client never writes stock/sales/customer/payment/installment tables directly; all writes via RPCs.
- New numbered migrations only (`0014`, `0015`); never edit applied migrations; every migration ships with SQL tests.
- Employees never see cost/profit/movements/customer balances/history/CNIC/address/email/notes/installments; employees sell cash/Udhaar only, never Installment.
- All UI text through `app/lib/l10n/app_en.arb` + `flutter gen-l10n`, plain English.
- Platform-specific code guarded (`Platform.isAndroid` / `Platform.isWindows`).
- Owner approved publishing on 2026-12-21; do not touch `ui design/uiv2/`.

## Review Focus

- `test/features/phone_installment_offline_test.dart`: zero/negative/too-high installment amounts, only-unpaid month, below-paid rebalancing; custom schedule sum mismatch rejected.
- `supabase/tests/11_v2_phones_cnic_test.sql`: duplicate IMEI across IMEI1/IMEI2 columns, buying an in-stock phone, seller/CNIC collisions, employee cannot call admin RPCs.
- `supabase/tests/12_v2_installments_test.sql`: Installment needs admin + customer CNIC; Udhaar rejects emi args; edit rebalances exact cents with invariant sum = financed.
- `test/offline_sync_test.dart`: network vs server failure state transitions, legacy queue migration, cache namespace/user clear, offline cold-start profile.
- `test/router_sidebar_test.dart`: 10 destinations in order; admin routes redirect employees; More contains team/account/export.

## File Map

- Create `supabase/migrations/0014_phones_buy_and_cnic.sql`, `0015_installment_payment_method.sql`.
- Create `supabase/tests/11_v2_phones_cnic_test.sql`, `12_v2_installments_test.sql`, `13_offline_idempotency_test.sql`.
- Create `app/lib/features/sales/installment_math.dart`, `app/lib/features/phones/phone_form_screen.dart`, `buy_phone_screen.dart`, `phones_screen.dart`, `app/lib/features/installments/installment_providers.dart`, `installments_screen.dart`, `plan_detail_screen.dart`.
- Create `app/lib/core/offline_cache.dart`, `app/lib/features/sales/offline_outbox.dart`; extend `offline_sale_queue.dart` or replace with outbox.
- Modify migrations-facing Dart: `core/models.dart`, `features/sales/sales_providers.dart`, `checkout_sheet.dart`, `sale_detail_screen.dart`, `features/inventory/*`, `features/customers/*`, `features/udhaar/*`, `features/dashboard/*` (cache), `core/router.dart`, `shared/widgets/app_shell.dart`, `features/auth/*`, `features/settings/*`, `l10n/app_en.arb`.
- Tests: SQL files above + Flutter tests in `app/test/`.

---

### Task 1: Migration 0014 — Phones IMEI2, Buy phone, CNIC

**Files:**
- Create `supabase/migrations/0014_phones_buy_and_cnic.sql`
- Create `supabase/tests/11_v2_phones_cnic_test.sql`

**Interfaces:**
- Produces `normalize_cnic(text) -> text`; `products.imei2`; `lookup_phone_by_imei(text)` matches either IMEI and returns `imei2`; `save_product(v3)` accepts `imei2` with cross-column uniqueness; `buyback_phone(v3)` keeps IMEI identity immutable/fills missing IMEI2; `buy_phone(jsonb,text,text,numeric,uuid,jsonb,text) -> jsonb` with `{product_id, customer_id, reused, purchase_kind}`; `admin_create_customer`/`admin_update_customer` v2 normalize/unique CNIC.

- [ ] **Step 1: Write SQL test 11** covering IMEI1/IMEI2 rules, duplicate across columns, lookup by IMEI2, `buy_phone` new phone + sold-phone reuse + in-stock rejection, seller customer resolution/CNIC collision, CNIC normalization/unique, employee RLS/RPC denial.
- [ ] **Step 2: Write migration 0014** with normalization cleanup + unique indexes, check constraint for unit requires IMEI1 or IMEI2, updated `lookup_phone_by_imei`, `save_product`, `buyback_phone`, new `buy_phone`, customer RPCs, grants.
- [ ] **Step 3: Run `supabase/tests/run.sh`** and confirm test 11 + all prior tests pass.
- [ ] **Step 4: Apply 0014 to cloud** only after tests pass (confirm needed when pushing cloud migration).

### Task 2: Migration 0015 — Installment payment method + schedule builder/rebalance

**Files:**
- Create `supabase/migrations/0015_installment_payment_method.sql`
- Create `supabase/tests/12_v2_installments_test.sql`

**Interfaces:**
- Produces `payment_methods.is_installment` + seeded locked `Installment`; `record_sale` v6 with `p_installment_amounts jsonb default null`; `edit_installment` v2 rebalancing unpaid months evenly in cents.

- [ ] **Step 1: Write SQL test 12** for seed/constraint, Installment admin+CNIC validation, custom schedule exact amounts, equal split, Udhaar rejects emi args, rebalance examples + errors + sum invariant, paid month rejection, idempotency.
- [ ] **Step 2: Write migration 0015**.
- [ ] **Step 3: Run `supabase/tests/run.sh`** all tests pass.

### Task 3: Models + shared installment math + l10n

**Files:**
- Modify `app/lib/core/models.dart`, `app/lib/l10n/app_en.arb`; run `flutter gen-l10n`.
- Create `app/lib/features/sales/installment_math.dart`, `app/test/installment_math_test.dart`.

**Interfaces:**
- `PaymentMethod.isInstallment`; `Product.imei2`; `CustomerRecord.cnic`; `SaleDetail` plan fields; `EmiPlan`/`Installment`.
- `equalSplitCents(int financedCents, int months) -> List<int>`; `rebalanceCents({required List<int> amountsCents, required List<int> paidCents, required int editedIndex, required int newAmountCents}) -> List<int>` with `InstallmentMathException` codes.

- [ ] **Step 1: Add ARB keys + gen-l10n** for nav Phones/Installments/Customers, phone fields, installments, offline, errors.
- [ ] **Step 2: Unit-test math helper** with 15,000/5 edit month1=6,000 → others 2,250; 10,000/3 equal split; errors.
- [ ] **Step 3: Implement model + helper changes**, run tests.

### Task 4: 10-item sidebar + routes

**Files:**
- Modify `app/lib/core/router.dart`, `app/lib/shared/widgets/app_shell.dart`, `app/lib/features/settings/more_screen.dart`, `app/test/features/router_sidebar_test.dart`.

- [ ] **Step 1: Test 10 destinations/order and admin guards**; remove 7th-item swap hack; add `/phones`, `/installments`, `/customers` admin branches; redirect legacy `/more/customers`, `/more/phones`; More tiles Employees/Account/Export.
- [ ] **Step 2: Implement routes/shell**, run tests.

### Task 5: Phones section, Buy/Add/History, Inventory + Stock Lookup visibility

**Files:**
- Create `app/lib/features/phones/phones_screen.dart`, `phone_form_screen.dart`, `buy_phone_screen.dart`; modify `phone_history_screen.dart`, `phone_providers.dart`.
- Modify `inventory/stock_screen.dart`, `product_form_screen.dart`, `inventory_providers.dart`, `stock_lookup_providers.dart`, `stock_lookup_screen.dart`, `sell_screen.dart`/`checkout_sheet.dart` product picker.
- Shared phone fields widget in phones feature reused by Inventory one-phone option; Inventory still lists phones and hides `qty=0` by default with “Show all”.

- [ ] **Step 1: Implement phones list/Add/Buy/History screens** with IMEI lookup, seller toggle/new customer, reused-phone banner.
- [ ] **Step 2: Update inventory/stock lookup** toggles + shared phone form + new-sale picker excludes `qty=0`.
- [ ] **Step 3: Widget tests** for list toggle, validation, stock lookup filter, history links.

### Task 6: Customers CNIC search + profile buy/sell phone history

**Files:**
- Modify `customers/customers_screen.dart`, `customer_form_dialog.dart`, `customer_profile_screen.dart`, `customer_providers.dart`, `customer_picker_dialog.dart`.

- [ ] **Step 1: Add CNIC search/normalization in client search** + customer dialog validation + admin picker CNIC search.
- [ ] **Step 2: Extend customer profile provider/UI** with phones bought from / sold to and plan info, links to histories.
- [ ] **Step 3: Tests** for CNIC search and profile sections.

### Task 7: Installment checkout + sale detail

**Files:**
- Modify `checkout_sheet.dart`, `sales_providers.dart`, `sale_detail_screen.dart`, `offline_sale_queue.dart` (payload fields).

- [ ] **Step 1: Payment methods filter for employees** (exclude `is_installment`); remove old EMI switch; build Installment panel with advance + method pills, months + chips, first due date, live schedule rows, edit month via `rebalanceCents`, reset equal split.
- [ ] **Step 2: CNIC gate** for Installment customer; call `record_sale` v6 with schedule array; sale detail shows plan summary/link.
- [ ] **Step 3: Widget tests** (pill hidden employee, CNIC required, edit rebalances, payload).
- [ ] **Step 4: `flutter analyze` + tests.**

### Task 8: Installments page + plan detail + Udhaar separation + plan card rebalance

**Files:**
- Create `app/lib/features/installments/installment_providers.dart`, `installments_screen.dart`, `plan_detail_screen.dart`.
- Modify `udhaar/udhaar_providers.dart`, `udhaar_screen.dart`, `udhaar_customer_screen.dart`, `customers/customer_profile_screen.dart` (shared plan card).

- [ ] **Step 1: Installments providers/page** KPIs/filters/search, plan detail month list, edit via shared math preview → `edit_installment`, record payment, push dates, payment history.
- [ ] **Step 2: Udhaar separation** plain balance = balance − unpaid installment sums; filter page; shared payment dialog behavior.
- [ ] **Step 3: Extract/reuse plan card** with rebalance preview.
- [ ] **Step 4: Widget tests + analyze/test.**

### Task 9: Offline cache, cached profile startup, outbox (sales + payments)

**Files:**
- Create `app/lib/core/offline_cache.dart`, `app/lib/features/sales/offline_outbox.dart` (or evolve `offline_sale_queue.dart`), `app/test/offline_sync_test.dart`.
- Modify `auth_controller.dart`, `auth_providers.dart`, providers for dashboard/inventory/phones/customers/udhaar/installments/stock lookup/my sales/reports, `main.dart` maybe.

**Interfaces:**
- `OfflineCacheStore(userId)`: `write(key, json)`, `read(key)`, `savedAt(key)`, `clearUser(userId)`; snapshots keyed `cache_v1_<userId>_<key>`.
- `offlineOutboxProvider`: entries `QueuedSale`/`QueuedPayment`, single-flight flush, `enqueue`, `retryAll`, `retryOne`, `remove`; legacy queue migration.

- [ ] **Step 1: Unit tests** for cache namespacing/clear/schema, outbox serialization/migration/flush/state transitions/legacy Udhaar+EMI conversion.
- [ ] **Step 2: Implement cache, cached profile restore offline**, provider cached reads + warm-up on login/sync.
- [ ] **Step 3: Implement unified outbox** with idempotent replay for sales and payments; connectivity/resume/30s triggers; refresh after sync.
- [ ] **Step 4: Run analyze/tests.**

### Task 10: Offline UX — pending tags, sync strip, queue sheet, online-only guards

**Files:**
- Modify `app_connectivity.dart`, `offline_banner.dart`, `my_sales_screen.dart`, `sales_screen.dart`, `admin_sales_providers.dart`, `installments_screen.dart`, `plan_detail_screen.dart`, `udhaar_screen.dart`, `customer_profile_screen.dart`, phone/customer/plan forms, checkout/record payment dialogs, `settings_screen.dart`, `team_screen.dart`, `more_screen.dart`.

- [ ] **Step 1: Pending/Needs fixing pills + merge queued rows** into relevant lists, global sync strip + pending queue sheet (Retry/Remove/reason).
- [ ] **Step 2: Offline banner saved time**, online-only guard messages for setup edits, block sign-out while pending, queue checkout sales/payment offline.
- [ ] **Step 3: SQL idempotency test 13**, widget tests for offline flows/guards/employee cache safety, analyze/tests.

### Task 11: Full verification (all phases)

- [ ] **Step 1:** `cd app && flutter analyze` → no issues.
- [ ] **Step 2:** `cd app && flutter test` → all pass.
- [ ] **Step 3:** `supabase/tests/run.sh` → ALL SQL TESTS PASSED.
- [ ] **Step 4:** Build web preview with cloud dart-defines and Playwright tour admin + employee (Phase 1/2/3 flows, v2 visual check, 120% & mobile); never push.
- [ ] **Step 5:** Report exact files/commands/results and any owner-hardware-only checks.
