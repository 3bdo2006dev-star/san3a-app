# HIRAFY — API Specification Overview (Validated Phase 5.1)

- **Base URL**: `/api/v1`
- **Documentation**: Swagger UI at `/api/docs`, OpenAPI JSON at `/api/docs.json`
- **Auth**: `Authorization: Bearer <access_token>`
- **Localization**: `Accept-Language: en` (default) | `ar`

## Complete Endpoint Inventory

### 1. Auth (`/api/v1/auth`)
- `POST /register` — Register `customer` or `provider` (`u_status = 'pending_verification'`), send OTP
- `POST /otp/verify` — Verify 4-digit OTP, activate account, issue tokens
- `POST /otp/resend` — Resend OTP (45s cooldown)
- `POST /login` — Login with phone or email + password (blocks `pending_verification` / `suspended`)
- `POST /refresh` — Rotate refresh token & issue new access token
- `POST /logout` — Revoke current refresh token
- `POST /password/forgot` — Request password-reset OTP
- `POST /password/reset` — Verify OTP, update password, revoke all active sessions

### 2. Users, Addresses & Favorites (`/api/v1/users`, `/api/v1/addresses`, `/api/v1/favorites`)
- `GET /users/me` — Get current user profile (+ provider summary if `provider`)
- `PATCH /users/me` — Update `u_f_name`, `u_l_name` (or `full_name`), `u_phone`, `u_email`
- `POST /users/me/avatar` — Upload profile image (`u_profile_image`)
- `GET /addresses` — List saved addresses
- `POST /addresses` — Create address
- `PATCH /addresses/:adId` — Update address
- `DELETE /addresses/:adId` — Delete address
- `GET /favorites` — List favorite `provider_services`
- `POST /favorites/:prsId` — Add favorite
- `DELETE /favorites/:prsId` — Remove favorite

### 3. Catalog & Discovery (`/api/v1/categories`, `/api/v1/services`, `/api/v1/providers`)
- `GET /categories` — List active `service_categories`
- `GET /services` — List active `services` (filter by `sc_id`, `search`)
- `GET /providers` — Search/filter verified providers (`sc_id`, `se_id`, `search`, `lat`, `lng`, `sort=top_rated|nearest`, `page`, `limit`)
- `GET /providers/:srId` — Provider public profile, `provider_services`, `provider_availability`, portfolio, top 3 reviews
- `GET /providers/:srId/reviews` — Paginated `reviews` with `rating` filter (`1..5`)

### 4. Provider Management (`/api/v1/provider`)
- `GET /provider/dashboard` — Online status, today's earnings, completed jobs, work area, pending requests, today's schedule
- `PATCH /provider/online-status` — Toggle `sr_is_online` (requires `sr_verification_status = 'approved'`)
- `PUT /provider/work-area` — Set center lat/lng, city, area, coverage radius (`km`) in Redis Geo
- `POST /provider/services` — Upsert offered `provider_services` & price range
- `GET /provider/availability` — Get weekly `provider_availability`
- `PUT /provider/availability` — Replace weekly `provider_availability` slots
- `POST /provider/unavailability` — Add `provider_unavailability` time-off block
- `DELETE /provider/unavailability/:prauId` — Remove time-off block
- `GET /provider/documents` — List `provider_documents` & `sr_verification_status`
- `POST /provider/documents` — Upload ID Front, ID Back, Selfie (`multipart/form-data`)
- `POST /provider/documents/update` — Re-submit document (pauses `sr_is_online = false`, `sr_verification_status = 'pending'`)
- `GET /provider/wallet` — Total balance, today's earnings, & paginated `payment` transactions
- `GET /provider/verified-jobs` — Completed jobs with proof photos eligible for portfolio
- `PUT /provider/portfolio` — Save curated verified photo keys in Redis

### 5. Service Requests & Offers (`/api/v1/requests`, `/api/v1/provider/requests`, `/api/v1/offers`)
- `POST /requests` — Customer creates `service_requests` (open broadcast or direct `sr_id` booking)
- `GET /requests` — Customer lists own requests (`status`, `page`, `limit`)
- `GET /requests/:seqId` — Request details + `service_request_media` + `provider_offers`
- `POST /requests/:seqId/media` — Attach photo/video to request
- `GET /provider/requests` — Provider lists requests (`tab=pending|accepted|completed`, `page`, `limit`)
- `GET /provider/requests/:seqId` — Provider views request (client contact masked while `open`)
- `POST /provider/requests/:seqId/accept` — Provider accepts request (`SELECT ... FOR UPDATE`) -> creates `booking` + `conversations`
- `POST /provider/requests/:seqId/decline` — Provider declines request
- `POST /provider/offers` — Provider submits custom `provider_offers`
- `POST /offers/:prId/accept` — Customer accepts offer -> creates `booking` + `conversations`

### 6. Bookings, Execution, Payments & Reviews (`/api/v1/bookings`, `/api/v1/payments`)
- `GET /bookings` — List bookings (`status_group=upcoming|completed`, `status`, `page`, `limit`)
- `GET /bookings/:boId` — Booking detail + `booking_status_history` + `addresses` + `payment`
- `PATCH /bookings/:boId/status` — Provider transitions (`accepted`, `en_route`, `arrived`, `in_progress`)
- `POST /bookings/:boId/complete` — Provider uploads proof photo + optional extra amount/receipt -> completes booking, records `payment`
- `POST /bookings/:boId/cancel` — Cancel booking (`cancellations`)
- `GET /bookings/:boId/invoice` — Formatted invoice & summary
- `POST /bookings/:boId/pay` — Initiate/record card or cash payment (`Idempotency-Key`)
- `POST /payments/webhook` — Gateway-signed webhook for card payment confirmation
- `POST /bookings/:boId/review` — Customer submits 1–5 star review (`reviews`)
- `POST /bookings/:boId/call-session` — Generate ephemeral WebRTC call session metadata

### 7. Chat, Notifications, Support & Files
- `GET /conversations` — Inbox list with unread counts & last message
- `POST /conversations` — Start/get conversation for a booking
- `GET /conversations/:convId/messages` — Paginated messages (`after_mes_id` supported)
- `POST /conversations/:convId/messages` — Send message (`client_temp_id` idempotency)
- `PATCH /conversations/:convId/read` — Mark messages read (`mes_read_at`)
- `GET /notifications` — Paginated `notification` list (`unread_only`)
- `PATCH /notifications/:notId/read` — Mark notification read
- `PATCH /notifications/read-all` — Mark all notifications read
- `POST /support/tickets` — Submit support ticket (`complaints`)
- `GET /support/tickets` — List user's support tickets
- `POST /uploads` — Generic authenticated upload endpoint
- `GET /files/*` — Authorized file download/stream

### 8. Admin (`/api/v1/admin` — Role: `admin`)
- `GET /admin/providers/pending` — List providers pending verification
- `PATCH /admin/providers/:srId/verify` — Approve/reject `provider_documents` & `sr_verification_status`
- `GET /admin/complaints` — List support tickets / complaints (`status`, `page`, `limit`)
- `PATCH /admin/complaints/:comId/resolve` — Resolve complaint (`com_status`, `com_resolution`, `com_resolved_by`)
- `POST /admin/categories` / `PATCH /admin/categories/:scId` — Manage `service_categories`
- `POST /admin/services` / `PATCH /admin/services/:seId` — Manage `services`
