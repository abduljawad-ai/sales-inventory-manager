<div align="center">

<img src="https://capsule-render.vercel.app/api?type=waving&color=0:12303b,100:f0a500&height=180&section=header&text=Sales%20%26%20Inventory%20Manager&fontColor=ffffff&fontSize=38&fontAlignY=38&desc=Know%20your%20stock.%20Track%20every%20sale.&descAlignY=60&descSize=18" alt="Sales & Inventory Manager" width="100%">

<br>

**A simple, free app for phone shops and spare-parts stores.**
Add your products with photos, record sales in seconds, and see your stock live on your Windows PC or Android device.

<br>

[![Download for Android](https://img.shields.io/badge/Download-Android-3DDC84?style=for-the-badge&logo=android&logoColor=white)](https://github.com/abduljawad-ai/sales-inventory-manager/releases/latest/download/ShopStock-Android.apk)
[![Download for Windows](https://img.shields.io/badge/Download-Windows-0078D4?style=for-the-badge&logo=windows&logoColor=white)](https://github.com/abduljawad-ai/sales-inventory-manager/releases/latest/download/ShopStock-Setup.exe)

![Free](https://img.shields.io/badge/price-free-1a7f5a?style=flat-square)
![Platforms](https://img.shields.io/badge/platforms-Windows%20%7C%20Android-12303b?style=flat-square)
![Built with Flutter](https://img.shields.io/badge/built%20with-Flutter-02569B?style=flat-square&logo=flutter&logoColor=white)
![Powered by Supabase](https://img.shields.io/badge/powered%20by-Supabase-3ECF8E?style=flat-square&logo=supabase&logoColor=white)
![Last release](https://img.shields.io/github/v/release/abduljawad-ai/sales-inventory-manager?style=flat-square)

</div>

---

## Screenshots

<div align="center">

| New sale | Products | Admin dashboard |
|:---:|:---:|:---:|
| <img src="docs/screenshots/new-sale.png" width="220" alt="New sale screen"> | <img src="docs/screenshots/products.png" width="220" alt="Products screen"> | <img src="docs/screenshots/dashboard.png" width="220" alt="Admin dashboard"> |

</div>

## What it does

Built for shops that sell used phones and phone parts: screens, glass, motherboards, batteries, cameras, charging jacks, headphone jacks and more.

It runs as a **Windows desktop app** and an **Android app**, both made from one codebase, so the counter PC and everyone's phone always show the same data.

**The owner (Admin) can:**
- Add and edit products with photos
- See stock and sales update live
- Get an instant notification when a sale is made
- See every sale: what was sold, who bought it, how it was paid, and who sold it

**Employees can:**
- Make a sale in a few taps: pick the customer, pick the payment method, tap the products
- Choose a regular customer from a short list, or leave it as Unknown for walk-ins
- Pay by Cash (the default), Easypaisa, JazzCash, bank transfer, or credit

## How it works

1. **Owner adds products.** Name, price, stock and a photo.
2. **Employee records a sale.** Customer, payment, products, done.
3. **Owner sees it instantly.** On their phone or PC, no refresh needed.

## Get started

1. Tap the button at the top of this page — **Android** or **Windows** — and the newest version downloads straight away.
   - **Android:** the `.apk` file. Open it on your phone and allow "Install from this source" if asked.
   - **Windows:** the `.exe` installer. Run it and follow the steps.
2. Open the app and sign in with the account your shop owner gave you.

Prefer to look around first? All builds, including a Windows `.zip` that needs no installer, are on the [**Releases**](https://github.com/abduljawad-ai/sales-inventory-manager/releases) page.

## Set it up for your shop

Every shop uses its own private database, so your data is never mixed with anyone else's. This takes about 10 minutes and costs nothing.

1. Create a free account at [supabase.com](https://supabase.com) and start a new project.
2. Run the setup script from [`supabase/schema.sql`](supabase/schema.sql) in the Supabase SQL editor.
3. Open the app's settings and paste in your **Project URL** and **anon key**.
4. Create the first admin account, then add your employees.

> Only use the **anon** key in the app. Never paste your **service_role** key anywhere in the app.

<details>
<summary><b>For developers</b></summary>

<br>

```bash
git clone https://github.com/abduljawad-ai/sales-inventory-manager.git
cd sales-inventory-manager
flutter pub get
# add your Supabase URL and anon key to the config file, then:
flutter run -d windows      # run on Windows
flutter run -d android      # run on a connected Android device
flutter build windows       # build the Windows app
flutter build apk --release # build the Android APK
```

Built with [Flutter](https://flutter.dev), so other platforms (iOS, macOS, Linux, web) can be added from the same codebase.

Roles (`admin`, `employee`) are enforced in the database with Row Level Security, not just in the UI. See the `docs/` folder for the structure and build steps.

</details>

## Questions

<details>
<summary><b>Is it really free?</b></summary>
Yes. The app is free, and Supabase's free plan is enough for a small shop.
</details>

<details>
<summary><b>Which devices does it run on?</b></summary>
Windows PCs and Android phones or tablets. Because it is built with Flutter, other platforms can be added later.
</details>

<details>
<summary><b>Does it need internet?</b></summary>
Yes. Stock and sales are shared live between the owner and employees, so everyone needs a connection.
</details>

<details>
<summary><b>Can employees change products or prices?</b></summary>
No. Employees can only make sales. Only the admin can add or edit products.
</details>

<details>
<summary><b>Can I sell to a customer who isn't saved?</b></summary>
Yes. Leave the customer as Unknown, or add a new customer right from the sale screen.
</details>

## Help and feedback

Found a problem or have an idea? [Open an issue](https://github.com/abduljawad-ai/sales-inventory-manager/issues/new) and describe what happened.

If this app helps your shop, a ⭐ on this repo helps other shop owners find it.

## License

Released under the [MIT License](LICENSE).

<div align="center">
<br>
<sub>Sales & Inventory Manager. Know your stock. Track every sale.</sub>
</div>
