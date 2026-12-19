# ShopStock — operations guide

Everything here runs on free tiers with **no payment card on file**. This file
is for the developer and the shop owner: where each account lives, where
secrets are kept, how to release an update, and how to restore a backup.

> **Handover rule:** the shop owner should own the Supabase, GitHub and Firebase
> accounts (or the credentials must be shared and documented in the owner's
> password manager). Nothing should live only in the developer's personal
> account.

---

## 1. Accounts and where things live

| Piece | Where it lives | Cost | Owner at handover |
|---|---|---|---|
| Database, logins, file storage, Edge Functions | Supabase project **shopstock** — ref `tsttrdjemqvoilmwpdte`, region **Mumbai (`ap-south-1`)**, URL `https://tsttrdjemqvoilmwpdte.supabase.co` | Free plan | Shop owner |
| App source, CI builds, backups | GitHub repo `abduljawad-ai/GopangMobilesTracker` (branch `main`) | Free | Shop owner |
| Android push alerts (FCM) | Firebase project (Spark plan) — *to be created by the owner; see §4* | Free | Shop owner |
| App downloads | Link shared by WhatsApp/Drive (APK) and Windows installer; URLs stored in `shop_settings` | Free | Shop owner |
| Android release signing key | GitHub repo secrets + a backup copy of the `.jks` file with the owner | Free | Shop owner |

Live cloud accounts already created: admin `owner`, employee `ali` (created
through the Team screen can add more).

Supabase free-plan facts to re-check when needed: project **pauses after 7
idle days** (covered by the keep-alive workflow), no automatic backups
(covered by the backup workflow), limited database/storage/egress and 2 free
projects per organisation. GitHub Actions includes 2,000 free minutes/month on
private repos. Firebase Spark includes FCM for free.

---

## 2. Secrets (never in the repo)

No secret is written in this repository. Keep the developer handover copy in a
password manager; never commit `.env` files (they are git-ignored).

### GitHub repository **variables** (Settings → Secrets and variables → Actions → Variables)

| Variable | Value |
|---|---|
| `SUPABASE_URL` | `https://tsttrdjemqvoilmwpdte.supabase.co` |
| `SUPABASE_ANON_KEY` | Supabase anon (publishable) key |
| `FIREBASE_API_KEY` | Firebase Web API key (from the Firebase project) |
| `FIREBASE_APP_ID` | Firebase Android app ID (`1:...:android:...`) |
| `FIREBASE_SENDER_ID` | Firebase sender ID (project number) |
| `FIREBASE_PROJECT_ID` | Firebase project ID |

The URL, anon key and Firebase values are compiled into the app with
`--dart-define`. They are public client identifiers, not admin secrets. Leaving
the `FIREBASE_*` variables empty builds the app without push (everything else
works).

### GitHub repository **secrets**

| Secret | What it is | Notes |
|---|---|---|
| `SUPABASE_DB_URL` | Postgres connection string for backups: `postgresql://postgres.tsttrdjemqvoilmwpdte:<db-password>@aws-1-ap-south-1.pooler.supabase.com:5432/postgres` | Session pooler port 5432 |
| `ANDROID_KEYSTORE_BASE64` | Base64 of `shopstock-release.jks` | **Back this up with the owner.** If lost, a new key means users must uninstall the old app once before installing updates. |
| `ANDROID_KEYSTORE_PASSWORD` | Keystore password | |
| `ANDROID_KEY_PASSWORD` | Key password | |
| `ANDROID_KEY_ALIAS` | `shopstock` | |

If the Android keystore secrets are missing, CI falls back to debug signing
(fine for a test build, not for updates you want people to install over an old
version).

### Supabase Edge Function secrets (Project → Edge Functions → Secrets)

| Secret | Used by | Value |
|---|---|---|
| `SUPABASE_SERVICE_ROLE_KEY` | both functions | Injected automatically by Supabase — never copy into the app or repo |
| `NOTIFY_WEBHOOK_SECRET` | `notify-admin` | Long random string; must match the header in the database webhook trigger |
| `FIREBASE_SERVICE_ACCOUNT` | `notify-admin` | Entire Firebase service-account JSON as one string. **Without it, `notify-admin` safely skips sending (logs `configured: false`).** |

### Supabase login secrets

The developer's `npx supabase` login is stored on the laptop, not in this repo.
At handover the client should be able to log in to the Supabase dashboard
themselves; CLI access can be re-created with `npx supabase login`.

---

## 3. Backend commands

Run from the repo root. `supabase` below means `npx --yes supabase@latest`.

### Apply new migrations

Every schema/RPC change is a new numbered file in `supabase/migrations/`. Never
edit an applied migration. SQL tests run in a throwaway Postgres with
`bash supabase/tests/run.sh` (needs Docker).

```bash
npx supabase@latest link --project-ref tsttrdjemqvoilmwpdte
npx supabase@latest db push --remote --password "<db-password>" --yes --skip-vault
```

Migrations currently applied: `0001`–`0006` (0006 adds opening udhaar balances
and `save_customer_opening_balance`).

### Deploy Edge Functions

```bash
npx supabase@latest functions deploy manage-employee --use-api --yes
npx supabase@latest functions deploy notify-admin --no-verify-jwt --use-api --yes
```

`manage-employee` keeps JWT verification on and itself checks that the caller
is an active admin. `notify-admin` is called by the database with
`--no-verify-jwt` and protected by the `x-webhook-secret` header matching
`NOTIFY_WEBHOOK_SECRET`.

Set or change secrets:

```bash
npx supabase@latest secrets set NOTIFY_WEBHOOK_SECRET="<secret>" --yes
npx supabase@latest secrets set FIREBASE_SERVICE_ACCOUNT="$(cat /path/to/service-account.json)" --yes
```

### Database webhooks

The live project has `pg_net` enabled and a trigger function
`public.notify_admin_webhook()` that POSTs to `notify-admin`:

- `notify_admin_sale_insert` — after INSERT on `public.sales`
- `notify_admin_product_stock` — after UPDATE of `qty` on `public.products`
  when the quantity changes (the function only mentions stock going down, and
  `notify-admin` only sends when the low-stock level is crossed downwards)

To recreate them on a fresh project, fill in `__PROJECT_URL__` and
`__WEBHOOK_SECRET__` in `scripts/setup_webhooks.sql` (matching the Edge
Function secret) and run it in the Supabase SQL editor. The triggers call an
asynchronous HTTP request (`pg_net`), so a notification failure never blocks or
slows a sale.

Quick check once deployed:

```bash
# Without the secret → 403
curl -s -o /dev/null -w '%{http_code}\n' -X POST \
  "$SUPABASE_URL/functions/v1/notify-admin" -H 'Content-Type: application/json' \
  -d '{"table":"other"}'
# With the secret → 200 {"sent":0,"skipped":true}
curl -s -X POST "$SUPABASE_URL/functions/v1/notify-admin" \
  -H 'Content-Type: application/json' -H "x-webhook-secret: $NOTIFY_WEBHOOK_SECRET" \
  -d '{"table":"other"}'
```

---

## 4. Android push alerts (Firebase) — one-time setup

Android push needs a free Firebase project owned by the shop owner. Windows
alerts do **not** use Firebase (they come from Realtime + Windows toasts/tray).

1. Create a Firebase project at <https://console.firebase.google.com> on the
   **Spark (free)** plan. No billing card is needed.
2. Add an **Android app** with package name `com.gopang.shopstock`.
   Download is not needed for the repo — the app receives the same values from
   `--dart-define`.
3. Project settings → General → Your apps → Android app: copy **API key**,
   **Application ID** (App ID), **Sender ID** and **Project ID**.
4. Put those four values in GitHub repository **variables** (`FIREBASE_API_KEY`,
   `FIREBASE_APP_ID`, `FIREBASE_SENDER_ID`, `FIREBASE_PROJECT_ID`) and rebuild
   the apps (see §5).
5. Project settings → Service accounts → **Generate new private key** (JSON).
   Store that JSON as the Supabase Edge Function secret
   `FIREBASE_SERVICE_ACCOUNT` (one-line JSON string) with the command above.
6. Confirm the webhook secret is set and the webhooks exist (§3). Send a test
   sale from the employee app while the admin Android app is closed.

App behaviour: only an **admin** login registers its Android FCM token in
`device_tokens`. Signing out, or the owner turning the phone's login off,
removes the token. Tapping a push opens the sale detail / low-stock product.

Phone settings to tell the owner: allow notifications for ShopStock, and on
Chinese brands (Xiaomi/Redmi, Vivo, Oppo, Realme, Infinix, Tecno) turn off
battery optimisation and allow auto-start for ShopStock — otherwise Android
may delay alerts until the app is opened.

**Windows:** the app shows a toast when a new sale or low-stock crossing
arrives while the app is open in the tray. Closing the window hides it to the
system tray (right-click tray icon → Quit to fully exit). If the PC is off or
the app is fully quit, no alert is shown.

---

## 5. Releasing an update

1. Bump the version in `app/pubspec.yaml` (`version: x.y.z+n`).
2. Commit and push to `main`.
3. GitHub → **Actions** → **Build ShopStock apps (APK + Windows installer)** →
   **Run workflow** on `main`.
4. Download the artifacts from the run:
   - `ShopStock-android-apk` → `app-release.apk`
   - `ShopStock-windows-installer` → `ShopStock-Setup.exe` and
     `vc_redist.x64.exe` (runtime fallback; ship both together)
   - `ShopStock-windows-zip` → `ShopStock-Windows.zip` (quick unzip-and-run
     copy, same as the demo)
   On-site checklist: `docs/windows-day.md`.
5. Upload the APK and installer somewhere the shop can download them (WhatsApp,
   Drive, etc.).
6. Update the in-app update check fields in `shop_settings` using SQL:

   ```sql
   update shop_settings
      set latest_version = '0.2.0',
          min_version    = '0.1.0',       -- raise to force older versions to update
          android_url    = 'https://.../ShopStock.apk',
          windows_url    = 'https://.../ShopStock-Setup.exe'
    where id = 1;
   ```

   On launch the app compares its version with `latest_version` and offers a
   download link if newer; if below `min_version` the dialog cannot be closed.
7. Follow `docs/cheat-sheet.md` when installing on the shop's devices.

> **First signed release:** earlier demo APKs were signed with the temporary
> debug key, so a phone that has the demo app must uninstall the old ShopStock
> once before installing this release-signed APK (Android refuses to replace
> an app with a different signing key). After that, every future update signed
> with the same keystore installs straight over the old version. Before
> uninstalling, open **My sales** and make sure there are no **Waiting for
> internet** sales on that phone.

**Windows installer** is unsigned (code signing costs money), so Windows
SmartScreen shows “Windows protected your PC” once → **More info → Run
anyway**. The Windows installer creates Start-menu/desktop shortcuts and works
per-user (no admin password needed). The app’s **More → Start with Windows**
toggle sets the current user's startup entry; the installer does not force it.
Windows 11 normally already has the Microsoft Visual C++ runtime; if the app
does not open and the error names `VCRUNTIME140.dll` or `MSVCP140.dll`, run the
bundled `vc_redist.x64.exe` once (needs an administrator password) and try
again.

---

## 6. Backups and restore

`backup.yml` runs **every Sunday at 02:23 UTC** and can be started manually:
GitHub → Actions → **Weekly database backup** → Run workflow.

It uses `SUPABASE_DB_URL` and PostgreSQL 17 `pg_dump` to create three files in
the run's artifact (`shopstock-backup-<run>`, kept **90 days**):

- `shopstock-public-full.sql` — full `public` schema + data (the whole app)
- `shopstock-public-data.sql` — data-only for `public` (restore over fresh
  migrations)
- `shopstock-auth-data.sql` — logins data (`auth.users` + identities)

Download backups regularly (artifacts expire after 90 days) and keep a copy in
the owner's Google Drive / external drive. The admin can also export stock,
sales and udhaar CSV any time from **More → Export**.

### Restore into a new Supabase project (disaster recovery)

1. Create a new free Supabase project in the same region (Mumbai if possible).
2. Download the three `.sql` files from the latest backup artifact.
3. Link this repo to the new project and apply migrations:
   `npx supabase@latest db push --remote --password "<new-db-password>" --yes --skip-vault`.
4. Restore logins (data only):
   `psql "postgresql://postgres.<new-ref>:<new-db-password>@aws-1-ap-south-1.pooler.supabase.com:5432/postgres" -v ON_ERROR_STOP=1 -f shopstock-auth-data.sql`
5. Restore app data (data only). Disable triggers during the load so audit
   triggers and foreign-key insert order don't reject historical rows:
   ```bash
   (echo 'set session_replication_role = replica;'; cat shopstock-public-data.sql) \
     | psql "postgresql://postgres.<new-ref>:<new-db-password>@aws-1-ap-south-1.pooler.supabase.com:5432/postgres" -v ON_ERROR_STOP=1
   ```
6. Re-deploy the two Edge Functions and set their secrets (§3–§4), then re-run
   the webhook setup SQL with the new project URL.
7. Update `SUPABASE_URL` / `SUPABASE_ANON_KEY` in GitHub variables and
   `SUPABASE_DB_URL` in GitHub secrets, rebuild the apps, and share the new
   APK/installer. Old apps point to the old URL, so everyone must install the
   rebuilt app once.
8. Check: log in as owner, open Stock/Udhaar totals, make a small test sale.

If a full schema re-create is ever needed instead, `shopstock-public-full.sql`
contains the `public` schema + data; restore it into a fresh project with
`psql -f` (after `create extension if not exists pgcrypto; create extension if
not exists pg_net;`) and then apply steps 4–7.

### Free-tier survival

- `keepalive.yml` calls the REST API every 3 days so the project does not pause
  after 7 idle days (e.g. long shop closures). It needs `SUPABASE_URL` and
  `SUPABASE_ANON_KEY` repo variables.
- **GitHub can pause scheduled workflows after 60 days without repository
  activity.** Check the Actions tab occasionally; a manual **Run workflow** of
  *Weekly database backup* is a one-click backup, and any push to the repo
  resets the activity clock.
- Keep images compressed (the app already resizes to 1024 px + 256 px
  thumbnails) and delete replaced images; export and download backups before
  filling storage.

---

## 7. Importing the shop's current stock and udhaar

Prepare two CSV files (UTF-8, first row = headers; in Excel format phone numbers
as text so leading zeros stay):

**stock.csv**
```csv
name,category,price,cost,qty,low_stock,brand,compatible_models,condition,shelf_location,notes
Samsung A12 panel,Panels / Displays,3500,2800,4,2,Samsung,A12/A02s,new,Shelf 2,
iPhone 11 battery,Batteries,2500,1900,6,2,,,new,,
```

Only `name`, `price` and `qty` are required; `category` is created if missing;
`cost` defaults to 0; `low_stock` defaults to the shop setting; `condition`
defaults to `new`. Every product imports as a counted item (photos can be added
afterwards in the app). `price` = selling price, `cost` = buying price.

**udhaar.csv** (existing customers who owe money)
```csv
name,phone,amount
Kashif Ali,03001234567,4500
Nadia Bibi,03219876543,1200
```

Run on a computer with Node.js 18+:

```bash
cd GopangMobilesTracker
export SUPABASE_URL="https://tsttrdjemqvoilmwpdte.supabase.co"
export SUPABASE_ANON_KEY="<anon key>"
export OWNER_USER="owner"
export OWNER_PASSWORD="<owner password>"
node scripts/import_stock.mjs products stock.csv
node scripts/import_stock.mjs udhaar udhaar.csv
# Check the CSV files first without writing anything:
node scripts/import_stock.mjs products stock.csv --dry-run
```

The script signs in as the owner and calls the same RPCs as the app
(`save_product`, `save_customer_opening_balance`). Running the udhaar import
again with the same phone number updates that customer's opening balance
instead of duplicating them. Failed rows are listed at the end with the CSV
line number; fix and re-run just those rows. After importing, add product
photos from **Stock → product → Edit** at leisure.

## 8. Load test (before handover / after big changes)

`scripts/load_test.sql` fills a **throwaway/test** project with 2,000 products,
150 customers and 90 days of sales (~1,800 sales). Never run it on the live
shop project.

```bash
psql "$TEST_DB_URL" -v ON_ERROR_STOP=1 -v load_test_ok=yes -f scripts/load_test.sql
```

Then open the app against that test project and check: Stock grid scrolls
smoothly and search is instant, Home tiles/Sales list show history, Udhaar list
loads, and CSV export completes. Locally the same can be done on the Docker
Supabase stack (`supabase/local_seed.sh` first for an owner login).

## 9. Handover checklist (owner's accounts)

- [ ] Transfer the Supabase project to the owner's Supabase organisation/account
      and make the owner the organisation owner; remove/limit the developer's
      access to only what is agreed.
- [ ] Transfer the GitHub repository to the owner's account (or add the owner
      as admin and hand over credentials); keep the Actions secrets intact.
- [ ] Create the Firebase project under the owner's Google account (Spark
      plan); add the developer temporarily if help is needed.
- [ ] Give the owner the Android keystore file + passwords and the secrets
      list in their password manager.
- [ ] Download the latest backup artifact and store it with the owner.
- [ ] Run a practice restore once on a spare project.
- [ ] Walk through the cheat sheet with the owner and staff, and do one real
      shop day side-by-side.
- [ ] Update owner/employee passwords from any demo defaults; turn off
      "Remember me" on shared devices if the owner prefers.
