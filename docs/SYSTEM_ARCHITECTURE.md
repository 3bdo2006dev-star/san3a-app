# HIRAFY — System Architecture

## 1. Architectural Overview
HIRAFY's backend is a modular, layered **REST + WebSocket** service built with **Node.js (TypeScript)**, **Express**, **PostgreSQL** (`pg` parameterized queries directly against the authoritative `database/schema.sql`), **Redis**, and **Socket.IO**, exposing **OpenAPI 3.0 / Swagger** documentation for the independent Flutter & Integration teams.

### Why Direct Parameterized SQL (`pg`) Over Schema-Mutating ORMs?
- `database/schema.sql` is **100% frozen** (23 tables, 12 indexes).
- Using `pg` with typed repository queries guarantees zero schema drift, zero accidental migrations, exact preservation of `BIGSERIAL` IDs, `CHECK` constraints, `UNIQUE` constraints, and explicit `BEGIN ... COMMIT` transactions.

---

## 2. Layered Modular Structure

```text
backend/
├── src/
│   ├── config/          # Env validation (Zod), DB pool, Redis client, logger (Pino)
│   ├── middleware/      # Auth (JWT), RBAC, rate-limit, Zod validation, i18n, error handler
│   ├── modules/
│   │   ├── auth/        # Register, Login, OTP, Refresh rotation, Logout, Password Reset
│   │   ├── users/       # Profile, Personal Info, Addresses, Favorites
│   │   ├── catalog/     # Service Categories, Services, Provider Discovery & Search
│   │   ├── providers/   # Provider Profile, Services, Availability, Work Area, Docs, Wallet, Portfolio
│   │   ├── requests/    # Service Requests, Media, Provider Offers
│   │   ├── bookings/    # Bookings, Status Machine, History, Cancellations, Invoices, Payments, Reviews
│   │   ├── chat/        # Conversations, Participants, Messages, Read Receipts
│   │   ├── notifications/# Notification history, Read/Unread, FCM push dispatch
│   │   ├── support/     # Help & Support tickets (complaints)
│   │   ├── admin/       # Provider document verification, Complaint resolution, Catalog management
│   │   └── uploads/     # Secure multipart upload & authorized file retrieval
│   ├── realtime/        # Socket.IO server, JWT handshake, rooms, chat/booking/call signaling
│   ├── docs/            # OpenAPI 3.0 spec & Swagger UI
│   └── utils/           # Pagination, geo-distance, localization (EN/AR), error classes
├── tests/               # Unit, integration, RBAC, concurrency, and security tests (Jest + Supertest)
├── .env.example
└── docker-compose.yml   # PostgreSQL (loads ../database/schema.sql) + Redis (AOF enabled)
```

---

## 3. Redis Data Lifecycle, Persistence & Recovery Strategy

Because `schema.sql` is frozen, Redis serves **two distinct roles** that must be separated operationally:

| Category | Redis Key Pattern | TTL / Persistence | Data-Loss & Recovery Behavior |
|---|---|---|---|
| **Ephemeral Cache / Security** | `otp:{purpose}:{target}` | 5 min TTL | Safe to lose on restart; user simply requests a new OTP. |
| **Ephemeral Cache / Security** | `otp:cooldown:{target}` | 45 sec TTL | Safe to lose; rate-limiter resets cleanly. |
| **Ephemeral Cache / Security** | `chat:idempotency:{u_id}:{temp_id}` | 5 min TTL | Safe to lose; short-lived deduplication window. |
| **Ephemeral Cache / Security** | `payment:idempotency:{key}` | 24 hr TTL | Safe to lose; DB `pay_transaction_reference` still guards duplicates. |
| **Session State** | `refresh:{u_id}:{jti}` | 30 day TTL | Persisted via AOF; if lost, users re-authenticate via `/login`. |
| **Application Data (No SQL Table)** | `providers:geo` (Geo Set) & `provider:work_area:{sr_id}` | **No TTL** (Persistent) | **Requires Redis AOF (`appendonly yes`, `appendfsync everysec`) + RDB snapshots.** If Redis data is completely lost, providers are prompted to re-confirm their Work Area & Radius. |
| **Application Data (No SQL Table)** | `provider:portfolio:{sr_id}` (JSON list of verified photo keys) | **No TTL** (Persistent) | Backed by Redis AOF + RDB; underlying proof photos remain safely in Object Storage (`bookings/{bo_id}/proof/`). |
| **Ephemeral Dismissals** | `provider:declined:{sr_id}` | 7 day TTL | Safe to lose; declined open requests may reappear if expired. |

---

## 4. Handling the 7 Schema Limitations (Without Modifying `schema.sql`)

| Limitation | Technical Solution | Honest Limitation / Tradeoff |
|---|---|---|
| 1. **Provider Work Area & Radius** | Redis Geo (`providers:geo`) + Redis hash (`provider:work_area:{sr_id}`). Never repurposes customer `addresses`. | Relies on Redis AOF/RDB persistence rather than PostgreSQL relational storage. |
| 2. **Job Proof-of-Work & Spare Parts** | Timestamps stored in `booking_status_history`; proof photos & receipts in Object Storage (`bookings/{bo_id}/...`); total amount (`base + extra`) in `payment.pay_amount`. | Itemized spare-parts line items cannot be queried as separate SQL rows without a future `booking_extra_items` table. |
| 3. **Provider Verified Portfolio** | Derived from completed `booking` records + Object Storage proof photos; curated selection stored in Redis (`provider:portfolio:{sr_id}`). | Curated selection relies on Redis AOF persistence. |
| 4. **OTP & Refresh Tokens** | Redis with strict TTLs, attempt counters, and atomic rotation/revocation. | Requires Redis in production (in-memory adapter used in unit tests). |
| 5. **Support Subject & Attachment** | Stored in `complaints` (`com_category`, `com_description` prefixed with `[Subject] ...`), attachment in Object Storage (`complaints/{com_id}/`). | Subject & attachment URL are not separate filterable SQL columns. |
| 6. **Preferred Language (`EN`/`AR`)** | Sent per request via `Accept-Language: en | ar` header. | Not persisted server-side across devices. |
| 7. **In-App Voice Call** | Ephemeral WebRTC signaling over Socket.IO + optional call-session token endpoint. | No `call_logs` table in PostgreSQL. |
