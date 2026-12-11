# HIRAFY (SAN3A) — Complete Figma Design Analysis

- **Figma File Key**: `Yso3ghogURObxKBZS0zUBa` (Duplicated from `3MNhN5KwNlLsCCVr0HdcF4`)
- **Connected Account**: `kareem ali` (`kareem123456789p@gmail.com`)
- **Pages Inspected**:
  1. `Cover` (`900:285`) — 1 frame (`Cover 1`)
  2. `Screens` (`33:444`) — 149 top-level mobile frames (`390x844`, plus scrollable frames up to `1400px` height)
  3. `Components` (`94:920`) — 31 reusable UI components & icons

---

## 1. Design Structure & Language Coverage

The `Screens` page contains **149 frames** organized into **bilingual pairs (English & Arabic)** across **two primary user roles**:
- **Customer (Client)**: Browses categories/providers, searches, sets service budgets, creates bookings, tracks orders, chats/calls providers, views invoices/history, manages profile/addresses, and contacts support.
- **Service Provider (Craftsman / San3a)**: Registers, chooses craft, uploads National ID + selfie for verification, sets work area & coverage radius, toggles Online/Offline availability, accepts/declines requests, navigates to client, marks arrival, runs job timer with proof-of-work photo & spare parts, generates invoice, tracks wallet earnings, and manages portfolio & ID verification status.

> **Note on Branding**: Frames alternate between `HIRAFY` and `SAN3A` in UI copy; both refer to the same application.

---

## 2. Components Inventory (`94:920` — 31 Symbols)

| Category | Components |
|---|---|
| **Buttons** | `Button/Primary`, `Button/Primary with Icon`, `Button/Secondary`, `Button/Text` |
| **Inputs & Search** | `Text Field`, `Search`, `Chips/Selecetd`, `Chips/Unselecetd` |
| **Navigation & Layout** | `Navigation Bar`, `Tab Bar`, `Tab`, `Tab Selected`, `Cell_Row view`, `Item_Row View`, `Item_Card` |
| **Icons (16)** | `icon/home`, `icon/grid`, `icon/user`, `icon/search`, `icon/heart`, `icon/shopping-cart`, `icon/plus`, `icon/minus`, `icon/check`, `icon/x`, `icon/chevron-left`, `icon/camera`, `icon/credit-card`, `icon/bike`, `icon/walking`, `icon/Drone` |

---

## 3. Complete Screen Catalog (All 149 Frames Grouped by Module)

### 3.1 Onboarding, Language & Authentication (Shared)
| Screen | EN Frame IDs | AR Frame IDs | Key UI Elements & Interactions |
|---|---|---|---|
| **Splash Screen** | `1176:632`, `1501:798` | `1524:2387`, `1524:3294` | App logo (`SAN3A Home Services`), auto-advance |
| **App Language** | `1539:4270` | `1528:4191` | Select `English (US)` or `العربية (Arabic)`, `Save Changes` |
| **Onboarding Slides (1–3)** | `1166:447`, `1169:591`, `1169:605` | `1524:2323`, `1524:2271`, `1524:2209` | `Welcome to SAN3A`, `Top Quality Service`, `Easy Booking`, `Next`, `Skip`, `Get Started` |
| **Auth Entry** | `1171:618` | `1524:2175` | `Let's Get Started!`, navigate to Login or Sign Up |
| **Role Selection** | `1299:276`, `1352:1988` | `1524:2573`, `1524:2619` | `I am a Customer` vs `I am a San3a (Craftsman)` |
| **Login** | `1166:461` | `1524:2139` | `Phone Number or Email`, `Password`, `Forgot Password?`, `Create new account` |
| **Sign Up** | `1167:488` (Cust), `1352:2091` (Prov) | `1524:2095` (Cust), `1544:4554` (Prov) | `Full Name`, `Phone Number`, `Email`, `Password`, `Confirm Password`, `Login here` |
| **Forgot Password** | `1303:368` | `1524:2729` | `Email or Phone Number`, `Send OTP`, `Remember password? Log In` |
| **OTP Verification** | `1301:320` (Cust), `1352:2151` (Prov) | `1524:2679` (Cust), `1544:4598` (Prov) | 4-digit OTP input, countdown timer (`00:45`), `Resend code`, numeric keypad |

### 3.2 Customer Discovery, Profiles & Reviews
| Screen | EN Frame IDs | AR Frame IDs | Key UI Elements & Interactions |
|---|---|---|---|
| **Customer Home** | `1165:400` | `1524:1953` | Greeting, current location, `EN`/`ع` toggle, search bar, 6 categories (`Plumbing`, `Electrical`, `Carpentry`, `Painting`, `AC Repair`, `Cleaning`), `Top Rated` cards (`Book Now`), bottom nav (`Home`, `Orders`, `Inbox`, `Account`) |
| **All Services / Browse** | `1448:5790` | `1524:3099` | Search input, category filter chips (`All` + 6 categories), provider cards (price/hr or /visit, rating, review count, `View Profile`, `Book Now`) |
| **Category Listings (6)** | `1246:60`, `1246:243`, `1246:310`, `1246:376`, `1246:441`, `1246:506` | `1524:1304`, `1524:1255`, `1524:1206`, `1524:1154`, `1524:1106`, `1524:1055` | `Plumbers`, `Electricians`, `Carpenters`, `Painters`, `AC Repair`, `Cleaners` — search by name/location, distance (`km away`), rating, `Profile` button |
| **Provider Public Profile** | `1165:333`, `1255:732`..`1261:1032` | `1524:1676`, `1524:1728`..`1524:1914` | Name, craft, years exp, rating, reviews count, `Chat`, `Call`, `About` bio, `Portfolio`, `Reviews` preview + `View All`, `Book Now` / `Book <Name>` |
| **Reviews List** | `1306:552` | `1524:2766` | Aggregate score (`4.9`, `120 reviews`), star filter chips (`All`, `★ 5`, `★ 4`), review cards (author, date, rating, comment) |

### 3.3 Customer Booking, Orders & Account
| Screen | EN Frame IDs | AR Frame IDs | Key UI Elements & Interactions |
|---|---|---|---|
| **Booking Details** | `1165:364` | `1524:1604` | Interactive map + `Change` location, date selector, time slots (`10:00 AM`, `01:00 PM`, `04:30 PM`), `Problem Description`, `Inspection Fee` (`250 EGP`), `Confirm Booking` |
| **Set Service Budget** | `1459:6626` | `1524:3247` | Offered budget stepper (`-50`, `-10`, `+10`, `+50`), `Market Average: 200 - 300 EGP`, `Confirm Price` |
| **Booking Confirmed** | `1166:477` | `1524:1574` | Confirmation state, `Track Order`, `Back to Home` |
| **My Orders (Upcoming / Completed)** | `1167:507`, `1277:1269` | `1524:1513`, `1524:2491` | `Upcoming` & `Completed` tabs, provider/service/date/amount/status, `View Details` |
| **Customer Requests / History** | `1386:3657`, `1459:6719` | `1544:5583`, `1544:5913` | `Pending` & `History` tabs, `View Details >`, `Invoice >`, star rating |
| **My Profile / Account** | `1168:557` | `1524:1351` | Name, phone, `Personal Information`, `Saved Addresses`, `Help & Support`, `Log Out` |
| **Personal Information** | `1306:612` | `1524:1415` | `Full Name`, `Phone Number`, `Email Address`, `Save Changes` |
| **My Location & Select Location** | `1307:726`, `1307:740` | `1524:2871`, `1524:2905` | Current location, search area/street, draggable pin, `Confirm Location` |
| **Help & Support (4 screens)** | `1307:831`, `1307:697`, `1309:873`, `1309:905` | `1524:2953`, `1524:2833`, `1524:3012`, `1524:3061` | App Usage Guide, Contact Options (`Chat with us`, `Email us`), Support Chat, Email Us form (Subject, Message, Attachments) |

### 3.4 Messaging & Calls (Shared Customer & Provider)
| Screen | EN Frame IDs | AR Frame IDs | Key UI Elements & Interactions |
|---|---|---|---|
| **Inbox** | `1167:533` | `1524:1457` | `Search messages...`, conversation list, last message, timestamp, unread count badge |
| **Chat** | `1264:1129` (Cust), `1380:3391` (Prov) | `1524:2418` (Cust), `1544:5392` (Prov) | Online indicator, message bubbles, timestamps, read receipts (`✓✓`), media `+` button, call button |
| **Voice / Secure Call** | `1272:1198` (Cust), `1384:3430` (Prov) | `1524:2471` (Cust), `1544:5428` (Prov) | Call timer/state, `Mute`, `End Call`, `Speaker` |

### 3.5 Provider Onboarding, Jobs, Execution, Wallet & Verification
| Screen | EN Frame IDs | AR Frame IDs | Key UI Elements & Interactions |
|---|---|---|---|
| **Choose Your Craft** | `1359:2322`, `1599:406` | `1544:4648` | Search profession, select primary category |
| **Identity Verification** | `1365:2538` | `1544:4804` | Upload National ID Front, National ID Back, Personal Selfie |
| **Face Verification** | `1401:4433` | `1544:5895` | Camera frame + face detection |
| **Work Area** | `1364:2427` | `1544:4699` | Center location + coverage radius (`10 km`), `Confirm Area` |
| **Provider Dashboard** | `1364:2457` (On), `1368:2637` (Off), `1376:3087` (Empty) | `1544:4726`, `1544:4852`, `1544:5231` | Online/Offline toggle, Today's Earnings, Completed Jobs, Coverage radius, New Request card (`Decline`/`Accept`), Today's Schedule |
| **All Requests** | `1371:2767`, `1372:2860`, `1372:2902`, `1380:3293` | `1544:4923`, `1544:5033`, `1544:5091`, `1544:5296` | `Pending`, `Accepted`, `Completed` tabs; `Decline`/`Accept`, `Call Client`, `Navigation`, `Chat`, `Mark as Done`, `View Receipt` |
| **Review Request** | `1376:2992` | `1544:5149` | Client rating, offered price, payment method (`Cash`), description, attached photos, location preview (contact locked until accept), `Decline`, `Accept Job` |
| **Active Job** | `1376:3037` | `1544:5191` | Agreed price, `Open Chat`, `Call`, client location, `Start Navigation` |
| **Navigation** | `1385:3514` | `1544:5458` | Route/ETA, `Arrived at Location` |
| **Arrived at Location** | `1385:3548` | `1544:5487` | Notify client outside, `Message`, `Call`, `Start Job` |
| **Job In Progress** | `1385:3581` | `1544:5515` | Elapsed timer, required `Proof of Work` photo, optional `Additional Costs / Parts` + receipts, `Finish Job & Create Invoice` |
| **Invoice & Summary** | `1385:3625`, `1463:6801` | `1544:5554`, `1544:5963` | Client, service, time taken, base price, spare parts/extra, total amount, cash payment collected (`✓ Paid`) |
| **My Wallet** | `1386:3740` | `1544:5659` | `Total Balance`, `Recent Transactions` list |
| **Provider Profile** | `1395:4280` | `1544:5764` | Verified badge, stats (rating, reviews, jobs done, experience), Recent Work Photos, `Change Work Area & Radius`, `Security & ID Verification`, `Log Out` |
| **Select from Verified Jobs** | `1466:6877` | `1544:5990` | Pick photos from completed jobs to add to profile portfolio |
| **Security & ID Status** | `1395:4363` | `1544:5835` | Verification status per document (`Approved`), `Request Document Update` |
| **Update Document** | `1401:4402` | `1544:5867` | Select document, upload JPG/PNG (max 10MB), optional reason, `Submit for Review` |
