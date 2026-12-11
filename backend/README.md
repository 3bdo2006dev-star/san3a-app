# HIRAFY (SAN3A) — Backend Integration & Handoff Guide

This document is the primary handoff guide for the **Flutter integration developer**. Every endpoint, payload, status code, Socket.IO event, and behavior documented below is verified directly against the implemented backend source code.

> **Related Documentation**:
> - [System Architecture](../docs/SYSTEM_ARCHITECTURE.md)
> - [API Specification](../docs/API_SPECIFICATION.md)
> - [API Contract](../docs/API_CONTRACT.md)
> - [Authentication & Authorization](../docs/AUTHENTICATION_AUTHORIZATION.md)
> - [Booking Lifecycle Specification](../docs/BOOKING_LIFECYCLE_SPECIFICATION.md)
> - [Payment & Wallet Specification](../docs/PAYMENT_WALLET_SPECIFICATION.md)
> - [Real-Time Event Contract](../docs/REALTIME_EVENT_CONTRACT.md)
> - [File Storage Strategy](../docs/FILE_STORAGE_STRATEGY.md)
> - [Flutter Integration Guide](../docs/FLUTTER_INTEGRATION_GUIDE.md)
> - [Live Verification Guide](../docs/LIVE_VERIFICATION.md)

---

## 1. Project Overview

**HIRAFY (SAN3A)** is an on-demand home services mobile application connecting **Customers** with **Service Providers (Craftsmen)** across plumbing, electrical, carpentry, painting, AC repair, and cleaning.

### Backend Stack
- **Runtime & Framework**: Node.js + TypeScript + Express
- **Database**: PostgreSQL 16 via `pg` (parameterized SQL directly against [schema.sql](../database/schema.sql) — 23 tables, 12 indexes)
- **State & Caching**: Redis 7 via `ioredis` (OTP challenges, refresh-token sessions, idempotency keys, provider geo/work-area & portfolio)
- **Real-Time**: Socket.IO v4 (live chat, read receipts, booking status updates, notifications, WebRTC call signaling)
- **Validation & Docs**: Zod request validation, Pino structured logging, Swagger/OpenAPI 3.0 (`swagger-ui-express`)

### Communication Split
- **REST APIs (`/api/v1/*`)**: Auth, profiles, addresses, favorites, catalog/search, provider onboarding/docs/availability/wallet, service requests, offers, bookings, payments, reviews, support tickets, and file uploads/downloads.
- **Socket.IO (`wss://<host>`)**: Real-time chat (`message:send`, `message:new`, `message:read_ack`, typing), live `booking:status_changed`, `request:new`, `notification:new`, and WebRTC voice call signaling.

```mermaid
flowchart LR
    Flutter["Flutter Mobile App<br/>(Dio REST + Socket.IO)"] -->|HTTPS / REST + Multipart| Express["Express API (/api/v1)"]
    Flutter <-->|WSS / Socket.IO| Socket["Socket.IO Gateway"]
    Express --> PG["PostgreSQL 16<br/>(23 Tables - schema.sql)"]
    Express --> Redis["Redis 7 (AOF)<br/>(OTP, Sessions, Geo, Portfolio)"]
    Express --> Storage["StorageProvider<br/>(./storage local / S3 prod)"]
    Socket --> PG
    Socket --> Redis
```

---

## 2. Project Structure

```text
SRS-Project/backend/
├── src/
│   ├── app.ts                       # Express app wiring, /health, /api/docs, /api/v1 routers
│   ├── server.ts                    # HTTP server + Socket.IO initialization
│   ├── config/
│   │   ├── env.ts                   # Zod environment variable validation
│   │   ├── database.ts              # pg Pool & withTransaction() helper
│   │   ├── redis.ts                 # RedisStore (IoRedisStore + InMemoryRedisStore)
│   │   └── logger.ts                # Pino logger with secret redaction
│   ├── middleware/
│   │   ├── auth.middleware.ts       # JWT Bearer verification & requireRole() RBAC
│   │   ├── validate.middleware.ts   # Zod validateBody()
│   │   ├── locale.middleware.ts     # Accept-Language (en | ar)
│   │   ├── rateLimit.middleware.ts  # Global (120/min) & Auth (20/15min) limiters
│   │   └── error.middleware.ts      # Centralized error + Multer + PostgreSQL error mapping
│   ├── modules/
│   │   ├── auth/                    # auth.routes.ts, auth.service.ts, auth.schemas.ts
│   │   ├── users/                   # users.routes.ts (profile, avatar, addresses, favorites)
│   │   ├── catalog/                 # catalog.routes.ts (categories, services, providers, reviews)
│   │   ├── providers/               # providers.routes.ts (dashboard, online, work-area, services, availability, docs, wallet, portfolio)
│   │   ├── requests/                # requests.routes.ts (service requests, media, accept/decline, offers)
│   │   ├── bookings/                # bookings.routes.ts, payment.gateway.ts (bookings, status, complete, invoice, pay, webhook, review, call-session)
│   │   ├── chat/                    # chat.routes.ts, chat.service.ts (conversations, messages, read receipts)
│   │   ├── notifications/           # notifications.routes.ts, push.service.ts
│   │   ├── support/                 # support.routes.ts (complaints tickets)
│   │   ├── uploads/                 # uploads.routes.ts, storage.service.ts (magic-byte check + authorized streaming)
│   │   └── admin/                   # admin.routes.ts (back-office verification, complaints, catalog CRUD)
│   ├── realtime/
│   │   └── socket.ts                # Socket.IO JWT auth, rooms, chat, WebRTC call signaling
│   ├── docs/
│   │   └── openapi.ts               # OpenAPI 3.0 specification
│   └── utils/
│       ├── errors.ts                # AppError & Errors factory
│       ├── response.ts              # sendSuccess() envelope helper
│       ├── i18n.ts                  # EN / AR localized messages
│       └── pagination.ts            # parsePagination() & buildPaginationMeta()
├── tests/
│   ├── setup.ts                     # Test env setup (NODE_ENV=test, OTP_DEV_FIXED_CODE=1234)
│   ├── helpers/mockDb.ts            # InMemoryTestDb for unit/integration tests
│   ├── auth.test.ts
│   ├── bookings_payments.test.ts
│   └── security_realtime_files.test.ts
├── docker-compose.yml               # PostgreSQL 16 + Redis 7 (AOF enabled)
├── .env.example
├── jest.config.js
├── tsconfig.json
└── package.json
```

---

## 3. Installation and Local Setup (Windows PowerShell)

```powershell
cd SRS-Project\backend
npm install
Copy-Item .env.example .env
```

### Start PostgreSQL 16 & Redis 7 (Docker Compose)
```powershell
docker compose up -d
docker compose ps
```
`docker-compose.yml` mounts `../database/schema.sql` (`01-schema.sql`) and `../database/seed.sql` (`02-seed.sql`) into PostgreSQL and starts Redis 7 with `--appendonly yes --appendfsync everysec`.

### Run Checks & Start Server
```powershell
npm run typecheck
npm run build
npm test
npm run dev
```

### Environment Variables (`.env.example`)
| Variable | Classification | Example Value | Purpose |
|---|---|---|---|
| `NODE_ENV` | Required | `development` | `development` \| `test` \| `production` |
| `PORT` | Required | `3000` | HTTP & Socket.IO port |
| `CORS_ORIGIN` | Optional | `*` | Allowed CORS origin |
| `DATABASE_URL` | Required | `postgresql://hirafy:hirafy_dev_password@localhost:5432/hirafy_db` | PostgreSQL connection string |
| `REDIS_URL` | Required | `redis://localhost:6379` | Redis connection string |
| `USE_IN_MEMORY_REDIS` | Dev/Test Only | `false` | Set `true` only to bypass Redis in local dev |
| `JWT_ACCESS_SECRET` | Required | `change_me_access_secret_minimum_32_characters_long` | Min 16 chars (32+ recommended) |
| `JWT_REFRESH_SECRET` | Required | `change_me_refresh_secret_minimum_32_characters_long` | Min 16 chars (32+ recommended) |
| `JWT_ACCESS_EXPIRES_IN` | Optional | `15m` | Access token TTL |
| `JWT_REFRESH_EXPIRES_IN` | Optional | `30d` | Refresh token TTL |
| `OTP_HMAC_SECRET` | Required | `change_me_otp_hmac_secret_minimum_32_characters` | HMAC key for OTP hashes |
| `OTP_TTL_SECONDS` | Optional | `300` | OTP expiration (5 min) |
| `OTP_RESEND_COOLDOWN_SECONDS` | Optional | `45` | Resend cooldown |
| `OTP_MAX_ATTEMPTS` | Optional | `5` | Max failed OTP tries before lock |
| `OTP_DEV_FIXED_CODE` | Dev/Test Only | `1234` | Fixed OTP in non-production; leave empty in prod |
| `STORAGE_DRIVER` | Required | `local` | File storage driver (`local`) |
| `STORAGE_LOCAL_DIR` | Optional | `./storage` | Local upload directory |
| `MAX_UPLOAD_SIZE_BYTES` | Optional | `10485760` | 10 MB upload limit |
| `PAYMENT_GATEWAY` | External/Sandbox | `sandbox` | `sandbox` (live Paymob/Stripe not wired yet) |
| `PAYMENT_WEBHOOK_SECRET` | External Secret | `change_me_webhook_hmac_secret` | HMAC-SHA256 webhook verification secret |
| `FCM_ENABLED` | External Service | `false` | `true` when Firebase Admin SDK is configured |

---

## 4. Server Configuration & Flutter Base URLs

- **Default Port**: `3000`
- **API Version Prefix**: `/api/v1`
- **Health / Readiness**: `GET http://localhost:3000/health` (checks `SELECT 1` on PostgreSQL and `health:ping` on Redis; returns `200` if both are `up`, `503` if degraded)
- **Swagger UI**: `http://localhost:3000/api/docs` (OpenAPI JSON: `http://localhost:3000/api/docs.json`)

| Flutter Target | Base REST URL | Socket.IO URL |
|---|---|---|
| **Android Emulator** | `http://10.0.2.2:3000/api/v1` | `http://10.0.2.2:3000` |
| **iOS Simulator** | `http://localhost:3000/api/v1` | `http://localhost:3000` |
| **Physical Device (same Wi-Fi)** | `http://<YOUR_PC_LAN_IP>:3000/api/v1` | `http://<YOUR_PC_LAN_IP>:3000` |

> **Important**: On a physical mobile device, `localhost` refers to the phone itself—not your development computer. Use your PC's LAN IPv4 address (from `ipconfig`).

---

## 5. Implementation vs. Docs Discrepancies (Source Code Is Truth)

1. **Password Reset OTP Flow**: `POST /api/v1/auth/otp/verify` with `purpose: "reset_password"` consumes the OTP via atomic `getDel`. `POST /api/v1/auth/password/reset` *also* verifies and consumes the OTP itself. **Flutter must send the 4-digit code directly to `POST /api/v1/auth/password/reset`** (do not call `/otp/verify` first for password reset).
2. **`GET /api/v1/providers/:srId`**: Returns provider fields, `full_name`, `services[]`, `portfolio[]`, and `recent_reviews[]`. It does **not** include `availability[]`; use `GET /api/v1/provider/availability` for provider schedule management.
3. **`POST /api/v1/bookings/:boId/complete`**: Returns `invoice` with `base_price`, `extra_amount`, `total_amount`, `currency`, `payment_method`, `payment_status`, `proof_url`. It does not return `time_taken_minutes`; compute elapsed time from `booking_status_history` timestamps in `GET /api/v1/bookings/:boId`.
4. **Provider Document Upload**: Accepts multipart field `file` and body field `pd_doc_type` (or `doc_type`).
5. **Webhook Signature Header**: `POST /api/v1/payments/webhook` validates `x-hirafy-signature` (HMAC-SHA256 of JSON body).

---

## 6. Complete API Reference

### Global Headers
```http
Accept: application/json
Content-Type: application/json        # or multipart/form-data for uploads
Accept-Language: en                   # "en" (default) or "ar"
Authorization: Bearer <access_token>  # Required on authenticated endpoints
```

### 6.1 Authentication & OTP (`/api/v1/auth`)
| Method & Path | Auth | Role | Purpose |
|---|---|---|---|
| `POST /api/v1/auth/register` | No | Public | Register `customer` or `provider` (`u_status='pending_verification'`) & send OTP |
| `POST /api/v1/auth/otp/verify` | No | Public | Verify 4-digit OTP, activate account, return JWT tokens |
| `POST /api/v1/auth/otp/resend` | No | Public | Resend OTP (45s cooldown) |
| `POST /api/v1/auth/login` | No | Public | Login with phone/email + password (blocks unverified/suspended) |
| `POST /api/v1/auth/refresh` | No | Public | Rotate refresh token (`TOKEN_REUSE_DETECTED` revokes all sessions) |
| `POST /api/v1/auth/logout` | Yes | Any | Revoke current refresh token |
| `POST /api/v1/auth/password/forgot` | No | Public | Request password-reset OTP |
| `POST /api/v1/auth/password/reset` | No | Public | Verify OTP, set new password, revoke all sessions |

**Register (`POST /api/v1/auth/register`)**:
- Body: `{ "role": "customer"|"provider", "full_name": "string", "phone"?: "string", "email"?: "string", "password": "string(>=8)" }` (at least `phone` or `email` required).
- `201`: `{ "success": true, "message": "...", "data": { "u_id": 1, "u_role": "customer", "otp_target": "+201064634660", "resend_after_seconds": 45 } }`
- Errors: `409`, `422`, `429`.

**Login (`POST /api/v1/auth/login`)**:
- Body: `{ "identifier": "+201064634660", "password": "Password123!" }`
- `200`:
```json
{
  "success": true,
  "message": "Logged in successfully.",
  "data": {
    "access_token": "eyJhbGciOi...",
    "refresh_token": "eyJhbGciOi...",
    "expires_in": 900,
    "user": {
      "u_id": 1,
      "u_f_name": "Youssef",
      "u_l_name": "Mahmoud",
      "u_phone": "+201064634660",
      "u_email": null,
      "u_profile_image": null,
      "u_role": "customer",
      "u_status": "active",
      "sr_id": null
    }
  }
}
```
- Errors: `401`, `403` (`ACCOUNT_NOT_VERIFIED` / `ACCOUNT_SUSPENDED`), `422`, `429`.

### 6.2 Users, Addresses & Favorites
| Method & Path | Auth | Role | Body / Params | Response / Errors |
|---|---|---|---|---|
| `GET /api/v1/users/me` | Yes | Any | — | `200` user + provider summary; `401`, `404` |
| `PATCH /api/v1/users/me` | Yes | Any | `{ full_name?, phone?, email? }` | `200` updated user; `409`, `422` |
| `POST /api/v1/users/me/avatar` | Yes | Any | Multipart `avatar` | `200` `{ u_profile_image }`; `400`, `413`, `422` |
| `GET /api/v1/addresses` | Yes | Any | — | `200` address array |
| `POST /api/v1/addresses` | Yes | Any | `{ ad_address_line, ad_city, ad_label?, ad_area?, ad_latitude?, ad_longitude?, ad_building_num?, ad_floor?, ad_apartment?, ad_additional_notes? }` | `201` address; `422` |
| `PATCH /api/v1/addresses/:adId` | Yes | Owner | Partial address body | `200` address; `403`, `404` |
| `DELETE /api/v1/addresses/:adId` | Yes | Owner | — | `200` `null`; `403`, `404`, `409` (if referenced by booking) |
| `GET /api/v1/favorites` | Yes | `customer` | — | `200` favorited `provider_services` |
| `POST /api/v1/favorites/:prsId` | Yes | `customer` | Path `prsId` | `201` favorite row |
| `DELETE /api/v1/favorites/:prsId` | Yes | `customer` | Path `prsId` | `200` `null` |

### 6.3 Service Categories & Catalog (Public)
| Method & Path | Auth | Query Params | Response |
|---|---|---|---|
| `GET /api/v1/categories` | No | — | `200` active `service_categories[]` |
| `GET /api/v1/services` | No | `sc_id?`, `search?` | `200` active `services[]` |
| `GET /api/v1/providers` | No | `sc_id?`, `se_id?`, `search?`, `lat?`, `lng?`, `sort?=top_rated\|nearest`, `page?`, `limit?` | `200` paginated providers + `distance_km` + `meta` |
| `GET /api/v1/providers/:srId` | No | — | `200` profile, `services[]`, `portfolio[]`, `recent_reviews[]`; `404` |
| `GET /api/v1/providers/:srId/reviews` | No | `rating? (1..5)`, `page?`, `limit?` | `200` `{ summary, reviews }` + `meta` |

### 6.4 Provider Management (`/api/v1/provider`, Auth Required, Role: `provider`)
| Method & Path | Body / Params | Response / Errors |
|---|---|---|
| `GET /api/v1/provider/dashboard` | — | `200` provider stats, `today_earnings`, `completed_jobs_today`, `work_area`, `today_schedule` |
| `PATCH /api/v1/provider/online-status` | `{ "sr_is_online": true }` | `200` `{ sr_is_online }`; `403 PROVIDER_NOT_VERIFIED` |
| `PUT /api/v1/provider/work-area` | `{ "city": "El-Mahmoudeya", "area": "Beheira", "lat": 31.1845, "lng": 30.521, "radius_km": 10 }` | `200` saved work area (Redis Geo) |
| `POST /api/v1/provider/services` | `{ "services": [{ "se_id": 2, "prs_ex_years": 5, "prs_price_from": 150, "prs_price_to": 300, "prs_is_active": true }] }` | `200` upserted `provider_services[]`; `422` |
| `GET /api/v1/provider/availability` | — | `200` `provider_availability[]` |
| `PUT /api/v1/provider/availability` | `{ "slots": [{ "pra_day_of_week": 0..6, "pra_start_time": "09:00", "pra_end_time": "17:00", "pra_is_available": true }] }` | `200` replaced slots |
| `POST /api/v1/provider/unavailability` | `{ "prau_start_datetime": "ISO", "prau_end_datetime": "ISO", "prau_reason?": "..." }` | `201` block; `422` |
| `DELETE /api/v1/provider/unavailability/:prauId` | Path `prauId` | `200` `null`; `403`, `404` |
| `GET /api/v1/provider/documents` | — | `200` `{ sr_verification_status, documents[] }` |
| `POST /api/v1/provider/documents` | Multipart: `file`, `pd_doc_type` (`national_id_front`\|`national_id_back`\|`selfie`), `pd_doc_num?` | `201` doc; `400`, `422` |
| `POST /api/v1/provider/documents/update` | Same as above (sets `sr_verification_status='pending'`, `sr_is_online=false`) | `201` doc |
| `GET /api/v1/provider/wallet` | Query `page?`, `limit?` | `200` `{ total_balance, today_earnings, currency: "EGP", transactions[] }` + `meta` |
| `GET /api/v1/provider/verified-jobs` | — | `200` completed bookings with `proof_key` & `proof_url` |
| `PUT /api/v1/provider/portfolio` | `{ "photo_keys": ["bookings/1/proof/a.jpg"] }` | `200` `{ photo_keys }` |

### 6.5 Service Requests & Offers
| Method & Path | Auth | Role | Body / Params | Response / Errors |
|---|---|---|---|---|
| `POST /api/v1/requests` | Yes | `customer` | `{ se_id, ad_id, sr_id?, seq_description?, seq_scheduled_date?, seq_time_from?, seq_time_to?, seq_budget_min?, seq_budget_max? }` | `201` `{ request, booking }` (`booking` non-null for Flow A); `403`, `404`, `422` |
| `GET /api/v1/requests` | Yes | `customer` | Query `status?`, `page?`, `limit?` | `200` paginated requests |
| `GET /api/v1/requests/:seqId` | Yes | `customer` (Owner) | Path `seqId` | `200` request + `media[]` + `offers[]`; `403`, `404` |
| `POST /api/v1/requests/:seqId/media` | Yes | `customer` (Owner) | Multipart `file` | `201` `service_request_media`; `403`, `404` |
| `GET /api/v1/provider/requests` | Yes | `provider` | Query `tab=pending\|accepted\|completed`, `page?`, `limit?` | `200` paginated requests/bookings |
| `GET /api/v1/provider/requests/:seqId` | Yes | `provider` | Path `seqId` | `200` detail (client phone/street masked if `open`) |
| `POST /api/v1/provider/requests/:seqId/accept` | Yes | `provider` | Path `seqId` | `201` `{ booking, conv_id }`; `403`, `409 REQUEST_ALREADY_TAKEN` |
| `POST /api/v1/provider/requests/:seqId/decline` | Yes | `provider` | Path `seqId` | `200` `{ declined: true }` |
| `POST /api/v1/provider/offers` | Yes | `provider` | `{ seq_id, pr_price, pr_estimated?, pr_message?, pr_expires_at? }` | `201` offer; `409 OFFER_ALREADY_EXISTS` |
| `POST /api/v1/offers/:prId/accept` | Yes | `customer` (Owner) | Path `prId` | `201` `{ booking, conv_id }`; `403`, `404`, `409` |

### 6.6 Bookings, Payments, Reviews, Cancellations & Calls
| Method & Path | Auth | Role | Body / Params | Response / Errors |
|---|---|---|---|---|
| `GET /api/v1/bookings` | Yes | `customer`\|`provider` | Query `status_group?=upcoming\|completed`, `page?`, `limit?` | `200` paginated bookings |
| `GET /api/v1/bookings/:boId` | Yes | Participant\|`admin` | Path `boId` | `200` booking + `history[]` + `payments[]`; `403`, `404` |
| `PATCH /api/v1/bookings/:boId/status` | Yes | `provider` (Assigned) | `{ "status": "accepted"\|"en_route"\|"arrived"\|"in_progress", "reason?": "..." }` | `200` booking; `403`, `422 INVALID_STATUS_TRANSITION` |
| `POST /api/v1/bookings/:boId/complete` | Yes | `provider` (Assigned) | Multipart: `proof_photo` (required), `receipt_photo?`, `extra_amount?`, `payment_method? (cash\|card)` | `200` `{ booking, invoice }`; `409`, `422` |
| `GET /api/v1/bookings/:boId/invoice` | Yes | Participant\|`admin` | Path `boId` | `200` invoice + `proof_url` |
| `POST /api/v1/bookings/:boId/cancel` | Yes | Participant | `{ "can_reason": "...", "can_description?": "..." }` | `200` cancelled booking; `403`, `422` |
| `POST /api/v1/bookings/:boId/pay` | Yes | `customer` (Owner) | Header `Idempotency-Key?`; Body `{ "pay_payment_method": "cash"\|"card" }` | `200` payment + `checkout_url`; `409 ALREADY_PAID` |
| `POST /api/v1/payments/webhook` | Gateway HMAC | — *(Not for Flutter)* | Header `x-hirafy-signature`; Body `{ transaction_reference, status }` | `200` `{ received: true }`; `401` |
| `POST /api/v1/bookings/:boId/review` | Yes | `customer` (Owner) | `{ "rev_rating": 1..5, "rev_comment?": "..." }` | `201` review; `409 ALREADY_REVIEWED`, `422` |
| `POST /api/v1/bookings/:boId/call-session` | Yes | Participant | Path `boId` | `200` `{ bo_id, signaling_channel, ice_servers }` |

### 6.7 Chat, Notifications, Support, Files & Admin
| Method & Path | Auth | Role | Purpose / Body |
|---|---|---|---|
| `GET /api/v1/conversations` | Yes | Participant | Inbox list with `last_message` & `unread_count` |
| `POST /api/v1/conversations` | Yes | Booking Participant | `{ "bo_id": 1 }` -> get/create conversation |
| `GET /api/v1/conversations/:convId/messages` | Yes | Participant | Query `after_mes_id?`, `page?`, `limit?` |
| `POST /api/v1/conversations/:convId/messages` | Yes | Participant | `{ mes_message?, mes_message_type?, mes_media_url?, client_temp_id? }` |
| `PATCH /api/v1/conversations/:convId/read` | Yes | Participant | `{ "up_to_mes_id": 10 }` -> updates `mes_read_at` |
| `GET /api/v1/notifications` | Yes | Owner | Query `unread_only?=true\|false`, `page?`, `limit?` |
| `PATCH /api/v1/notifications/read-all` | Yes | Owner | Marks all user notifications read |
| `PATCH /api/v1/notifications/:notId/read` | Yes | Owner | Marks one notification read |
| `POST /api/v1/support/tickets` | Yes | Any | `{ com_category, subject?, com_description, bo_id?, attachment_url? }` |
| `GET /api/v1/support/tickets` | Yes | Owner | Lists user's `complaints` |
| `POST /api/v1/uploads` | Yes | Any | Multipart `file` + `folder` (`avatars`\|`requests`\|`chat`\|`complaints`) |
| `GET /api/v1/files/*` | Yes | Authorized Owner/Participant/`admin` | Streams private/protected file bytes |
| `GET /api/v1/admin/providers/pending` | Yes | `admin` *(Not for Flutter)* | List providers pending verification |
| `PATCH /api/v1/admin/providers/:srId/verify` | Yes | `admin` *(Not for Flutter)* | `{ "status": "approved"\|"rejected", "reason?": "..." }` |
| `GET /api/v1/admin/complaints` | Yes | `admin` *(Not for Flutter)* | List complaints (`status?`) |
| `PATCH /api/v1/admin/complaints/:comId/resolve` | Yes | `admin` *(Not for Flutter)* | `{ "com_status": "resolved"\|"closed", "com_resolution": "..." }` |
| `POST/PATCH /api/v1/admin/categories(/:scId)` | Yes | `admin` *(Not for Flutter)* | Manage `service_categories` |
| `POST/PATCH /api/v1/admin/services(/:seId)` | Yes | `admin` *(Not for Flutter)* | Manage `services` |

---

## 7. Authentication & Session Management

1. **Registration** creates `users` with `u_status = 'pending_verification'` and sends a 4-digit OTP (5-min TTL, 45s resend cooldown).
2. **Unverified Login Block**: `POST /api/v1/auth/login` returns `403 ACCOUNT_NOT_VERIFIED` until `POST /api/v1/auth/otp/verify` succeeds (`u_status = 'active'`).
3. **Tokens**:
   - `access_token`: JWT (`JWT_ACCESS_EXPIRES_IN=15m`, `expires_in: 900`) sent as `Authorization: Bearer <access_token>`.
   - `refresh_token`: JWT (`JWT_REFRESH_EXPIRES_IN=30d`) stored in Redis (`refresh:{u_id}:{jti}`).
4. **Rotation & Reuse Detection**: `POST /api/v1/auth/refresh` consumes the old `jti` atomically (`getDel`) and issues a new pair. Reusing an old `refresh_token` revokes **all** active sessions (`401 TOKEN_REUSE_DETECTED`).
5. **Password Reset**: `POST /api/v1/auth/password/reset` verifies OTP, updates `u_password_hash`, and revokes all active sessions.
6. **Flutter Storage & Single-Flight Refresh**: Store tokens in `flutter_secure_storage` and use a queued/locked Dio `QueuedInterceptor` so concurrent `401` responses trigger only **one** `/auth/refresh` call.

---

## 8. Response & Error Handling

### Standard Envelopes
- **Success**: `{ "success": true, "message": "...", "data": ..., "meta"?: { "page": 1, "limit": 20, "total": 42, "total_pages": 3, "has_next": true } }`
- **Error**: `{ "success": false, "error": { "code": "...", "message": "...", "details"?: [{ "field": "...", "message": "..." }] } }`

### Supported HTTP Status Codes
| Code | Meaning | Flutter Handling |
|---|---|---|
| `400` | Bad Request (`INVALID_OTP`, `FILE_REQUIRED`) | Show `error.message` |
| `401` | Unauthorized (`UNAUTHORIZED`, `TOKEN_INVALID`, `INVALID_CREDENTIALS`, `TOKEN_REUSE_DETECTED`) | Attempt refresh once; on failure clear tokens & navigate to Login |
| `403` | Forbidden (`ACCOUNT_NOT_VERIFIED`, `ACCOUNT_SUSPENDED`, `PROVIDER_NOT_VERIFIED`, `FORBIDDEN`) | Route to OTP if `ACCOUNT_NOT_VERIFIED`; otherwise show access-denied alert |
| `404` | Not Found | Show empty/not-found state |
| `409` | Conflict (`DUPLICATE_CONTACT`, `REQUEST_ALREADY_TAKEN`, `ALREADY_PAID`, `ALREADY_REVIEWED`) | Refresh screen state & show conflict message |
| `413` | File Too Large (`FILE_TOO_LARGE` > 10 MB) | Prompt user to pick a smaller image |
| `422` | Validation / State Error (`VALIDATION_ERROR`, `INVALID_STATUS_TRANSITION`, `INVALID_FILE_SIGNATURE`) | Map `error.details[].field` to form field errors |
| `429` | Rate Limited (`RATE_LIMITED`, `OTP_COOLDOWN_ACTIVE`, `TOO_MANY_ATTEMPTS`) | Show retry countdown |
| `500` | Internal Server Error | Show generic retry prompt |
| `503` | Service Unavailable (`/health` degraded) | Show maintenance/connectivity banner |

---

## 9. Flutter Integration Architecture (Dart / Dio)

Organize Flutter networking into: `ApiClient` (Dio + `QueuedInterceptor` + `Accept-Language`), `TokenStorage` (`flutter_secure_storage`), typed `*Service` / `*Repository` classes, and `fromJson` models.

```dart
final dio = Dio(BaseOptions(
  baseUrl: 'http://10.0.2.2:3000/api/v1',
  connectTimeout: const Duration(seconds: 15),
  receiveTimeout: const Duration(seconds: 15),
  headers: {'Accept': 'application/json'},
));

// GET example
final res = await dio.get('/categories');
final categories = (res.data['data'] as List).map((e) => Category.fromJson(e)).toList();

// POST example
final loginRes = await dio.post('/auth/login', data: {'identifier': phone, 'password': pwd});
final accessToken = loginRes.data['data']['access_token'] as String;

// Multipart upload example
final form = FormData.fromMap({
  'pd_doc_type': 'national_id_front',
  'file': await MultipartFile.fromFile(path, filename: 'id.jpg'),
});
await dio.post('/provider/documents', data: form);
```
See [FLUTTER_INTEGRATION_GUIDE.md](../docs/FLUTTER_INTEGRATION_GUIDE.md) for the full `AuthInterceptor` and `UserModel` example.

---

## 10. Complete Customer & Provider Workflows

### Customer Workflow
1. `POST /auth/register` (`role: "customer"`) -> `POST /auth/otp/verify` -> `access_token`
2. `GET /users/me` / `PATCH /users/me` -> `POST /addresses` (`ad_id`)
3. `GET /categories` -> `GET /providers?sc_id=2` -> `GET /providers/:srId` -> `GET /providers/:srId/reviews`
4. **Create Request**:
   - **Flow A (Direct Booking)**: `POST /requests` with `sr_id` -> creates `service_requests` (`direct_pending`) + `booking` (`pending`).
   - **Flow B (Open Request + Offers)**: `POST /requests` (no `sr_id`) -> provider calls `POST /provider/offers` (`pr_id`) -> customer calls `POST /offers/:prId/accept` -> returns `{ booking, conv_id }`.
   - **Flow C (Direct Provider Acceptance)**: `POST /requests` (no `sr_id`) -> provider calls `POST /provider/requests/:seqId/accept` -> returns `{ booking, conv_id }`.
5. `GET /bookings?status_group=upcoming` -> `GET /bookings/:boId` -> Chat via `/conversations/:convId/messages` or Socket.IO.
6. Payment (`POST /bookings/:boId/pay` if card, or collected as cash on `complete`) -> `GET /bookings/:boId/invoice` -> `POST /bookings/:boId/review`.
7. Favorites: `POST /favorites/:prsId`, `GET /favorites` | Notifications: `GET /notifications`.

### Provider Workflow
1. `POST /auth/register` (`role: "provider"`) -> `POST /auth/otp/verify`
2. `POST /provider/services` -> `PUT /provider/work-area` -> `PUT /provider/availability`
3. Upload 3 docs via `POST /provider/documents` (`national_id_front`, `national_id_back`, `selfie`) -> wait for Admin `PATCH /admin/providers/:srId/verify` (`sr_verification_status = 'approved'`).
4. `PATCH /provider/online-status` (`sr_is_online: true`) -> `GET /provider/dashboard`.
5. `GET /provider/requests?tab=pending` -> `POST /provider/offers` **or** `POST /provider/requests/:seqId/accept` (or `/decline`).
6. Execution: `PATCH /bookings/:boId/status` (`en_route` -> `arrived` -> `in_progress`) -> `POST /bookings/:boId/complete` (with `proof_photo`, optional `extra_amount`, `receipt_photo`).
7. Earnings & Portfolio: `GET /provider/wallet`, `GET /provider/verified-jobs`, `PUT /provider/portfolio`.

---

## 11. Booking & Payment Rules

- **Allowed Transitions**: `pending -> accepted` (Flow A), `accepted -> en_route -> arrived -> in_progress -> completed`. Backward or skipped transitions return `422 INVALID_STATUS_TRANSITION`.
- **Concurrent Acceptance**: `POST /provider/requests/:seqId/accept` and `POST /offers/:prId/accept` lock `service_requests` with `SELECT ... FOR UPDATE`; only **one** provider can win (`201`), others receive `409 REQUEST_ALREADY_TAKEN`.
- **Cancellation**: `POST /bookings/:boId/cancel` is allowed before `in_progress` / `completed` / `cancelled`.
- **Payment Amount Resolution**: `COALESCE(po.pr_price, sr.seq_budget_min, s.se_base_price, 0)` (+ `extra_amount` once on `/complete`).
- **Cash vs. Card**:
  - **Cash**: Marked `pay_payment_status = 'paid'` immediately on `/complete` or `/pay`.
  - **Card**: Abstracted via `SandboxPaymentGateway` (no live merchant gateway configured yet). Returns `checkout_url` and awaits signed `POST /payments/webhook`.
  - **Limitations**: No wallet payout/withdrawal or partial refund ledger exists in `schema.sql`.

---

## 12. Socket.IO & Real-Time Integration

- **URL**: `ws(s)://<host>` | **Auth**: `auth: { "token": "<access_token>" }`
- **Auto-joined rooms**: `user:{u_id}`, `provider:{sr_id}` (if provider).
- **Client -> Server Events**:
  - `conversation:join` `{ conv_id }` (ack `{ ok: true | false }`)
  - `conversation:leave` `{ conv_id }`
  - `message:send` `{ conv_id, mes_message?, mes_message_type?, mes_media_url?, client_temp_id? }` (ack `{ ok, data }`; `client_temp_id` prevents duplicates for 5 min)
  - `message:read` `{ conv_id, up_to_mes_id }`
  - `typing:start` / `typing:stop` `{ conv_id }`
  - `call:initiate` `{ bo_id, offer_sdp }`, `call:accept` `{ bo_id, answer_sdp }`, `call:reject` `{ bo_id, reason? }`, `call:ice_candidate` `{ bo_id, candidate }`, `call:end` `{ bo_id }`
- **Server -> Client Events**: `message:new`, `message:read_ack`, `typing:start`, `typing:stop`, `request:new`, `booking:status_changed`, `notification:new`, `call:incoming`, `call:accepted`, `call:rejected`, `call:ice_candidate`, `call:ended`, `error` (`{ code, message }`).

```dart
import 'package:socket_io_client/socket_io_client.dart' as IO;

final socket = IO.io('http://10.0.2.2:3000', IO.OptionBuilder()
  .setTransports(['websocket'])
  .setAuth({'token': accessToken})
  .enableReconnection()
  .build());

socket.onConnect((_) {
  socket.emitWithAck('conversation:join', {'conv_id': convId}, ack: (res) {});
});
socket.on('message:new', (data) { /* append message */ });
socket.on('booking:status_changed', (data) { /* update booking UI */ });
socket.on('notification:new', (data) { /* show notification */ });
```

---

## 13. File Upload & Storage

- **Endpoints**: `POST /api/v1/uploads`, `POST /api/v1/users/me/avatar`, `POST /api/v1/provider/documents`, `POST /api/v1/provider/documents/update`, `POST /api/v1/requests/:seqId/media`, `POST /api/v1/bookings/:boId/complete`.
- **Constraints**: Max **10 MB** (`MAX_UPLOAD_SIZE_BYTES`), allowed types: `image/jpeg`, `image/png`, `image/webp`, `application/pdf`, verified by **magic-byte signature** (`422 INVALID_FILE_SIGNATURE` on mismatch).
- **Private Retrieval**: Files are served only via `GET /api/v1/files/*` with `Authorization: Bearer <access_token>`. `provider_documents` are restricted to the owning provider or `admin`; `bookings` files to booking participants or `admin`. **Use Dio with `Authorization` header (e.g., `ResponseType.bytes`) rather than unauthenticated `Image.network(url)`.**

---

## 14. Notifications

- **REST**: `GET /api/v1/notifications`, `PATCH /api/v1/notifications/:notId/read`, `PATCH /api/v1/notifications/read-all`.
- **Real-Time**: `notification:new` over Socket.IO.
- **Push (FCM)**: Abstracted behind `LoggingPushService` (`FCM_ENABLED=false` by default). Production push delivery requires wiring Firebase Admin SDK credentials.

---

## 15. Database & Redis Overview (IDs to Retain in Flutter)

- **Authoritative Schema**: `../database/schema.sql` (23 tables, untouched).
- **Key IDs to retain**: `u_id`, `sr_id` (if provider), `ad_id`, `sc_id`, `se_id`, `prs_id`, `seq_id`, `pr_id`, `bo_id`, `conv_id`, `mes_id`, `not_id`.
- **Redis**: Stores OTPs/sessions (TTL) and provider `work_area` + `portfolio` (no TTL, requires Redis AOF `--appendonly yes`). If Redis is wiped without AOF backup, providers must re-save work area and portfolio.

---

## 16. Testing & Troubleshooting

- **Run Automated Tests**: `npm test` (Jest + Supertest).
  - **Verified Passing (3 suites, 7/7 tests)**: [auth.test.ts](../backend/tests/auth.test.ts), [bookings_payments.test.ts](../backend/tests/bookings_payments.test.ts), [security_realtime_files.test.ts](../backend/tests/security_realtime_files.test.ts) using `InMemoryTestDb` and `InMemoryRedisStore`.
  - **Pending**: Live PostgreSQL 16 + Redis 7 verification on a host with Docker Desktop (see [LIVE_VERIFICATION.md](../docs/LIVE_VERIFICATION.md)).
- **Common Issues**:
  - `Connection refused` on physical device -> use PC LAN IP instead of `localhost`.
  - `401 TOKEN_INVALID` -> access token expired (`15m`), call `/auth/refresh`.
  - `422 INVALID_FILE_SIGNATURE` -> file extension does not match actual image/PDF bytes.
  - Socket.IO `connect_error` -> missing/expired `auth.token`.

---

## 17. Flutter Integration Checklist

- [ ] **Required**: Backend reachable & `GET /health` returns `200` (`postgres: up`, `redis: up`)
- [ ] **Required**: Base URL configured for Emulator / Simulator / Physical device
- [ ] **Required**: Dio + `QueuedInterceptor` + `flutter_secure_storage` configured
- [ ] **Required**: `Accept-Language: en | ar` header wired
- [ ] **Required**: Registration, OTP verification, Login, Refresh, & Password Reset wired
- [ ] **Required**: Customer discovery, request/offer/booking, payment, & review flows wired
- [ ] **Required**: Provider onboarding, document upload, online toggle, job execution, & wallet wired
- [ ] **Required**: Authorized file upload & authenticated `/api/v1/files/*` image loading wired
- [ ] **Required**: Socket.IO connected with `client_temp_id` chat deduplication & notifications
- [ ] **Optional**: WebRTC peer-to-peer voice call UI wired to `call:*` events
- [ ] **Pending External Config**: Live SMS/Email OTP provider, live Card Payment Gateway, and Firebase Admin SDK (`FCM_ENABLED=true`)
