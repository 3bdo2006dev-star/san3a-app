# HIRAFY — Backend Implementation Plan (Validated Phase 5.1)

## Step 1: Project Scaffolding & Infrastructure
- Initialize `SRS-Project/backend/` with TypeScript, Express, `pg`, `ioredis`, `zod`, `jsonwebtoken`, `bcryptjs`, `multer`, `socket.io`, `helmet`, `cors`, `express-rate-limit`, `pino`, `swagger-ui-express`, `jest`, `supertest`.
- Add `docker-compose.yml` (PostgreSQL 16 loading `../database/schema.sql` read-only + Redis 7 with `appendonly yes`) and `.env.example`.
- Add `database/seed.sql` (idempotent seed data for the 6 categories, services, sample admin/providers/customers) **without modifying `schema.sql`**.

## Step 2: Core Middleware, Config & Utilities
- Env validation (Zod), `pg` pool + `withTransaction()` helper, Redis client (with in-memory test mock), Pino logger with secret redaction, centralized error handler, Zod validator, i18n (`en`/`ar`) helper, pagination helper.

## Step 3: Authentication & Authorization Module
- Register (`u_status = 'pending_verification'`), OTP verify/resend (Redis HMAC + `GETDEL` + 45s cooldown + 5-attempt lock), Login (blocks unverified/suspended), Refresh rotation with reuse detection, Logout, Forgot/Reset password (invalidates all sessions), JWT & RBAC middleware.

## Step 4: Users, Addresses, Favorites, Catalog & Discovery
- Profile, avatar upload, saved addresses, favorites, categories, services, provider search/filter/sort (with Redis Geo distance), provider public profile & filtered reviews.

## Step 5: Provider, Requests, Offers, Bookings, Payments & Admin
- Provider craft services, availability/unavailability, work area (Redis Geo), document uploads + Admin verification, verified portfolio, service requests + media, offers, `SELECT ... FOR UPDATE` request acceptance, strict booking state machine, proof-of-work + cash/gateway-abstracted card payments + webhook + wallet + reviews + cancellations.

## Step 6: Real-Time Chat, Notifications, Calls, Support & Secure Files
- Socket.IO gateway (`REALTIME_EVENT_CONTRACT.md`) with `client_temp_id` idempotency, post-commit emission, WebRTC call signaling, `notification` + FCM abstraction, `complaints` support tickets, authorized file streaming.

## Step 7: OpenAPI/Swagger, Automated Tests & Flutter Integration Guide
- Complete Swagger UI at `/api/docs`.
- Automated unit, integration, RBAC, and all 9 mandatory security/concurrency tests (`SECURITY_ARCHITECTURE.md`).
- Final `FLUTTER_INTEGRATION_GUIDE.md` (with Dart models & Dio interceptor) and `backend/README.md`.
