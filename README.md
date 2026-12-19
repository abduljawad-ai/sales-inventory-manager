# ShopStock — Stock & Sales Tracker for a mobile shop

Flutter app (Android + Windows) with a Supabase backend for a used-phone and
spare-parts shop. **Total running cost: $0** (free tiers only, no payment card).

- **Plan:** `plan/part1.md` … `plan/part5.md` (single plan, read in order).
- **Operations (developer + owner):** [`docs/ops.md`](docs/ops.md) — accounts,
  secrets, releases, backups/restore, FCM setup, CSV import, load test.
- **One-page user guide:** [`docs/cheat-sheet.md`](docs/cheat-sheet.md).
- **Windows install-day runbook:** [`docs/windows-day.md`](docs/windows-day.md).
- **Design system:** `ui design/shopstockv1/shopstock_design_system.md`
  ("Shopify Polaris Ledger").

## Layout

```
app/                     Flutter app (Android + Windows deliverables)
  lib/core/              Supabase client, router, theme, models, formatters, connectivity
  lib/features/
    auth/                login, session, role
    inventory/           Stock pages, product form, image pipeline
    sales/               Sell, cart, checkout, My sales, admin Sales, offline queue
    dashboard/           Home tiles + live feed
    udhaar/              customers, balances, Customer paid
    team/                add employee, reset password, access on/off
    settings/            shop settings, categories, payment methods, CSV export, update check
    notifications/       Android FCM/local notifications, Windows toast/tray/start-up
  android/ windows/      shipped targets; linux/ web/ are dev-preview only
supabase/
  migrations/            0001_init, 0002_rls, 0003_rpcs, 0004_udhaar, 0005_admin, 0006_opening_balances
  functions/             manage-employee, notify-admin
  tests/                 SQL tests (run in throwaway Postgres via Docker)
  config.jsonc           local Supabase settings for the laptop preview
scripts/
  import_stock.mjs       CSV import for stock + opening udhaar (owner login + RPCs)
  load_test.sql          2,000 products + 3 months of test sales (throwaway project only)
  setup_webhooks.sql     template for the database webhooks (notify-admin)
docs/                    ops.md, cheat-sheet.md, windows-day.md
.github/workflows/       flutter.yml, sql-tests.yml, build-apps.yml, keepalive.yml, backup.yml
plan/                    The plan
ui design/               Design system + reference screens
```

## Backend tests (SQL)

Applies all migrations and the SQL test suite in a throwaway Postgres with
Supabase stubs. Needs Docker.

```bash
bash supabase/tests/run.sh
```

Runs in CI via `.github/workflows/sql-tests.yml`.

## App (developer)

```bash
cd app
flutter pub get
flutter analyze
flutter test
# run on a connected Android device / emulator:
flutter run --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...
```

Supabase URL and anon key are compile-time `--dart-define` values (never
committed). Optional Firebase values for Android push:
`--dart-define=FIREBASE_API_KEY=... --dart-define=FIREBASE_APP_ID=... --dart-define=FIREBASE_SENDER_ID=... --dart-define=FIREBASE_PROJECT_ID=...`.
Without Supabase values the app shows a short "Setup needed" screen; without
Firebase values push is skipped and everything else works.

### Releases (GitHub Actions)

Actions → **Build ShopStock apps (APK + Windows installer)** → Run workflow.
Artifacts:

- `ShopStock-android-apk` — signed release APK (signing key from repo secrets)
- `ShopStock-windows-installer` → `ShopStock-Setup.exe` + `vc_redist.x64.exe`
  (Inno Setup, unsigned, SmartScreen: More info → Run anyway; the VC++ runtime
  installer is only needed if Windows reports a missing VCRUNTIME140/MSVCP140
  DLL when opening the app)
- `ShopStock-windows-zip` — quick unzip-and-run folder

The workflow uses repository variables `SUPABASE_URL`, `SUPABASE_ANON_KEY` and
optionally `FIREBASE_*`. After a release, update `shop_settings` version/links
for the in-app update check (see `docs/ops.md` §5).

### Laptop preview (dev only — not a deliverable)

For trying screens on Linux before the Windows build exists, the same code
also targets `linux` and `web` against a local Supabase stack in Docker.

```bash
# 1) One-time: start local Supabase (migrations apply on first start).
npx supabase@latest start -x studio,imgproxy,mailpit,postgres-meta,edge-runtime,logflare,vector,supavisor

# If you add a migration later, re-apply everything locally (wipes local data):
npx supabase@latest db reset --yes

# 2) Local-only logins + demo products (safe to run again)
supabase/local_seed.sh
#    owner / owner1234  (admin)
#    ali   / ali1234    (employee)

# 3) Run the desktop preview
cd app
ANON_KEY=$(npx supabase@latest status -o env | grep '^ANON_KEY=' | cut -d= -f2 | tr -d '"')
flutter run -d linux \
  --dart-define=SUPABASE_URL=http://127.0.0.1:54321 \
  --dart-define=SUPABASE_ANON_KEY=$ANON_KEY
```

These logins/passwords are fake local-dev values on the laptop only.

## What is built

- **Phase 1 backend:** schema, RLS, grants, realtime publication, storage bucket
  + policies, RPCs (`record_sale`, `void_sale`, `save_product`, `adjust_stock`,
  `set_product_active`, `dashboard_summary`). SQL tests pass.
- **Phases 2–5 shell, stock, selling, live home:** Polaris Ledger light/dark
  UI, login + role shell, Stock grid/list with search/category/low-stock/hidden
  filters, Add/Edit product with photo resize + upload, product detail with
  stock history / Add stock / Fix count / Hide, Sell grid + cart + checkout,
  My sales, Home tiles + live feed, refetch on resume.
- **Demo 2 (Phases 6–7):** Udhaar ledger (credit checkout validation, admin
  Udhaar tab, customer history, Customer paid, Call button, home "Udhaar owed"
  tile); admin Sales list/filters/detail with cost + profit and Cancel sale;
  Team screen via `manage-employee` Edge Function + `set_employee_active`;
  Settings (shop name, default low-stock level, categories, payment methods);
  CSV export for stock, sales and udhaar; in-app update check against
  `shop_settings`.
- **Release (Phase 8):** `notify-admin` Edge Function (FCM HTTP v1) + database
  webhooks on new sales and low-stock crossings; Android FCM token sync for
  admin devices, foreground/background notifications, tap-to-open; Windows
  toasts on live sale / low-stock events, system tray (close hides to tray),
  Start with Windows toggle; offline sale queue saved on device with
  Waiting for internet / Needs fixing states, auto-retry on reconnect, resume
  and every 30 s using idempotent `client_ref`; connectivity banner + retry.
- **Release (Phase 9):** `keepalive.yml` (REST ping every 3 days), `backup.yml`
  (weekly pg_dump artifacts kept 90 days), Inno Setup installer + stable
  Android signing in `build-apps.yml`, opening udhaar balance migration
  `0006` + SQL test, CSV import script, load-test SQL, `docs/ops.md`,
  `docs/cheat-sheet.md`, Flutter unit tests for version compare, offline queue,
  admin filters and CSV encoding.

## Milestones (plan section 15)

| Milestone | Phases | Status |
|---|---|---|
| Demo 1 | 0–5 | Built; cloud-connected; APK + Windows artifacts via Actions |
| Demo 2 | 6–7 | Built, migrations 0004–0005 applied to cloud, Edge Functions deployed |
| Release | 8–9 | Code/workflows/docs in place; migration 0006 applied, functions + webhooks deployed. Remaining human steps below |

## Remaining human steps before real shop use

- Create the owner's Firebase project (Spark) and set `FIREBASE_*` repo vars +
  `FIREBASE_SERVICE_ACCOUNT` Edge secret (`docs/ops.md` §4).
- Two-device live check on real Android + Windows PC: sale push (app closed),
  Windows toast + tray, low-stock alert fires once, airplane-mode sale syncs
  once.
- Test the Inno Setup installer and SmartScreen flow on the client's Windows PC.
- Import real stock/udhaar with `scripts/import_stock.mjs`; optionally run the
  load test on a throwaway project.
- Hand over accounts (Supabase, GitHub, Firebase) and the Android keystore +
  secrets to the shop owner (`docs/ops.md` §9).
