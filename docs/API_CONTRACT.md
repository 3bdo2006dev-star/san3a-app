# HIRAFY — Complete Flutter Integration API Contract (Validated Phase 5.1)

Every endpoint in [API_SPECIFICATION.md](file:///c:/Users/LOGHAT%20ELASR/OneDrive/Desktop/srs/SRS-Project/docs/API_SPECIFICATION.md) is documented below with exact `schema.sql`-aligned fields, headers, payloads, responses, status codes, and validation rules.

---

## 1. Global Conventions

### Required Headers
```http
Content-Type: application/json   # or multipart/form-data for file uploads
Accept: application/json
Accept-Language: en                # "en" or "ar"
Authorization: Bearer <jwt>        # Required on all protected endpoints
```

### Standard Response Envelopes
**Success:**
```json
{
  "success": true,
  "message": "Operation completed successfully",
  "data": {},
  "meta": { "page": 1, "limit": 20, "total": 42, "total_pages": 3, "has_next": true }
}
```
**Error:**
```json
{
  "success": false,
  "error": {
    "code": "VALIDATION_ERROR",
    "message": "Invalid input data",
    "details": [{ "field": "phone", "message": "Phone or email is required" }]
  }
}
```

---

## 2. Authentication (`/api/v1/auth`)

### `POST /api/v1/auth/register` (Public)
- **Body:** `{ "role": "customer" | "provider", "full_name": "Youssef Mahmoud", "phone": "+201064634660", "email": "y@example.com", "password": "StrongPassword123!" }`
- **Validation:** `role` in `['customer','provider']`; `phone` or `email` required (`chk_user_contact`); `password` >= 8 chars. Sets `u_status = 'pending_verification'`.
- **201:** `{ "success": true, "message": "OTP sent", "data": { "u_id": 101, "u_role": "customer", "otp_target": "+201064634660", "resend_after_seconds": 45 } }`
- **Errors:** `409 DUPLICATE_CONTACT`, `422 VALIDATION_ERROR`.

### `POST /api/v1/auth/otp/verify` (Public)
- **Body:** `{ "target": "+201064634660", "code": "5249", "purpose": "verify_account" | "reset_password" }`
- **200 (`verify_account`):** Sets `u_status = 'active'`, returns `{ "access_token": "...", "refresh_token": "...", "expires_in": 900, "user": { "u_id": 101, "u_f_name": "Youssef", "u_l_name": "Mahmoud", "u_phone": "+201064634660", "u_email": "y@example.com", "u_role": "customer", "u_status": "active", "sr_id": null } }`
- **Errors:** `400 INVALID_OTP`, `429 TOO_MANY_ATTEMPTS`.

### `POST /api/v1/auth/otp/resend` (Public)
- **Body:** `{ "target": "+201064634660", "purpose": "verify_account" | "reset_password" }`
- **200:** `{ "success": true, "data": { "resend_after_seconds": 45 } }` | **Errors:** `429 OTP_COOLDOWN_ACTIVE`, `404 USER_NOT_FOUND`.

### `POST /api/v1/auth/login` (Public)
- **Body:** `{ "identifier": "+201064634660", "password": "StrongPassword123!" }`
- **200:** `{ "access_token", "refresh_token", "expires_in", "user" }`
- **Errors:** `401 INVALID_CREDENTIALS`, `403 ACCOUNT_NOT_VERIFIED`, `403 ACCOUNT_SUSPENDED`, `429 RATE_LIMITED`.

### `POST /api/v1/auth/refresh` (Public)
- **Body:** `{ "refresh_token": "..." }` -> **200:** `{ "access_token", "refresh_token", "expires_in" }` | **Errors:** `401 INVALID_REFRESH_TOKEN`, `401 TOKEN_REUSE_DETECTED`.

### `POST /api/v1/auth/logout` (Auth)
- **Body:** `{ "refresh_token": "..." }` -> **200:** `{ "success": true, "data": null }`.

### `POST /api/v1/auth/password/forgot` & `POST /api/v1/auth/password/reset` (Public)
- `forgot`: `{ "identifier": "+201064634660" }` -> **200:** `{ "resend_after_seconds": 45 }`.
- `reset`: `{ "identifier": "+201064634660", "code": "5249", "new_password": "NewPassword123!" }` -> **200:** Updates `u_password_hash` and revokes all active refresh sessions.

---

## 3. Users, Addresses & Favorites

### `GET /api/v1/users/me` & `PATCH /api/v1/users/me` (Auth)
- `PATCH` body: `{ "full_name": "Youssef Mahmoud", "phone": "+201064634660", "email": "y@example.com" }` (at least one of phone/email must remain).
- **200:** Returns sanitized `users` object (never `u_password_hash`). **409:** `DUPLICATE_CONTACT`.

### `POST /api/v1/users/me/avatar` (Auth, `multipart/form-data`)
- **Field:** `avatar` (JPG/PNG/WebP <= 10MB). **200:** `{ "u_profile_image": "/api/v1/files/avatars/..." }`.

### `GET /api/v1/addresses`, `POST /api/v1/addresses`, `PATCH /api/v1/addresses/:adId`, `DELETE /api/v1/addresses/:adId` (Auth)
- **Create/Update Body:** `{ "ad_label": "Home", "ad_address_line": "Station St", "ad_city": "El-Mahmoudeya", "ad_area": "Beheira", "ad_latitude": 31.184512, "ad_longitude": 30.521044, "ad_building_num": "14", "ad_floor": "3", "ad_apartment": "6", "ad_additional_notes": "Near gate" }`.
- **201 / 200:** Address object (`ad_id`, ...). **403:** Not owner. **409:** Address referenced by existing `service_requests`/`booking` (`ON DELETE RESTRICT`).

### `GET /api/v1/favorites`, `POST /api/v1/favorites/:prsId`, `DELETE /api/v1/favorites/:prsId` (Role: `customer`)
- `POST` inserts `(u_id, prs_id)` into `favorite_provider` -> **201** `{ "u_id": 101, "prs_id": 7, "fav_created_at": "..." }`.
- `GET` returns favorited `provider_services` joined with `service_provider`, `users`, and `services`.

---

## 4. Catalog & Discovery (Public)

### `GET /api/v1/categories` & `GET /api/v1/services`
- `GET /categories` -> **200:** `[{ "sc_id": 1, "sc_name": "Plumbing", "sc_description": "...", "sc_icon": "plumbing", "sc_image": null }]`.
- `GET /services?sc_id=1&search=leak` -> **200:** `[{ "se_id": 1, "sc_id": 1, "se_name": "Leak Repair", "se_description": "...", "se_base_price": 200.00, "se_estimated_duration": 60, "se_pricing_type": "fixed" }]`.

### `GET /api/v1/providers`
- **Query:** `sc_id`, `se_id`, `search`, `lat`, `lng`, `sort` (`top_rated` | `nearest`), `page`, `limit`.
- **200:** `[{ "sr_id": 12, "u_id": 45, "full_name": "Ahmed Hassan", "u_profile_image": null, "sr_years_of_ex": 10, "sr_avg_rating": 4.9, "total_reviews": 120, "sr_is_online": true, "sr_verification_status": "approved", "primary_service": { "prs_id": 7, "se_id": 2, "se_name": "Electrical Repair", "prs_price_from": 150.00, "prs_price_to": 300.00, "se_pricing_type": "hourly" }, "distance_km": 1.2 }]` + `meta`.

### `GET /api/v1/providers/:srId` & `GET /api/v1/providers/:srId/reviews`
- `GET /providers/:srId` -> **200:** Provider profile (`sr_bio`, `sr_years_of_ex`, `sr_avg_rating`, `sr_total_com_jobs`), `services[]`, `availability[]`, `portfolio[]` (from Redis/Object Storage), and top 3 `reviews[]`.
- `GET /providers/:srId/reviews?rating=5&page=1&limit=20` -> **200:** `{ "summary": { "avg_rating": 4.9, "total_reviews": 120, "breakdown": { "5": 105, "4": 12, "3": 2, "2": 1, "1": 0 } }, "reviews": [{ "rev_id": 1, "rev_rating": 5, "rev_comment": "Excellent work!", "rev_created_at": "...", "reviewer_name": "Karim Saeed" }] }` + `meta`.

---

## 5. Provider Management (`/api/v1/provider`, Role: `provider`)

### `GET /api/v1/provider/dashboard`
- **200:** `{ "sr_is_online": true, "sr_verification_status": "approved", "today_earnings": 450.00, "completed_jobs_today": 3, "work_area": { "city": "El-Mahmoudeya", "area": "Beheira", "lat": 31.1845, "lng": 30.521, "radius_km": 10 }, "pending_requests": [], "today_schedule": [] }`.

### `PATCH /api/v1/provider/online-status`
- **Body:** `{ "sr_is_online": true }` -> **200:** `{ "sr_is_online": true }`. **403:** `PROVIDER_NOT_VERIFIED` if `sr_verification_status !== 'approved'`.

### `PUT /api/v1/provider/work-area`
- **Body:** `{ "city": "El-Mahmoudeya", "area": "Beheira", "lat": 31.184512, "lng": 30.521044, "radius_km": 10 }` -> Stored in Redis Geo + Hash. **200:** Saved `work_area`.

### `POST /api/v1/provider/services`
- **Body:** `{ "services": [{ "se_id": 2, "prs_ex_years": 5, "prs_price_from": 150.00, "prs_price_to": 300.00, "prs_is_active": true }] }` -> Upserts `provider_services`. **200:** Updated list.

### `GET /api/v1/provider/availability` & `PUT /api/v1/provider/availability`
- **PUT Body:** `{ "slots": [{ "pra_day_of_week": 0, "pra_start_time": "09:00:00", "pra_end_time": "17:00:00", "pra_is_available": true }] }` (`pra_day_of_week` `0..6`, `pra_end_time > pra_start_time`). **200:** Replaced slots.

### `POST /api/v1/provider/unavailability` & `DELETE /api/v1/provider/unavailability/:prauId`
- **POST Body:** `{ "prau_start_datetime": "2026-10-28T09:00:00Z", "prau_end_datetime": "2026-10-28T18:00:00Z", "prau_reason": "Personal leave" }` -> **201:** Created block.

### `GET /api/v1/provider/documents`, `POST /api/v1/provider/documents`, `POST /api/v1/provider/documents/update`
- **POST (`multipart/form-data`):** `pd_doc_type` (`national_id_front` | `national_id_back` | `selfie`), `pd_doc_num` (optional), `file` (JPG/PNG <= 10MB).
- `/update` additionally accepts `reason` (optional), sets `sr_verification_status = 'pending'` and `sr_is_online = false`. **201:** Document record (`pd_id`, `pd_status: "pending"`).

### `GET /api/v1/provider/wallet`
- **200:** `{ "total_balance": 2450.00, "today_earnings": 450.00, "currency": "EGP", "transactions": [{ "pay_id": 15, "bo_id": 88, "pay_amount": 250.00, "pay_payment_method": "cash", "pay_payment_status": "paid", "pay_paid_at": "...", "client_name": "Youssef Mahmoud" }] }` + `meta`.

### `GET /api/v1/provider/verified-jobs` & `PUT /api/v1/provider/portfolio`
- `GET /verified-jobs` -> **200:** Completed bookings with their Object Storage proof photo keys.
- `PUT /portfolio` -> **Body:** `{ "photo_keys": ["bookings/88/proof/abc.jpg"] }` -> Stored in Redis `provider:portfolio:{sr_id}`. **200:** Saved list.

---

## 6. Service Requests & Offers

### `POST /api/v1/requests` (Role: `customer`)
- **Body:** `{ "se_id": 2, "ad_id": 5, "sr_id": 12, "seq_description": "Outlet sparking", "seq_scheduled_date": "2026-10-26", "seq_time_from": "13:00:00", "seq_time_to": "15:00:00", "seq_budget_min": 250.00, "seq_budget_max": 250.00 }` (`sr_id` optional: omit for open request, include for direct booking).
- **201:** `{ "request": { ... }, "booking": { ... } | null }`.

### `GET /api/v1/requests`, `GET /api/v1/requests/:seqId`, `POST /api/v1/requests/:seqId/media` (Role: `customer`)
- `POST /media` (`multipart/form-data`): `sqm_media_type` (`image` | `video`), `file` -> **201:** `{ "sqm_id": 4, "sqm_media_url": "..." }`.

### `GET /api/v1/provider/requests?tab=pending|accepted|completed` & `GET /api/v1/provider/requests/:seqId` (Role: `provider`)
- Client phone & street address are masked on `open` requests until accepted.

### `POST /api/v1/provider/requests/:seqId/accept` & `POST /api/v1/provider/requests/:seqId/decline` (Role: `provider`)
- `accept`: Locks `service_requests` `FOR UPDATE`, creates `booking` + `booking_status_history` + `conversations` + `notification`. **201:** `{ "booking": { ... }, "conv_id": 15 }`. **409:** `REQUEST_ALREADY_TAKEN`.
- `decline`: Hides open request from this provider (or cancels pending direct booking). **200:** `{ "declined": true }`.

### `POST /api/v1/provider/offers` (Role: `provider`) & `POST /api/v1/offers/:prId/accept` (Role: `customer`)
- `POST /provider/offers` body: `{ "seq_id": 50, "pr_price": 250.00, "pr_estimated": 60, "pr_message": "Can fix today", "pr_expires_at": "2026-10-26T18:00:00Z" }` -> **201:** Offer object. **409:** `OFFER_ALREADY_EXISTS`.
- `POST /offers/:prId/accept` -> **201:** `{ "booking": { ... }, "conv_id": 15 }`. **409:** `REQUEST_ALREADY_TAKEN` / `OFFER_EXPIRED`.

---

## 7. Bookings, Execution, Payments, Reviews & Calls

### `GET /api/v1/bookings?status_group=upcoming|completed&page=1&limit=20` & `GET /api/v1/bookings/:boId` (Auth)
- Enforces `bo.u_id === auth.u_id` or `bo.sr_id === auth.sr_id`.

### `PATCH /api/v1/bookings/:boId/status` (Role: `provider`)
- **Body:** `{ "status": "accepted" | "en_route" | "arrived" | "in_progress", "reason": "Optional" }`.
- **200:** Updated booking + history entry. **422:** `INVALID_STATUS_TRANSITION`.

### `POST /api/v1/bookings/:boId/complete` (Role: `provider`, `multipart/form-data`)
- **Fields:** `proof_photo` (required file), `extra_amount` (number >= 0, default 0), `extra_notes` (optional), `receipt_photo` (optional file), `payment_method` (`cash` | `card`, default `cash`).
- **200:** `{ "booking": { "bo_status": "completed" }, "invoice": { "bo_id": 88, "base_price": 250.00, "extra_amount": 0.00, "total_amount": 250.00, "time_taken_minutes": 84, "payment_method": "cash", "payment_status": "paid", "proof_url": "/api/v1/files/bookings/88/proof/..." } }`.

### `GET /api/v1/bookings/:boId/invoice` (Auth)
- Returns formatted invoice from `booking`, `booking_status_history`, and `payment`.

### `POST /api/v1/bookings/:boId/cancel` (Role: `customer` | `provider`)
- **Body:** `{ "can_reason": "Schedule conflict", "can_description": "Need to reschedule" }` -> **200:** Cancelled booking + `cancellations` row.

### `POST /api/v1/bookings/:boId/pay` (Role: `customer`) & `POST /api/v1/payments/webhook` (Gateway Signed)
- `pay` (`Idempotency-Key` header): `{ "pay_payment_method": "card" | "cash" }` -> **200:** `{ "pay_id": 15, "pay_payment_status": "pending" | "paid", "pay_transaction_reference": "HIRAFY-88-...", "checkout_url": "..." }`. **409:** `ALREADY_PAID`.
- `webhook`: Verifies gateway HMAC signature, updates `pay_payment_status` (`paid` | `failed`).

### `POST /api/v1/bookings/:boId/review` (Role: `customer`)
- **Body:** `{ "rev_rating": 5, "rev_comment": "Excellent work!" }` -> **201:** Review + updates `service_provider.sr_avg_rating`. **409:** `ALREADY_REVIEWED`. **422:** `BOOKING_NOT_COMPLETED`.

### `POST /api/v1/bookings/:boId/call-session` (Auth: booking participant)
- **200:** `{ "bo_id": 88, "signaling_channel": "booking:88", "ice_servers": [{ "urls": "stun:stun.l.google.com:19302" }] }`.

---

## 8. Chat, Notifications, Support, Uploads & Admin

### Chat (`/api/v1/conversations`)
- `GET /conversations?search=&page=1&limit=20` -> Inbox list (`conv_id`, `bo_id`, `other_user`, `last_message`, `unread_count`).
- `POST /conversations` -> Body: `{ "bo_id": 88 }` -> **200/201:** Conversation object.
- `GET /conversations/:convId/messages?page=1&limit=30&after_mes_id=0` -> Paginated `message` rows.
- `POST /conversations/:convId/messages` -> Body: `{ "mes_message": "Hello", "mes_message_type": "text" | "image", "mes_media_url": null, "client_temp_id": "uuid" }` -> **201:** Message object.
- `PATCH /conversations/:convId/read` -> Body: `{ "up_to_mes_id": 901 }` -> Updates `mes_read_at = NOW()`.

### Notifications (`/api/v1/notifications`)
- `GET /notifications?unread_only=false&page=1&limit=20` -> Paginated `notification` rows + `unread_count`.
- `PATCH /notifications/:notId/read` -> Marks single notification read.
- `PATCH /notifications/read-all` -> Marks all user notifications read.

### Support (`/api/v1/support/tickets`)
- `POST /support/tickets` -> Body: `{ "com_category": "booking_issue", "subject": "Late arrival", "com_description": "Provider was 30m late", "bo_id": 88, "attachment_url": null }` -> Inserts into `complaints`. **201:** Ticket object.
- `GET /support/tickets?page=1&limit=20` -> Lists user's `complaints`.

### Files (`/api/v1/uploads`, `/api/v1/files/*`)
- `POST /uploads` (`multipart/form-data`): `folder` (`avatars` | `requests` | `chat` | `complaints`), `file` -> **201:** `{ "file_key": "...", "url": "/api/v1/files/..." }`.
- `GET /files/*` (Auth): Validates JWT & resource ownership before streaming file.

### Admin (`/api/v1/admin`, Role: `admin`)
- `GET /admin/providers/pending?page=1&limit=20` -> Providers with `sr_verification_status = 'pending'` + their `provider_documents`.
- `PATCH /admin/providers/:srId/verify` -> Body: `{ "status": "approved" | "rejected", "reason": "Optional" }` -> Updates `provider_documents` (`pd_status`, `pd_verified_by`, `pd_verified_at`) and `service_provider.sr_verification_status`.
- `GET /admin/complaints?status=open&page=1&limit=20` -> Paginated `complaints`.
- `PATCH /admin/complaints/:comId/resolve` -> Body: `{ "com_status": "resolved" | "closed", "com_resolution": "Refund issued / warning sent" }` -> Updates `complaints` (`com_resolved_by`, `com_resolved_at`).
- `POST /admin/categories`, `PATCH /admin/categories/:scId`, `POST /admin/services`, `PATCH /admin/services/:seId` -> Catalog CRUD.

---

## 9. Real-Time Events (Socket.IO)
See [REALTIME_EVENT_CONTRACT.md](file:///c:/Users/LOGHAT%20ELASR/OneDrive/Desktop/srs/SRS-Project/docs/REALTIME_EVENT_CONTRACT.md) for the complete WebSocket handshake, rooms, idempotency, and event payloads.
