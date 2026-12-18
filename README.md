# ShopStock — Inventory & Sales Tracker

Used-phone and spare-parts shop tracker. Flutter app (Android + Windows), Supabase backend.
Total running cost: $0 (free tiers only, no payment card).

**Plan:** `plan/part1.md` … `plan/part5.md` (single plan, read in order). Design system: `ui design/shopstock_design_system.md`.

## Layout

```
app/                     Flutter app (Android + Windows deliverables)
  linux/, web/           Dev preview targets only (laptop testing, not shipped)
supabase/
  migrations/            0001_init.sql, 0002_rls.sql, 0003_rpcs.sql  (0004_udhaar.sql comes in Demo 2)
  tests/                 00_stubs.sql (local-only Supabase stubs), 01_phase1_backend_test.sql, run.sh
  config.jsonc           Local Supabase settings for the laptop preview
.github/workflows/       sql-tests.yml, later keepalive/backup/release
plan/                    The plan
ui design/               Design system + reference HTML screens
```

## Backend tests (Phase 1)

Runs all migrations plus the SQL test suite in a throwaway Postgres with Supabase stubs
(roles, `auth.uid()`, storage bucket tables, realtime publication). Needs Docker.

```bash
supabase/tests/run.sh
```

The same suite runs in CI via `.github/workflows/sql-tests.yml`.

## App

```bash
cd app
flutter pub get
flutter analyze
flutter test
# run (needs a device / emulator):
flutter run --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...
```

Supabase URL and anon key are compile-time `--dart-define` values (never committed).
Without them the app shows a short "Setup needed" screen.

### Laptop preview (dev only — not a deliverable)

The plan ships Android + Windows only. For trying every screen on your Linux laptop
before the Windows build exists, the same Flutter code also targets `linux` (closest
to the Windows exe) and `web` (browser preview on `http://localhost:8080`).
The backend for this preview is a local Supabase stack in Docker — free, no account,
no payment card, no secrets in the repo.

```bash
# 1) One-time: start local Supabase (migrations 0001–0003 apply on first start).
#    The first run downloads about 3 GB of Docker images, so it can take a while.
npx supabase@latest start -x studio,imgproxy,mailpit,postgres-meta,edge-runtime,logflare,vector,supavisor

# If you add a migration later, re-apply everything locally (wipes local data):
# npx supabase@latest db reset --yes

# 2) Local-only logins + a few demo products (safe to run again)
supabase/local_seed.sh
#    owner / owner1234  (admin)
#    ali   / ali1234    (employee)

# 3) Run the desktop preview (needs: sudo apt install libgtk-3-dev, once)
cd app
ANON_KEY=$(npx supabase@latest status -o env | grep '^ANON_KEY=' | cut -d= -f2 | tr -d '"')
flutter run -d linux \
  --dart-define=SUPABASE_URL=http://127.0.0.1:54321 \
  --dart-define=SUPABASE_ANON_KEY=$ANON_KEY

# Or in a browser on http://localhost:8080:
flutter run -d web-server --web-port 8080 \
  --dart-define=SUPABASE_URL=http://127.0.0.1:54321 \
  --dart-define=SUPABASE_ANON_KEY=$ANON_KEY
```

These logins/passwords are fake local-dev values in an on-laptop database only.
Stop the backend later with `npx supabase@latest stop`.

## What exists so far

- **Phase 1 backend (done, SQL tests green):** `supabase/migrations/0001_init.sql` (schema + seed + constraints + `updated_at` trigger), `0002_rls.sql` (RLS, grants, realtime publication, storage bucket + policies), `0003_rpcs.sql` (`record_sale` v1, `void_sale`, `save_product`, `adjust_stock`, `set_product_active`, `dashboard_summary`). `supabase/tests/run.sh` passes.
- **Phase 2 shell (done):** design-system theme (`lib/core/theme.dart`, bundled Schibsted Grotesk / Commissioner / Spline Sans Mono, light + dark), ARB localization (`lib/l10n/app_en.arb`, all user text in plain English), login with username + password + remember-me, role-based router guards, adaptive shell (bottom nav / 220px left rail), shared widgets (price text, product card, empty/error states, offline banner), formatters.
- **Phase 3 admin stock (done):** Stock grid/list with live updates (Realtime + refresh on resume), search, category / low-stock / hidden filters; Add/Edit product (one scrolling screen, more-details section, one-phone toggle + IMEI, save & add another, copy last product); photo pipeline (pick, resize to 1024 + 256 thumb in a background isolate, upload to Storage, delete old files on replace); Product detail with buying price, stock history, Add stock / Fix count, Hide/Show product. Friendly plain-words errors for no internet / bad input.
- **Phase 4 employee selling (done, online only):** Sell tab (search, category chips, In stock toggle, grid, stock badges), cart bar, checkout sheet (quantity stepper, editable price, payment method chips, optional customer name/phone/note), `record_sale` with generated `client_ref`, success check screen, My sales list + read-only sale detail, plain messages for no internet / not enough stock / product unavailable.
- **Phase 5 live home (done):** Home tiles from `dashboard_summary` (today's sales, number of sales, today's profit, low-stock items → filtered Stock), live activity feed (Realtime, "Sold below price" chip, tap → sale detail), by-payment / by-employee splits, refetch on app resume.
- **Preview tooling:** local Supabase config (`supabase/config.jsonc`), rerunnable local seed (`supabase/local_seed.sh`), Linux desktop + web dev preview targets. `flutter analyze` clean; 32 Flutter tests green.
- **Still open before Demo 1 ships:** real free Supabase project (URL + anon key) with migrations applied + owner profile, Android APK build (needs Android cmdline-tools / licences accepted), Windows zip/window verification on an actual Windows machine, same-time live test on two devices.

## Milestones (plan section 15)

| Milestone | Phases | Status |
|-----------|--------|--------|
| Demo 1 | 0–5 | Phases 1–5 code complete and previewable; waiting on real Supabase project + Android/Windows build check |
| Demo 2 | 6–7 | Not started (udhaar ledger, sales list, team, settings, CSV) |
| Release | 8–9 | Not started (push, offline selling, installer) |

## Open setup items (need the human)

- Create the Supabase project (needs account + owner email; free plan, no card) → then `supabase db push` / run migrations in order and set auth options (public sign-ups OFF, email confirmation OFF).
- Create/name the private GitHub repo and push `main` (CI workflow is ready).
- Create Firebase project (Spark, FCM only) — can wait until Phase 8.
