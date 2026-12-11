# HIRAFY — Screen-to-Backend Mapping Document

Every unique screen discovered in Figma (deduplicated across EN/AR pairs) is mapped below to its required API endpoints, authoritative `schema.sql` tables, validation rules, and UI states.

---

## 1. Auth & Onboarding Screens

| Screen | Role | Data Displayed | User Actions & API Endpoints | DB Entities | Validation & States |
|---|---|---|---|---|---|
| **App Language** | All | Available locales (`en`, `ar`) | `PATCH /api/v1/users/me/preferences` (or local storage + `Accept-Language` header) | `users` | Allowed: `en`, `ar`. States: idle, saving, error |
| **Role Selection + Sign Up** | Customer / Provider | Role options, form fields | `POST /api/v1/auth/register` (`role`: `customer` \| `provider`, `full_name`, `phone`, `email`, `password`) | `users`, `service_provider` (if provider) | `phone` or `email` required (`chk_user_contact`), unique `u_phone`/`u_email`, password strength. States: loading, validation error, duplicate conflict (409), OTP sent (201) |
| **OTP Verification** | Customer / Provider | Masked phone/email, 45s resend timer | `POST /api/v1/auth/otp/verify`, `POST /api/v1/auth/otp/resend` | `users` | 4-digit code, rate-limited resend (429). States: verifying, invalid/expired code, verified |
| **Login** | All | Phone/Email & Password inputs | `POST /api/v1/auth/login` | `users`, `service_provider` | Valid credentials, `u_status = 'active'`. States: loading, 401 invalid credentials, 403 suspended |
| **Forgot Password** | All | Email/Phone input | `POST /api/v1/auth/password/forgot`, `POST /api/v1/auth/password/reset` | `users` | Valid phone/email format. States: sending, OTP sent, reset success |

---

## 2. Customer Screens

| Screen | Role | Data Displayed | User Actions & API Endpoints | DB Entities | Validation & States |
|---|---|---|---|---|---|
| **Customer Home** | Customer | User name, current location, categories (6), top-rated providers | `GET /api/v1/categories`, `GET /api/v1/providers?sort=top_rated&limit=10`, `GET /api/v1/addresses` | `users`, `service_categories`, `service_provider`, `provider_services`, `addresses` | Optional `lat`/`lng` for distance. States: loading skeleton, empty categories/providers, error retry |
| **All Services / Category Listings** | Customer | Search bar, category chips, provider cards (price, rating, reviews, distance) | `GET /api/v1/services`, `GET /api/v1/providers?sc_id=&search=&lat=&lng=&page=&limit=` | `service_categories`, `services`, `service_provider`, `provider_services`, `addresses`, `reviews` | Pagination (`page`, `limit`), valid `sc_id`. States: loading, empty search results, paginated list |
| **Provider Public Profile** | Customer | Name, craft, exp years, rating, bio, portfolio, top reviews | `GET /api/v1/providers/:srId`, `POST /api/v1/favorites/:prsId` / `DELETE /api/v1/favorites/:prsId` | `service_provider`, `users`, `provider_services`, `services`, `reviews`, `favorite_provider` | `srId` exists & active. States: loading, 404 not found, loaded |
| **Provider Reviews** | Customer | Avg rating, total count, star breakdown, review list | `GET /api/v1/providers/:srId/reviews?rating=&page=&limit=` | `reviews`, `users`, `service_provider` | `rating` in `1..5`. States: loading, empty reviews, filtered list |
| **Booking Details + Set Budget** | Customer | Map/selected address, date/time slots, problem description, offered budget (`250 EGP`), market avg | `POST /api/v1/requests` (creates `service_requests` + `service_request_media`), `POST /api/v1/bookings` (if direct booking) | `service_requests`, `service_request_media`, `addresses`, `services`, `booking`, `booking_status_history` | `seq_budget_min <= seq_budget_max`, `seq_time_to > seq_time_from`, valid `ad_id` & `se_id`. States: submitting, validation error, created (201) |
| **Booking Confirmed** | Customer | Assigned provider, confirmation message | `GET /api/v1/bookings/:boId` | `booking`, `service_provider`, `users` | Ownership (`bo.u_id == auth.u_id`). States: loaded, tracking link |
| **My Orders / Service History** | Customer | `Upcoming` / `Pending` / `Completed` / `History` tabs, order cards, invoice link | `GET /api/v1/bookings?status_group=upcoming\|completed`, `GET /api/v1/requests?status=`, `GET /api/v1/bookings/:boId/invoice`, `POST /api/v1/bookings/:boId/review`, `POST /api/v1/bookings/:boId/cancel` | `booking`, `service_requests`, `services`, `service_provider`, `payment`, `reviews`, `cancellations` | Ownership check; review only when completed (`uq_review_booking`). States: loading, empty tab, error |
| **My Profile & Personal Info** | Customer | Name, phone, email, profile image | `GET /api/v1/users/me`, `PATCH /api/v1/users/me`, `POST /api/v1/users/me/avatar` | `users` | Valid email/phone, unique constraints. States: loading, saving, 409 conflict |
| **My Location / Select Location** | Customer | Saved addresses, map coordinates | `GET /api/v1/addresses`, `POST /api/v1/addresses`, `PATCH /api/v1/addresses/:adId`, `DELETE /api/v1/addresses/:adId` | `addresses` | `ad_address_line`, `ad_city` required; `ad_latitude`/`ad_longitude` numeric(9,6). States: loading, saving, deleted |
| **Help & Support** | Customer | Usage guide, Support Chat, Email Us form | `POST /api/v1/support/tickets` (maps to `complaints`), `GET /api/v1/support/tickets`, `POST /api/v1/uploads` | `complaints` | `com_category`, `com_description` required; file size/type check. States: submitting, ticket created |

---

## 3. Shared Communication Screens

| Screen | Role | Data Displayed | User Actions & API Endpoints | DB Entities | Validation & States |
|---|---|---|---|---|---|
| **Inbox** | Customer / Provider | Conversation list, last message, unread count | `GET /api/v1/conversations?search=&page=&limit=` | `conversations`, `conversation_participants`, `message`, `users` | Authenticated participant only. States: loading, empty inbox, populated |
| **Chat** | Customer / Provider | Messages, read receipts, attachments | `GET /api/v1/conversations/:convId/messages`, `POST /api/v1/conversations/:convId/messages`, `PATCH /api/v1/conversations/:convId/read`, WebSocket `message:new` / `message:read` | `conversations`, `conversation_participants`, `message` | Participant check; `mes_message` or `mes_media_url` required. States: connecting, empty, sending, delivered/read |
| **Voice / Secure Call** | Customer / Provider | Call status, timer, mute/speaker | `POST /api/v1/bookings/:boId/call-session` (signaling/token) | `booking`, `users`, `service_provider` | Active booking participant check. States: ringing, connected, ended |

---

## 4. Provider (Craftsman / San3a) Screens

| Screen | Role | Data Displayed | User Actions & API Endpoints | DB Entities | Validation & States |
|---|---|---|---|---|---|
| **Choose Your Craft** | Provider | Service categories & services | `GET /api/v1/categories`, `POST /api/v1/provider/services` | `service_categories`, `services`, `provider_services` | `se_id` active, `prs_price_to >= prs_price_from`. States: loading, saved |
| **Identity & Face Verification** | Provider | ID Front, ID Back, Selfie upload slots | `POST /api/v1/provider/documents` (multipart upload), `GET /api/v1/provider/documents` | `provider_documents`, `service_provider` | JPG/PNG/PDF <= 10MB, `pd_doc_type` valid. States: uploading, pending review, approved/rejected |
| **Work Area** | Provider | Center location, coverage radius (`10 km`) | `PUT /api/v1/provider/work-area` (address + radius) | `addresses`, `service_provider` | Valid lat/lng & city. States: saving, updated |
| **Provider Home Dashboard** | Provider | Online/Offline toggle, Today's earnings, Completed jobs, New request, Today's schedule | `GET /api/v1/provider/dashboard`, `PATCH /api/v1/provider/online-status`, `POST /api/v1/provider/requests/:seqId/accept`, `POST /api/v1/provider/requests/:seqId/decline` | `service_provider`, `service_requests`, `booking`, `payment` | Verified provider check for going online. States: online, offline banner, empty requests |
| **All Requests (Pending / Accepted / Completed)** | Provider | Tabbed requests/bookings | `GET /api/v1/provider/requests?tab=pending\|accepted\|completed`, `POST /api/v1/provider/offers`, `POST /api/v1/provider/requests/:seqId/accept` | `service_requests`, `provider_offers`, `booking`, `payment`, `reviews` | Ownership & status transition checks. States: loading, empty tab, action error |
| **Review Request & Active Job** | Provider | Client rating, price, payment method, description, photos, location | `GET /api/v1/provider/requests/:seqId`, `GET /api/v1/bookings/:boId` | `service_requests`, `service_request_media`, `booking`, `addresses`, `users` | Client contact masked until accepted/booked. States: pending, accepted |
| **Job Execution (Navigation -> Arrived -> In Progress -> Invoice)** | Provider | Navigation ETA, Arrived trigger, Timer, Proof photo, Spare parts, Invoice | `PATCH /api/v1/bookings/:boId/status` (`en_route`, `arrived`, `in_progress`, `completed`), `POST /api/v1/bookings/:boId/complete` | `booking`, `booking_status_history`, `payment`, `service_provider` | Valid state machine transition; proof photo required on completion. States: en_route, arrived, in_progress, completed |
| **My Wallet** | Provider | Total balance, recent transactions | `GET /api/v1/provider/wallet` | `payment`, `booking`, `users` | Provider ownership. States: loading, empty transactions, loaded |
| **Provider Profile & Verified Jobs Portfolio** | Provider | Stats, work photos, work area link, ID status, log out | `GET /api/v1/provider/profile`, `GET /api/v1/provider/verified-jobs`, `POST /api/v1/auth/logout` | `service_provider`, `users`, `booking`, `reviews` | Provider role check. States: loading, updated |
| **Security & ID Status / Update Document** | Provider | Document statuses, re-upload form | `GET /api/v1/provider/documents`, `POST /api/v1/provider/documents/update` | `provider_documents`, `service_provider` | Sets `sr_verification_status` / pauses new requests during re-verification. States: approved, pending, rejected |
