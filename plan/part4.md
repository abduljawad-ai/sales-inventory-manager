## 13. UX spec

### Design rules (apply to every screen)
1. Big tap targets, large readable text (min 16 sp body, 48 dp targets), high contrast, light theme default + dark theme.
2. Photo-first: products are recognized by picture, name second.
3. One primary action per screen. No settings sprawl. No dashboards full of charts.
4. Money shown as `Rs 3,500` (thousands separators, no decimals unless non-zero).
5. Every list updates live. No pull-to-refresh needed (still allowed).
6. Android: bottom navigation. Windows: left rail + wider grid. Same screens, responsive layout.
7. Strings in ARB files from day one (English first; Urdu can be added later without refactor).
8. Times stored UTC, shown in shop timezone (default Asia/Karachi). "Today" = shop-timezone midnight to midnight.
9. **Plain words.** Short, everyday English. No technical terms, no codes in error messages. Use the wording guide below for every label, button and message.

### Wording guide (what the screen says)

| Say this on screen | Not this |
|--------------------|----------|
| Stock | Inventory |
| Home | Dashboard |
| Selling price | Sale price / list price |
| Buying price *(admin only)* | Cost price |
| How many in stock | Quantity |
| Warn me when stock is below | Low-stock threshold |
| This is one used phone | Track mode: unit |
| Add stock | Restock |
| Fix stock count | Adjust stock |
| Hide product | Deactivate |
| Cancel sale | Void sale |
| Udhaar (pay later) | Credit |
| Customer paid | Record payment |
| Owes / Balance | Outstanding receivable |
| Waiting for internet | Pending / queued |
| Needs fixing | Needs attention |
| Sold below price | Discount variance |
| "No internet. Showing saved items." | "Offline mode" |
| "Not enough stock for Samsung A12 panel (2 left)." | "insufficient stock" |

Internal names (table names, RPC names such as `void_sale`) stay as they are; only on-screen text follows this guide.

### Login
Username + password (the app appends `@shop.local`). "Remember me" on by default. Role decides which app shell opens. If the owner has turned the account off, sign-in shows "This account is turned off. Ask the owner." and signs out.

### Employee app — 2 tabs
**1. Sell (home)**
- Search bar (always visible, searches name/brand/compatible models, instant, local) + category chips + "In stock" toggle on by default
- Product grid: thumbnail, name, price, stock badge (red when 0, amber when low). Tap = add to cart
- Bottom bar appears when cart has items: `Cart (2) · Rs 4,500 →`
- **Checkout sheet:** line items with number stepper and editable price → Payment method chips (default Cash; **Udhaar (pay later)** appears from Demo 2) → Customer name (optional) → Customer phone (optional) → Note (optional) → big **Confirm sale** button
- When **Udhaar** is chosen: customer name and phone become **required**, with a short line "Name and phone are needed for udhaar."
- Success: green check + "Sale saved", returns to grid with cart cleared

**2. My sales**
- Today's sales by this employee: time, items, total, payment method, ⏳ *Waiting for internet* badge (Release milestone)
- Tap → detail (read-only). Mistakes are reported to the admin, who can cancel the sale

### Admin app — bottom nav (Android) / left rail (Windows)
Items: **Home · Stock · Sales · Udhaar** *(Demo 2)* **· More**

**1. Home**
- Tiles: Today's sales (Rs), Number of sales, Today's profit, Low-stock items (tap → filtered stock), **Udhaar owed (Rs)** *(Demo 2)*
- **Live activity feed**, newest first, animates in: "Ali · 2 items · Rs 4,500 · Cash · 3:42 PM" (+ "Sold below price" chip if sold under list price). Tap → sale detail
- Small split: by payment method, by employee (today)

**2. Stock**
- Grid/list toggle, search, category chips, "Low stock" filter, "Hidden" filter
- Tap → product detail: big photo, fields, stock history (last 20 changes), buttons **Edit**, **Add stock / Fix count**, **Hide product**
- Floating **+ Add product**

**3. Add / Edit product** (one scrolling screen, no wizard; opened from Stock)
- Big photo box at top (camera / gallery)
- Name\* · Category\* (chips) · Selling price\* · Buying price · How many in stock\* (first time only) · Warn me when stock is below (default 2)
- "More details" collapsed: brand, compatible models, condition (new/used/refurbished), shelf location, notes
- Toggle **This is one used phone** → hides quantity (fixed 1), shows IMEI field (optional)
- Buttons: **Save** · **Save & add another** · **Copy last product** (copies fields, clears photo/IMEI)

**4. Sales** *(list + Cancel sale arrive in Demo 2)*
- Reverse-chronological list, filters: date range, employee, payment method
- Detail: items, prices, buying price + profit (admin only), customer, note, who/when, **Cancel sale** (asks for reason, confirms)

**5. Udhaar** *(Demo 2)*
- Top line: total owed by all customers. List of customers who owe money, biggest balance first; search by name or phone
- Tap a customer → name, phone, balance, history (udhaar sales and payments, newest first), **Call** button, big **Customer paid** button (amount, payment method, optional note, confirm)
- The amount cannot be more than what the customer owes

**6. More**
- **Team:** add employee (name, username, password), turn access on/off, reset password *(Demo 2)*
- **Settings:** shop name, categories, payment methods, default low-stock level *(Demo 2)*
- **Export:** Stock CSV, Sales CSV (date range), Udhaar CSV *(Demo 2)*
- **App:** version, check for update *(Release)*

## 14. Project structure

```
shopstock/
├── app/                              # Flutter project
│   ├── lib/
│   │   ├── core/                     # supabase client, theme, router, formatters, connectivity
│   │   ├── features/
│   │   │   ├── auth/
│   │   │   ├── inventory/            # list, detail, add/edit, image pipeline (screen name: "Stock")
│   │   │   ├── sales/                # sell grid, cart, checkout, my sales, offline queue (Release)
│   │   │   ├── dashboard/            # tiles + live feed
│   │   │   ├── udhaar/               # customers, balances, payments (Demo 2)
│   │   │   ├── team/
│   │   │   ├── settings/             # incl. export + update check
│   │   │   └── notifications/        # FCM (Android), toast + tray (Windows) (Release)
│   │   └── shared/widgets/
│   ├── l10n/                         # ARB files
│   └── test/
├── supabase/
│   ├── migrations/                   # 0001_init.sql, 0002_rls.sql, 0003_rpcs.sql, 0004_udhaar.sql …
│   ├── functions/
│   │   ├── notify-admin/
│   │   └── manage-employee/
│   └── seed.sql
├── .github/workflows/                # keepalive.yml, backup.yml, release.yml
└── docs/plan.md
```

**Packages (suggested):** `supabase_flutter`, `flutter_riverpod`, `go_router`, `cached_network_image`, `image_picker` (mobile), `file_picker` (desktop), `image` (resize), `firebase_core` + `firebase_messaging` (**Android only**, guard by platform; Release), `flutter_local_notifications` (Android), `local_notifier` (Windows), `tray_manager` + `window_manager` (Windows), `connectivity_plus`, `package_info_plus`, `intl`, `csv`, `share_plus`, `url_launcher`.

