# ShopStock — Inventory & Sales Tracker

Used-phone and spare-parts shop tracker. Flutter app (Android + Windows), Supabase backend.
Total running cost: $0 (free tiers only, no payment card).

**Plan:** `plan/part1.md` … `plan/part5.md` (single plan, read in order). Design system: `ui design/shopstock_design_system.md`.

## Layout

```
app/                     Flutter app (Android + Windows)
supabase/
  migrations/            0001_init.sql, 0002_rls.sql, 0003_rpcs.sql  (0004_udhaar.sql comes in Demo 2)
  tests/                 00_stubs.sql (local-only Supabase stubs), 01_phase1_backend_test.sql, run.sh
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

## What exists so far

- **Phase 1 backend (done, SQL tests green):** `supabase/migrations/0001_init.sql` (schema + seed + constraints + `updated_at` trigger), `0002_rls.sql` (RLS, grants, realtime publication, storage bucket + policies), `0003_rpcs.sql` (`record_sale` v1, `void_sale`, `save_product`, `adjust_stock`, `set_product_active`, `dashboard_summary`).
- **Phase 0/2 app shell (started):** Flutter project for Android + Windows, design-system theme (`lib/core/theme.dart`, bundled Schibsted Grotesk / Commissioner / Spline Sans Mono, light + dark), ARB localization (`lib/l10n/app_en.arb`), login with username + password + remember-me, role-based router guards, adaptive shell (bottom nav / 220px left rail), placeholder tabs, shared widgets (price text, product card, empty/error states, offline banner), formatters. `flutter analyze` clean, 14 widget/unit tests green.

## Milestones (plan section 15)

| Milestone | Phases | Status |
|-----------|--------|--------|
| Demo 1 | 0–5 | Phase 0 (local parts) + Phase 1 done; Phase 2 mostly done; Phases 3–5 not started |
| Demo 2 | 6–7 | Not started (udhaar ledger, sales list, team, settings, CSV) |
| Release | 8–9 | Not started (push, offline selling, installer) |

## Open setup items (need the human)

- Create the Supabase project (needs account + owner email; free plan, no card) → then `supabase db push` / run migrations in order and set auth options (public sign-ups OFF, email confirmation OFF).
- Create/name the private GitHub repo and push `main` (CI workflow is ready).
- Create Firebase project (Spark, FCM only) — can wait until Phase 8.
