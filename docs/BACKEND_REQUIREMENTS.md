# HIRAFY — Backend Requirements, Schema Limitations & Assumptions

## 1. Confirmed Functional Requirements (Derived from Figma + `schema.sql`)

1. **Multi-Role Authentication**: `customer`, `provider`, and `admin` roles; login via phone or email + password; OTP verification & password reset; JWT access + refresh tokens.
2. **Bilingual Support (`EN` / `AR`)**: API error messages, categories, and service names should support `Accept-Language: en | ar` (or localized response fields).
3. **Customer Discovery & Geolocation**: Browse 6 categories, search providers by name/location/category, sort by rating/distance, view provider profiles, portfolios, and filtered reviews.
4. **Request, Offer & Booking Lifecycle**:
   - Customer creates `service_requests` (with `addresses`, date/time window, budget min/max, media).
   - Providers view nearby `Pending` requests, accept/submit `provider_offers`, creating a `booking`.
   - Client contact info is masked until a booking/offer is accepted.
   - Booking transitions through `booking_status_history`: `pending` -> `accepted` -> `en_route` -> `arrived` -> `in_progress` -> `completed` (or `cancelled`).
5. **Payments & Provider Wallet**: Record `payment` per booking (`EGP`, Cash/Card), compute provider Today's Earnings, Total Balance, and transaction history.
6. **Provider Verification**: Upload National ID (Front/Back) + Selfie to `provider_documents`; admin approval updates `sr_verification_status`; document re-upload pauses new requests.
7. **Real-Time Chat & Notifications**: Conversations, participants, messages with read receipts (`mes_read_at`) & media, plus push/in-app `notification` records.
8. **Support & Complaints**: Ticket submission (`complaints`) with category, description, and optional attachment.

---

## 2. Schema Limitations & Missing Requirements (Reported Without Modifying `schema.sql`)

Per project rules, **no changes have been made to `database/schema.sql`**. The following Figma features require data not currently modeled as dedicated columns/tables in `schema.sql`:

| # | Figma Feature | Current `schema.sql` Limitation | Recommended Handling / Proposed Future Addition (Requires Approval) |
|---|---|---|---|
| 1 | **Provider Work Area & Coverage Radius** (`Center Location` + `10 km` radius, distance `1.2 km away`) | `service_provider` has no `latitude`, `longitude`, or `coverage_radius_km` columns. | **Workaround without schema change**: Store provider's base location in `addresses` (`u_id`) and default radius (`10 km`) in app config; **or** approve adding `sr_latitude`, `sr_longitude`, `sr_coverage_radius_km` to `service_provider`. |
| 2 | **Job Execution Proof & Spare Parts** (`Job In Progress` timer, `Proof of Work` photo, `Additional Costs / Parts` + receipts, `Time Taken`) | `booking` has no `bo_started_at`, `bo_completed_at`, `bo_proof_url`, or `bo_extra_amount`; no `booking_extra_items` table. | **Workaround**: Store `started_at`/`completed_at` via `booking_status_history.bosh_created_at`, and store extra items/proof metadata in `notification.not_data` or `payment`; **or** approve adding `booking_proof_media` / `booking_extra_items`. |
| 3 | **Provider Portfolio (`Select from Verified Jobs`)** | No `provider_portfolio` table linking `sr_id` to selected job photos. | **Workaround**: Derive from completed bookings/media or approve a `provider_portfolio` table. |
| 4 | **OTP Codes & Refresh Tokens** (`Verify your number` 4-digit OTP, `Resend code in 00:45`, session revocation) | No `otp_verifications` or `refresh_tokens` table in `schema.sql`. | **Workaround without schema change**: Store OTPs and refresh token blacklists/sessions in Redis (or signed stateless OTP challenge tokens with HMAC + TTL) so PostgreSQL `schema.sql` stays untouched. |
| 5 | **Support Chat & Email Attachments** (`San3a Support` bot chat, `Email Us` subject + attachment) | `complaints` has `com_category` and `com_description`, but no `com_subject` or `com_attachment_url`. | **Workaround**: Prefix subject in `com_description` or approve adding `com_subject` and `com_attachment_url` to `complaints`. |
| 6 | **Preferred Language (`EN`/`ع`)** | `users` has no `u_preferred_language` column. | **Workaround**: Pass `Accept-Language` header per request from Flutter local storage, or approve adding `u_preferred_language` to `users`. |
| 7 | **In-App Voice Call (`CALL` / `Secure Call`)** | No `call_logs` table; voice media requires WebRTC / Agora / Twilio SDK. | **Backend role**: Provide `POST /api/v1/bookings/:boId/call-token` (or masked phone relay) without storing call audio. |

---

## 3. Confirmed Requirements vs. Assumptions

### Confirmed (Directly in Figma & `schema.sql`)
- Roles: `customer`, `provider`, `admin`.
- Currency: `EGP` (confirmed in both Figma `250 EGP` / `ج.م` and `payment.pay_currency DEFAULT 'EGP'`).
- 6 core categories: Plumbing, Electrical, Carpentry, Painting, AC Repair, Cleaning.
- Cash payment method supported on job completion; card icon present in `Components`.
- Provider ID verification requires National ID Front, Back, and Selfie.

### Assumptions Requiring Confirmation
1. **Direct Booking vs. Request+Offer**: Customer `Booking Details` screen goes straight to `Booking Confirmed`, whereas Provider `Review Request` shows `Offered Price` + `Accept Job`. Backend should support **both** open `service_requests` (broadcast to matching providers) and direct `service_requests` + `booking` when a specific provider is chosen.
2. **OTP Delivery Provider**: Development environment will log OTPs / use a test code (`1234` in dev mode only) and abstract SMS/Email behind a `NotificationSender` interface (Twilio/Firebase/SMTP in production).
3. **Voice Calling Provider**: Backend will generate short-lived call session metadata/tokens (stubbed/pluggable for Agora/Twilio) rather than hosting a media server.
4. **Wallet Withdrawals**: Figma shows `Total Balance` and incoming `Job Payment` transactions (`My Wallet`), with no payout/bank-withdrawal screen yet; wallet will compute balance from `payment` records.
