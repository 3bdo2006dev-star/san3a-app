# HIRAFY — User Flows Documentation

## 1. Onboarding & Authentication Flow
1. **Splash** (`SAN3A`) -> **App Language** (`EN` / `AR`) -> **Onboarding Slides (1–3)** (`Skip` or `Next` -> `Get Started`).
2. **Auth Entry** -> User selects **Login** or **Create Account**.
3. **Registration**:
   - User chooses role on **Role Selection**: **Customer** or **San3a (Provider)**.
   - Fills **Sign Up** (`Full Name`, `Phone Number`, `Email`, `Password`, `Confirm Password`).
   - Backend creates `users` record (`u_role = 'customer'` or `'provider'`) and sends 4-digit **OTP**.
   - User verifies on **OTP Screen** (with 45s resend cooldown).
4. **Login & Password Recovery**:
   - **Login** accepts phone or email + password -> returns JWT access & refresh tokens + user profile.
   - **Forgot Password** -> enter phone/email -> **OTP** -> reset password.

---

## 2. Customer Service Booking Flow
1. **Customer Home**: Views current location, 6 service categories, and Top Rated providers.
2. **Browse / Search**: Taps a category (`Plumbers`, `Electricians`, etc.) or `All Services`, searches by name/location, filters by category chip.
3. **Provider Profile & Reviews**: Views provider bio, experience, rating, portfolio, and paginated/filtered reviews (`★ 5`, `★ 4`). Can tap `Chat` or `Call` or `Book Now`.
4. **Booking Details & Budget**:
   - Selects/changes **Service Location** (from saved `addresses` or map pin).
   - Selects **Date** and **Time Slot** (`seq_scheduled_date`, `seq_time_from`, `seq_time_to`).
   - Enters **Problem Description** (and optional media).
   - Sets **Offered Budget** (`250 EGP` with `+/-` steppers against Market Average).
   - Confirms -> Backend creates `service_requests` (and/or `booking` if direct-booked with a specific provider).
5. **Confirmation & Tracking**: Sees **Booking Confirmed**, navigates to **My Orders (`Upcoming`)** or **Chat/Call**.
6. **Completion, Invoice & Rating**: After provider finishes, customer views **Invoice & Summary** in **Service History / Completed**, pays (Cash / Card), and submits a `1–5` star review (`reviews`).

---

## 3. Provider Onboarding & Verification Flow
1. After **Sign Up** + **OTP** as `provider`:
2. **Choose Your Craft**: Selects primary service category/services (`provider_services`).
3. **Identity Verification**: Uploads `National ID (Front)`, `National ID (Back)`, and `Personal Selfie` (`provider_documents`, `pd_status = 'pending'`).
4. **Work Area**: Sets center location and coverage radius (`10 km`).
5. **Admin Verification**: Admin reviews documents -> updates `pd_status = 'approved'` and `sr_verification_status = 'approved'`.
6. **Document Re-verification**: From **Security & ID Status** -> **Update Document**, provider uploads renewed ID/selfie -> pauses new job requests until re-approved.

---

## 4. Provider Job Execution & Wallet Flow
1. **Dashboard**: Provider toggles **Online** (`sr_is_online = true`). Views Today's Earnings, Completed Jobs, Today's Schedule, and incoming **Pending** requests.
2. **Review & Accept**: Opens **Review Request** (client contact hidden until accepted) -> **Accept Job** (or **Decline**). Accepting creates/confirms `booking` and unlocks client chat/call/address.
3. **Navigation & Arrival**: Taps **Start Navigation** (`en_route`) -> arrives and taps **Arrived at Location** (`arrived`, triggers push notification to customer).
4. **Job In Progress**: Taps **Start Job** (`in_progress`, starts timer). Uploads required **Proof of Work** photo and optional **Spare Parts / Extra Costs** + receipts.
5. **Finish & Invoice**: Taps **Finish Job & Create Invoice** (`completed`) -> records `payment` (e.g., Cash collected), increments `sr_total_com_jobs`, and appears in **My Wallet** transactions & **Completed** tab.

---

## 5. Messaging, Calls & Support Flow
- **Inbox -> Chat**: Both Customer and Provider see active conversations (`conversations` linked to `booking`), exchange text/media (`message`), and update read receipts (`mes_read_at`).
- **Voice Call**: Initiated from Profile, Active Job, or Chat.
- **Help & Support**: Customer accesses App Usage Guide, **San3a Support** chat, or **Email Us** ticket submission (`complaints`).
