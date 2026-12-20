# ShopStock — operations guide

Everything here runs on free tiers with **no payment card on file**. This file
is for the developer and the shop owner: where each account lives, where
secrets are kept, how to release an update, and how to restore a backup.

> **Handover rule:** the shop owner should own the Supabase and GitHub
> accounts (or the credentials must be shared and documented in the owner's
> password manager). Nothing should live only in the developer's personal
> account.

---

## 1. Accounts and where things live

| Piece | Where it lives | Cost | Owner at handover |
|---|---|---|---|
| Database, logins, file storage, Edge Functions | Supabase project **shopstock** — ref `tsttrdjemqvoilmwpdte`, region **Mumbai (`ap-south-1`)**, URL `https://tsttrdjemqvoilmwpdte.supabase.co` | Free plan | Shop owner |
| App source, CI builds, backups | GitHub repo `abduljawad-ai/sales-inventory-manager` (branch `main`) | Free | Shop owner |
| Sale / low-stock alerts | Supabase Realtime → local notification inside the running admin app (Windows toast, Android notification) — no Firebase or push service | Free | — |
| App downloads | GitHub Releases of this repo — every build publishes the latest APK and Windows installer under fixed names; links also stored in `shop_settings` for the in-app update check | Free | Shop owner |
| Android release signing key | GitHub repo secrets + a backup copy of the `.jks` file with the owner | Free | Shop owner |

Live cloud accounts already created: admin `owner`, employee `ali` (created
through the Team screen can add more).

Supabase free-plan facts to re-check when needed: project **pauses after 7
idle days** (covered by the keep-alive workflow), no automatic backups
(covered by the backup workflow), limited database/storage/egress and 2 free
projects per organisation. GitHub Actions includes 2,000 free minutes/month on
private repos. Everything runs on Supabase (free plan) + GitHub Actions; no
Firebase account or other service is required.

---

## 2. Secrets (never in the repo)

No secret is written in this repository. Keep the developer handover copy in a
password manager; never commit `.env` files (they are git-ignored).

### GitHub repository **variables** (Settings → Secrets and variables → Actions → Variables)

| Variable | Value |
|---|---|
| `SUPABASE_URL` | `https://tsttrdjemqvoilmwpdte.supabase.co` |
| `SUPABASE_ANON_KEY` | Supabase anon (publishable) key |

The URL and anon key are compiled into the app with `--dart-define`. They are
public client identifiers, not admin secrets. No other repository variables
are needed.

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
| `SUPABASE_SERVICE_ROLE_KEY` | `manage-employee` | Injected automatically by Supabase — never copy into the app or repo |

No custom Edge Function secrets are needed (`NOTIFY_WEBHOOK_SECRET` and
`FIREBASE_SERVICE_ACCOUNT` were removed with the Firebase push code).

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

Migrations currently applied: `0001`–`0012` (0006 adds opening udhaar balances
and `save_customer_opening_balance`; 0007 removes the unused Firebase/FCM
`device_tokens` table and webhook triggers; 0008 adds customer records/CRUD,
saved-customer sale linking and `update_sale_customer`; 0009 adds unique phone
IMEI records, `phone_purchases`, buy-back and phone history; 0010 adds udhaar
reminder dates/notes and the extension log; 0011 adds EMI plans, installments,
down payments and oldest-first payment allocation; 0012 adds `installment_plans`
and `installments` to the Realtime publication so the admin Udhaar and customer
screens update live).

### Deploy Edge Functions

```bash
npx supabase@latest functions deploy manage-employee --use-api --yes
```

`manage-employee` keeps JWT verification on and itself checks that the caller
is an active admin. It uses Supabase's auto-injected service-role key; no
custom Edge secrets are required.

### Alerts (no webhooks)

There are no database webhooks and no `notify-admin` function. The admin app
keeps a Supabase Realtime connection open and shows its own local notification
when a new sale or low-stock crossing arrives while the app is running (§4).

---

## 4. How alerts work (Supabase only — no Firebase)

ShopStock does not use Firebase, FCM or any paid push service. The admin app
keeps a Supabase Realtime subscription open while it is running. When a new
sale or a low-stock crossing arrives:

- **Windows:** a toast appears whether the window is open or hidden in the
  system tray. Closing the window hides the app to the tray (right-click tray
  icon → Quit to fully exit). If the PC is off or the app is fully quit, no
  alert is shown.
- **Android:** a local notification appears while the admin is signed in and
  the app is open/connected in the background. Tapping it opens the sale or
  product. Android stops alerts when the phone fully closes/kills the app, so
  keep ShopStock open on the owner's phone during shop hours.
- **Udhaar due reminders:** while the admin app is running (Windows or Android),
  customers whose reminder/EMI date is today or overdue also show a local
  notification once per due date; tapping it opens their Udhaar page.

Only an **admin** login shows these alerts (employees never receive them).
Allow notifications for ShopStock when Android asks. On Chinese brands
(Xiaomi/Redmi, Vivo, Oppo, Realme, Infinix, Tecno), also allow **Auto-start**
and turn off **Battery optimisation** for ShopStock so Android keeps the app
connected longer. On Windows, check Settings → System → Notifications is on
for ShopStock and Focus Assist is off.

Nothing needs to be created or configured for alerts; they come from the same
Supabase project as the rest of the app.

---

## 5. Releasing an update

1. Bump the version in `app/pubspec.yaml` (`version: x.y.z+n`).
2. Commit and push to `main`.
3. GitHub → **Actions** → **Build ShopStock apps (APK + Windows installer)** →
   **Run workflow** on `main`.
4. The run also publishes a **GitHub Release** tagged `v<version>` (a repeat
   build of the same version gets `-build.<run number>`), marked **Latest**,
   with these fixed asset names:
   - `ShopStock-Android.apk`
   - `ShopStock-Setup.exe`
   - `ShopStock-Windows.zip`

   Because the names never change, these links always serve the newest build:

   ```
   https://github.com/abduljawad-ai/sales-inventory-manager/releases/latest/download/ShopStock-Android.apk
   https://github.com/abduljawad-ai/sales-inventory-manager/releases/latest/download/ShopStock-Setup.exe
   https://github.com/abduljawad-ai/sales-inventory-manager/releases/latest/download/ShopStock-Windows.zip
   ```

   The README download buttons use these links. The repository is private, so
   the links only open for GitHub accounts added to it — share the files
   directly with anyone outside. Run artifacts (`ShopStock-android-apk`,
   `ShopStock-windows-installer`, `ShopStock-windows-zip`) are still there for
   manual downloads. On-site checklist: `docs/windows-day.md`.
5. Point the in-app update check at the release links in `shop_settings`:

   ```sql
   update shop_settings
      set latest_version = '0.2.0',
          min_version    = '0.1.0',       -- raise to force older versions to update
          android_url    = 'https://github.com/abduljawad-ai/sales-inventory-manager/releases/latest/download/ShopStock-Android.apk',
          windows_url    = 'https://github.com/abduljawad-ai/sales-inventory-manager/releases/latest/download/ShopStock-Setup.exe'
    where id = 1;
   ```

   On launch the app compares its version with `latest_version` and offers a
   download link for the device's own platform (Android or Windows) if newer.
   If the installed version is below `min_version` and that platform has a
   download link, the dialog cannot be closed; if no link is set for that
   platform, the user is never trapped in a forced dialog.
6. Follow `docs/cheat-sheet.md` when installing on the shop's devices.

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
6. Deploy the `manage-employee` Edge Function (§3). No webhooks, push
   function or extra Edge secrets are involved.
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
- [ ] Give the owner the Android keystore file + passwords and the secrets
      list in their password manager.
- [ ] Download the latest backup artifact and store it with the owner.
- [ ] Run a practice restore once on a spare project.
- [ ] Walk through the cheat sheet with the owner and staff, and do one real
      shop day side-by-side.
- [ ] Update owner/employee passwords from any demo defaults; turn off
      "Remember me" on shared devices if the owner prefers.
