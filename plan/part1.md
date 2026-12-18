# ShopStock — Inventory & Sales Tracker (working name)

**Plan v1.1 · 2026-12-18** — v1.0 plus the owner's decisions from the review session (see section 0)
**Client:** small shop selling used mobile phones and spare parts (motherboards, charging jacks, batteries, panels, glass, etc.)
**Team using it:** 1 owner (admin) + 2–3 employees
**Platforms:** Android app + Windows app (same codebase)
**Hard constraint:** total running cost = $0, no payment card required anywhere

---

## 0. Decisions confirmed by the owner (2026-12-18)

| # | Decision | Where it changes the plan |
|---|----------|---------------------------|
| D1 | **Demo 1 = photos + selling + live admin view.** Everything else comes after the client has seen it | Section 15 (milestones) |
| D2 | Used phones are tracked as **one unit each**, IMEI optional. Parts are counted by quantity | Section 7 (unchanged) |
| D3 | Demo delivery: **Android APK + Windows exe**, same codebase. For the demo the Windows app can be a plain zipped folder; the installer comes at release | Section 17 |
| D4 | Buying stock = admin **adds the product with a buying (cost) price**, or uses "Add stock". No separate Buy screen in v1 | Section 2, section 22 |
| D5 | **Udhaar ledger is IN v1**, built right after Demo 1 (as Demo 2). **Only the admin** records that a customer paid back | Sections 2, 3, 7b, 9, 13, 15 |
| D6 | Employees **can change the price** while selling. Sales below list price are flagged to the admin | Section 9 (unchanged) |
| D7 | **English only** for now, with **simple, non-technical wording** everywhere on screen | Section 13 (wording guide) |

**Build order in one line:** Demo 1 (sell + live view) → Demo 2 (udhaar + admin extras) → Release (push alerts, offline selling, hardening).

---

## 1. Goals

| # | Goal | How we know it's met |
|---|------|----------------------|
| G1 | Open the app → see stock instantly, with photos | Stock grid visible < 2 s after launch on a normal connection |
| G2 | Owner adds a product fast | Photo + name + price + qty saved in < 30 s |
| G3 | Employee records a sale with minimum effort | ≤ 3 taps + 1 confirm; < 15 s end to end |
| G4 | Owner sees everything live | New sale appears on admin screen < 2 s; Android push < 10 s (push arrives at the Release milestone) |
| G5 | Free | Stays inside free tiers (section 5); no card on any account |
| G6 | Dead simple | No screen, setting or feature that is not listed in this plan; simple everyday words on every screen |
| G7 | Owner knows who owes money | Udhaar screen shows every customer's balance; recording a payment takes < 15 s *(from Demo 2)* |

## 2. Scope

### In v1
- Product catalog with photos, categories, price, quantity, low-stock level
- Used phones tracked as individual units (optional IMEI); parts tracked by quantity
- Buying stock: admin adds a product with its buying price, or adds stock to an existing product
- Admin app: dashboard (live), stock management, sales list, cancel (void) sale, team, settings, CSV export
- Employee app: sell screen, "my sales", read-only stock view
- Optional fields on a sale: customer name, customer phone, note. Required: payment method
- **Udhaar ledger *(built right after Demo 1)*:** sell on credit to a customer, see who owes how much, admin records each payment, full history per customer
- Realtime updates everywhere; push notification to admin's Android phone(s) on every sale and on low stock *(Release milestone)*
- Cost price + profit visible to admin only
- Stock history (audit trail) for every quantity change
- Sales queue locally when internet drops, sync when back *(Release milestone)*

### Out of scope for v1 (do NOT build)
- Barcode/QR scanning, receipt printing, invoices/PDF
- Customer logins (customers never use the app), supplier/purchase orders, a separate "Buy" screen
- Multi-shop, multi-currency, tax
- Web version, iOS, Play Store publishing
- Reports beyond the dashboard + CSV export

## 3. Roles and permissions

| Action | Admin | Employee |
|--------|:-----:|:--------:|
| View products, photos, stock, sale price | ✅ | ✅ |
| See cost price / profit | ✅ | ❌ |
| Add / edit / hide products, upload photos | ✅ | ❌ |
| Add stock / fix stock count | ✅ | ❌ |
| Record a sale (price can be changed; below-list is flagged) | ✅ | ✅ |
| Sell on udhaar (needs customer name + phone) *(Demo 2)* | ✅ | ✅ |
| View sales | all | own only |
| Cancel (void) a sale | ✅ | ❌ |
| See udhaar list and customer balances *(Demo 2)* | ✅ | ❌ |
| Record that a customer paid back *(Demo 2)* | ✅ | ❌ |
| Manage employees, categories, payment methods, settings | ✅ | ❌ |
| Live feed + push notifications | ✅ | ❌ |
| Export CSV | ✅ | ❌ |

