# ShopStock — one-page cheat sheet

Keep this near the shop counter. Words in **bold** are buttons or labels you
will see on screen.

## First time on each device

- **Windows PC:** open `ShopStock-Setup.exe`. If Windows says *“Windows
  protected your PC”*, click **More info**, then **Run anyway**. That happens
  once because the app is not signed. Follow the installer, then open
  **ShopStock** from the desktop or Start menu. If ShopStock does not start
  and says a Microsoft Visual C++ file is missing, run `vc_redist.x64.exe` from
  the same setup files once, then open ShopStock again.
- **Android phone:** open the APK file sent by the owner. If Android asks,
  allow **Install unknown apps** for the app you opened it from (Files /
  WhatsApp / Chrome), then tap **Install**. If it says **App not installed**
  because an older demo copy of ShopStock is on the phone, first check **My
  sales** for any **Waiting for internet** sales, then uninstall the old copy
  and install this APK again.
- Open the app, enter your **username** and **password**, tap **Log in**.
  Leave **Remember me** on for your own phone/PC.

## Every day — selling

1. On the employee app you start on **Sell** (the other tabs are **My sales**
   and **Account**). Tap **New sale** (or pick products first). On the owner
   app, tap **New sale** on **Home**.
2. The **New sale** window shows the top 10 products (the ones you sell most)
   with a search box and category chips above them — search to reach any other
   part. Tap a product once to add it; tap it again to add another. Edit the
   price and quantity in the list below the products.
3. **Customer** and **Payment** are short rows at the top. Tap **Select** to
   pick a customer (the most frequent buyers are listed first, with search),
   and tap **Payment** to choose **Cash**, **JazzCash**, **Easypaisa**,
   **Bank Transfer**, or **Udhaar (pay later)**. Cash is used if you leave it.
4. For **Udhaar** you must pick a saved customer. The owner can add a new
   customer from the customer picker.
5. The number of items and the total sit at the bottom. Tap **Complete sale**.
   You will see **Sale saved** with the total.

If the internet is down, the sale is still saved on the phone and shows
**Waiting for internet** in **My sales**. It sends itself when the internet
comes back. If something needs attention it shows **Needs fixing** — tell the
owner and do not delete it unless the owner says so.

If the customer was not chosen correctly, the owner can open the sale and tap
**Update sale** / **Edit customer**. An employee can fix the customer on their
own non-Udhaar sale.

## Used phones and phone history

- The owner adds a used phone with **This is one used phone** switched on and
  types its **IMEI / phone ID** (required and unique). Pick who it was **bought
  from** or leave it as **Old stock / seller not recorded**.
- If that IMEI was already sold before, the app opens **Buy this phone back** so
  the same phone returns to stock with its full history.
- Open a used phone or **More → Phone history** to search by IMEI or model and
  see every purchase, buy-back and sale (with profit for the owner).

## Udhaar (pay later)

- Choose **Udhaar (pay later)** and a saved customer at checkout. The full
  amount (less any down payment for an EMI plan) goes on their Udhaar.
- The owner can add a **next reminder date** and note on a Udhaar sale. On the
  **Udhaar** screen use the filter buttons (**Overdue**, **Due today**, **Due
  soon**, **No date**) to see who to chase first.
- Tap a customer to open their page: **Customer paid**, **Call** or **WhatsApp**
  (opens a ready message in WhatsApp — you press send). **Extend date** changes
  the next reminder and keeps a small history log of previous dates.
- **Customer paid:** enter the amount, choose the **payment date** (today by
  default; change it when recording an old payment), choose the payment method
  and save. The **Owes** balance drops straight away.
- **Payment plans (EMI):** on a Udhaar sale the owner can switch on **Set up
  monthly payments**, enter a down payment (optional), number of monthly
  payments and first payment date. The customer page shows the full schedule
  with **Paid early / On time / Paid late** tags. Unpaid dates and amounts can
  be edited; the last unpaid payment adjusts automatically. Use **Move all
  unpaid dates** to push every unpaid date by a number of days.
- A sale with EMI payments already taken cannot be cancelled until the refund
  is handled by the owner.

## For the owner — admin app

Navigation is **Home · Stock · Sales · Udhaar · More** (bottom bar on Android,
left side on Windows). The green/orange/red Wi-Fi signal in the header shows
whether the app is connected and syncing. On Windows, tap **Minimize menu** /
**Expand menu** at the top of the left side to switch it between the full menu
and a compact icon bar; ShopStock remembers your choice.

**Account (both apps):** tap your name/initials in the header or left side,
or open **Account** (employee) / **More → Account settings** (owner) to change
your own password or **Log out**. The owner also has **Log out** at the bottom
of **More**. After logging out, sign in again with the other account if needed.

- **Home:** today's sales, number of sales, today's profit, low-stock items and
  total Udhaar owed. New sales appear in the live feed below; tap one to see
  details (items, buying price, profit, who sold it).
- **Stock:** search or filter by category, **Low stock**, or **Hidden**. Tap a
  product to see it, then **Edit**, **Add stock / Fix count**, or **Hide
  product**. Tap **+ Add product** to add a new one — take a photo, fill name,
  category, selling price, buying price, how many in stock, and save. Used
  phones also need a unique IMEI / phone ID and can be bought back later.
- **Sales:** filter by today / this week / this month / all, by employee, or by
  payment method. Tap a sale to see items and profit. The owner can change the
  customer with **Update sale** and open the customer profile or phone history
  from the sale. If a sale was a mistake, tap **Cancel sale**, type the reason
  and confirm. Stock and Udhaar go back to what they were (EMI sales with
  payments must be refunded first).
- **More → Customers:** search and open customer records (name, phone, CNIC,
  address, email, notes), see balance, all sales, payments, phones and payment
  plans, add or edit a customer, or delete one only when it has no history.
  Customer data is visible to the owner only.
- **More → Phone history:** search used phones by IMEI, model or brand and see
  the complete purchase / buy-back / sale timeline.
- **More → Team:** add an employee (name, username, password), reset a
  password, or turn their access on/off. A turned-off employee cannot log in
  to do anything. The owner account cannot be turned off.
- **More → Settings:** change shop name, default low-stock level, categories
  and payment methods (keep the Udhaar method on).
- **More → Export:** save CSV files of **Stock**, **Sales** (choose dates) or
  **Udhaar** to share/print/keep as a backup.
- **More → Check for update:** checks for a newer app version. If the owner
  set a required update, the app will ask you to update before continuing.
- **More → Start with Windows** (Windows only): switch on to open ShopStock
  automatically when the PC turns on.

## Alerts on the owner's phone / PC

- **Android (owner's phone):** while ShopStock is open (it can be in the
  background), it shows a notification for every new sale, when an item's
  stock gets low, and when a customer's Udhaar reminder/EMI date is today or
  overdue. Allow notifications when asked. If the app is fully closed, phone
  alerts pause until it is opened again. On some phones (Xiaomi/Redmi, Vivo,
  Oppo, Realme, Infinix, Tecno) also allow **Auto-start** and turn **Battery
  optimisation** off for ShopStock so Android keeps it connected.
- **Windows:** a toast appears at the corner of the screen for new sales, low
  stock and due Udhaar reminders while ShopStock is open. Closing the window
  hides the app to the system tray (bottom-right of the taskbar) so it can
  still show alerts — **click the tray icon** to bring it back, or
  **right-click → Quit** to close it fully. If no toast appears, check Windows
  Settings → System → Notifications is on for ShopStock and Focus assist is
  off.

## Good habits

- Keep the phone charged and connected to the internet during shop hours.
- Do not uninstall or clear app data on a phone that has **Waiting for
  internet** sales in **My sales**.
- If something looks wrong: ask the owner to cancel the sale and enter it
  again. Employee sales cannot be cancelled by employees.
- The owner can export CSVs any time as an extra backup. The system also saves
  a full backup every week automatically.
- For help, contact the person who gave you ShopStock.
