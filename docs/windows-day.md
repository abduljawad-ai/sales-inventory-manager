# ShopStock — Windows install-day runbook

Short checklist for the one session on the shop's Windows PC (and the owner's
Android phone). Full background is in `docs/ops.md`.

## Download from the latest green **Build ShopStock apps** run

- `ShopStock-android-apk` → `app-release.apk` (send to owner/employee phones)
- `ShopStock-windows-installer` → `ShopStock-Setup.exe` **and**
  `vc_redist.x64.exe` (the runtime fallback — keep both together)
- `ShopStock-windows-zip` → quick unzip-and-run copy (optional)
- Latest `shopstock-backup-<n>` artifact from **Weekly database backup** → keep
  a copy with the owner

## Before starting on the PC

- [ ] Say the login details out loud / have them handy: owner account on the
      PC, employee account on a phone (`ali` or a real employee created in
      **More → Team**).
- [ ] Open the app on the employee phone once; confirm Stock/Sell load.
- [ ] No push/Firebase setup is needed: alerts come from Supabase while the
      admin app is open/connected (see `docs/ops.md` §4).
- [ ] Decide with the owner what to do with the sample/test products and sales
      currently in the cloud (keep for training, or clean before real stock).
- [ ] Create one real saved customer, one used phone with IMEI, and one Udhaar
      sale with a reminder date to check the new V2 screens on the PC/phone.

## On the Windows PC (in order)

1. Copy `ShopStock-Setup.exe` and `vc_redist.x64.exe` to the PC (USB, WhatsApp
   or Drive).
2. Run `ShopStock-Setup.exe`. If Windows shows *"Windows protected your PC"*,
   click **More info → Run anyway**. Keep **Create a desktop icon** ticked.
   Installs per-user; no admin password needed.
3. Open **ShopStock** from the desktop/Start menu. Log in as the owner with
   **Remember me** on. Check Home tiles and Stock load.
4. **Only if the app does not start** and the error names `VCRUNTIME140.dll`
   or `MSVCP140.dll`: run `vc_redist.x64.exe` once (needs an administrator
   password), then open ShopStock again.
5. **More → Settings:** set the shop name and check **Default low-stock level**.
6. **Windows alerts:** Windows Settings → System → Notifications → turn
   **ShopStock** on; turn **Focus assist** off (or allow notifications).
   - Make a test sale from the employee phone while the PC app is open →
     Windows toast appears and the sale shows in the Home feed within ~2 s.
     Click the toast → sale detail opens.
   - Close the window with **X** → app stays in the system tray. Make another
     test sale → toast still appears. Click the tray icon → window returns.
     Right-click tray icon → **Quit** → process ends fully.
7. **More → Start with Windows** switch on. Confirm the startup entry:
   `reg query HKCU\Software\Microsoft\Windows\CurrentVersion\Run /v ShopStock`
   points to the installed `shopstock.exe`. If the owner agrees, sign out/in
   once (or restart) and confirm ShopStock is open after login.
8. **Offline sale:** on the employee phone turn airplane mode on → Sell →
   checkout → **My sales** shows **Waiting for internet**. Turn internet back
   on → sale sends itself once; PC feed/toast updates; stock drops once.
9. **Android alerts (Supabase only):** log in as the owner on the Android
   phone and keep ShopStock open. Make a sale from the employee phone → the
   owner's phone shows a notification; tap it and the sale opens. Low-stock
   alert fires once when the count crosses the limit. Fully closing the Android
   app stops phone alerts (expected — there is no push service).
10. **V2 checks:** More → Customers (add/search/open a customer); More → Phone
    history (search an IMEI); Stock → add a used phone with IMEI and seller
    (and try adding the same sold IMEI again to see buy-back); New sale on both
    Home (owner) and Sell (employee) with saved/typed/Unknown customer; Udhaar
    customer page (Call/WhatsApp, Extend date, Customer paid with payment date,
    EMI plan schedule and edit controls).
11. **Export:** More → Export → Stock CSV saves and opens.
12. **Upgrade check:** run `ShopStock-Setup.exe` again over the installed copy
    → finishes without error and the owner is still logged in. (Quit the app
    from the tray first if it is running.)
13. Leave the app open or in the tray if the owner wants PC alerts during shop
    hours. Walk through `docs/cheat-sheet.md` with the owner and staff.

## After the session

- [ ] Import the shop's real stock/udhaar CSV from the owner's laptop
      (`docs/ops.md` §7): dry-run first, then real import.
- [ ] Update `shop_settings.latest_version` / `min_version` and download URLs
      once the APK and installer have a lasting share link (`docs/ops.md` §5).
- [ ] Note anything that failed on the PC so it can be fixed before the first
      full shop day.
