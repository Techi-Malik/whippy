# Whippy Bois Loyalty Program — How It Works (Client Guide)

## Overview
The Whippy Bois loyalty program rewards customers for repeat visits. When a driver delivers to a customer, they scan the customer's QR code. After a set number of visits, the customer earns a free product. Everything is controlled by the admin from the web dashboard — no manual tracking needed.

---

## What the Customer Sees (Customer App)

### 1. Loyalty Card (Rewards Tab)
- Every customer has a **unique QR code** in the Rewards tab.
- The card shows: **Customer name**, **Member status**, **Total visits**, and the **QR code**.
- A **progress bar** displays visits toward the next reward (example: "2 of 3 visits — 1 more visit to Free Ice Cream").
- **Referral code** at the bottom — when a friend signs up with this code and makes their first visit, **the referrer gets 1 bonus visit** and **the new customer starts with 2 visits**.

### 2. My Vouchers
- Admins can issue vouchers (amount off, percentage off, or free product).
- Vouchers appear here with status: **Active**, **Used**, or **Expired**.
- Customer shows the voucher QR to the driver to redeem.

### 3. Driver Schedule
- When a driver sets a route (street + time window), it appears automatically in **Rewards → Driver Schedule**.
- Shows: **Street name**, **Time window**, **Driver name**, **Date**, and **Status** (Scheduled / Arriving / Completed).

### 4. Alerts (Notifications)
- **Route notification**: "malik will be on Amphitheatre Parkway between 2:00 PM to 2:30 PM" — sent the moment the driver starts the route.
- **Proximity alert**: "malik is 0.0 Meters away from Amphitheatre Parkway. Come outside now!" — appears automatically when the driver is physically near the customer's saved street.
- **Voucher issued**: "£10 OFF is waiting for you. Show the QR to your driver."
- **Reward ready**: "You did it! Show your loyalty card to claim your free product."
- **Reward claimed**: "Your treat is ready to enjoy."

---

## What the Driver Does (Driver App)

The driver has **three main functions** in the bottom navigation:

### 1. Scan & Serve (Scan Tab)
**Two modes at the top:**

**Customer QR (Loyalty Mode)**
- Scan the customer's loyalty QR code, or type their ID manually.
- **First scan of the day** → "Visit counted" + progress updates.
- **Visit completes the cycle** (e.g., 3rd of 3) → **"Reward unlocked! Free Ice Cream is now ready for malik."** with a **"Mark free product given"** button.
- **Duplicate scan same day** → **"Already counted today — One visit per day is allowed. Next visit counts after midnight."**
- Customer inactive or program paused → clear error message.

**Voucher QR (Voucher Mode)**
- Scan a voucher QR or type the code (e.g., `WB-55HBUU`).
- Valid + active → **"Voucher redeemed — £10 OFF applied."**
- Already used / expired / invalid → error with reason.

### 2. Route & Timing (Schedule Tab)
- **Select street** from dropdown (shows all streets that have customers).
- **Set date** (defaults to today) and **time window** (From / To).
- Tap **"Notify customers & start route"** → saves the slot, creates an active route, and pushes notifications to **every customer on that street**.
- **Active time slots** list shows current routes with a **Finish** button to complete early.
- **Dropdown fix**: selecting a street now persists even after changing the time picker (previously it reset to the first item).

### 3. Alerts
- Shows proximity alerts for nearby customers and route confirmations.

---

## What the Admin Controls (Web Admin → Loyalty & Rewards)

### Settings Tab
- **Required visits** — how many visits to earn the free product (e.g., 2, 3, 5…).
- **Free product name** — what the reward is called (e.g., "Free Ice Cream").
- **Program active toggle** — pause/resume the entire program instantly.
- Changes take effect immediately for all users.

### Vouchers Tab
- **Create voucher**: title, description, type (Amount off / Percentage off / Free product), value, minimum spend, expiry date, active toggle.
- **Issue to customer**: search by email/name, tap **Issue** → generates a unique code (e.g., `WB-SN7ZCQ`), sends notification to customer, increments issued count.
- List shows: title, code, status (Live / Paused / Expired), issued count, redeemed count.
- Tap a voucher to **Pause/Resume**, **Delete**, or **Re-issue**.

### Activity Tab
- Full audit log: visits counted, rewards unlocked, rewards claimed, vouchers issued/redeemed, referral bonuses, route starts/completions.
- Filterable by date, type, customer, driver.

---

## Key Rules (How It Actually Works)

| Rule | What Happens |
|------|--------------|
| **1 visit per day** | A customer can only be scanned once per calendar day. Duplicate scans are blocked with a clear message. |
| **Cycle resets on reward** | When the required visits are reached, a reward is created and the **cycle visits reset to 0** (total visits keep accumulating). |
| **Referral bonus** | New customer's **first scan** gives them **2 visits** (instead of 1) and the referrer gets **1 bonus visit**. Both can trigger rewards. |
| **Driver must be online** | Scanning and route creation only work when the driver is logged in and online. |
| **Street matching** | Route notifications only go to customers whose saved street matches the driver's selected street. |
| **Proximity alerts** | Fire automatically when a driver's live location is near a customer's saved street (requires location permission). |
| **Voucher codes** | Format `WB-XXXXXX`. Case-insensitive. Single-use (status changes to Used after scan). |
| **Data persistence** | All scans, rewards, vouchers, routes, and notifications are stored in Firestore with server timestamps. |

---

## Example Walkthrough (What You Can Demo Live)

1. **Admin** opens Loyalty Settings → sets **Required visits = 3**, Free product = "Free Ice Cream" → Save.
2. **Admin** creates a **"20 OFF" voucher** (£20 off, no minimum spend, no expiry) → Issues to customer `malikforaptech@gmail.com`.
3. **Customer** opens app → **Rewards** shows: QR card, **2/3 visits**, referral code, the new **£20 OFF voucher (Active)**, and **no driver schedule yet**.
4. **Driver** logs in → **Schedule** → selects **Amphitheatre Parkway**, sets **2:00 PM – 2:30 PM** → taps **Notify customers & start route**.
5. **Customer** receives **route notification** instantly. **Rewards → Driver Schedule** now shows "Amphitheatre Parkway — SCHEDULED — 2:00 PM – 2:30 PM — malik".
6. **Driver** arrives → **Scan** → types customer ID → **"Visit counted — 3/3 — Free Ice Cream is now ready for malik"** → taps **Mark free product given**.
7. **Customer** gets **"Reward ready"** notification. **Rewards** now shows **3/3 visits** and the reward as claimed.
8. **Driver** scans same customer again → **"Already counted today"**.
9. **Driver** switches to **Voucher mode** → scans `WB-...` → **"Voucher redeemed"**. Customer's voucher status changes to **Used**.
10. **Admin** checks **Activity** → sees the visit, reward unlock, reward claim, voucher redeem, and route start all logged with timestamps.

---

## What's Built and Working Right Now

✅ Customer QR card with live progress  
✅ Driver scan (loyalty + voucher) with duplicate protection  
✅ Reward unlock & "Mark free product given"  
✅ Admin config change (visits, free product, pause/resume)  
✅ Voucher create → issue → redeem  
✅ Driver route scheduling with **dropdown fix** (selection persists)  
✅ Route start → customer notifications (route + proximity)  
✅ Full activity audit trail  

The loyalty program is **complete, tested, and ready for production use**.