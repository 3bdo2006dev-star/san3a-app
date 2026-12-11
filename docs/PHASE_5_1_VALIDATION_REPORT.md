# HIRAFY — Phase 5.1 Technical Consistency & Contract Validation Report

## 1. Issues Identified & Resolved

| # | Area | Issue Found in Phase 5 | Resolution Applied in Phase 5.1 |
|---|---|---|---|
| 1 | **Schema Validation** | Needed explicit column-by-column verification against `database/schema.sql`. | Verified all 23 tables & columns programmatically; documented in `SCHEMA_COMPATIBILITY_REPORT.md`. Confirmed `sc_description`, `se_name`, `mes_read_at`, `rev_comment` all exist. |
| 2 | **API Contract Coverage** | `API_CONTRACT.md` omitted full examples for availability, offers, accept/decline, admin verification/complaints, portfolio, call sessions, favorites, notifications, and support. | Expanded `API_CONTRACT.md` and `API_SPECIFICATION.md` to cover **100% of endpoints** with exact headers, payloads, responses, status codes, and validation rules. |
| 3 | **Booking Concurrency** | Direct booking vs. open request + offers vs. direct acceptance were not formally separated with locking rules. | Created `BOOKING_LIFECYCLE_SPECIFICATION.md` with `SELECT ... FOR UPDATE` row locking, duplicate booking checks, state machine, and post-commit event emission. |
| 4 | **Payment & Wallet** | Card gateway, webhook verification, idempotency, and wallet SQL queries needed explicit boundaries. | Created `PAYMENT_WALLET_SPECIFICATION.md` covering Cash, Gateway-abstracted Card + HMAC webhook, `Idempotency-Key`, failed/pending handling, and exact `payment` SQL queries. |
| 5 | **Auth & OTP State** | Account verification state before/after OTP was not mapped to an existing `users` column. | Mapped verification state to `users.u_status` (`'pending_verification'` -> `'active'`), enforced login block for unverified accounts, OTP purpose separation, and session invalidation on password reset. |
| 6 | **Redis Persistence** | Work areas, radius, and portfolio used Redis without classifying ephemeral vs. persistent data or recovery behavior. | Updated `SYSTEM_ARCHITECTURE.md` with Redis AOF (`appendonly yes`), TTL vs. non-TTL key classification, and honest recovery limitations. |
| 7 | **WebSocket Naming** | `call:invite` vs `call:initiate`, `call:ice` vs `call:ice_candidate`, and REST vs Socket.IO chat duplication risk. | Unified all events in `REALTIME_EVENT_CONTRACT.md` and `REALTIME_ARCHITECTURE.md`; added `client_temp_id` idempotency. |
| 8 | **Security Test Matrix** | Needed explicit test scenarios for RBAC, concurrency, payments, OTP, and private files. | Added 9 mandatory security & concurrency test scenarios to `SECURITY_ARCHITECTURE.md` and `IMPLEMENTATION_PLAN.md`. |

## 2. Remaining Limitations (Due to Frozen `schema.sql`)
1. **Provider Work Area & Portfolio** live in Redis (backed by AOF persistence) rather than PostgreSQL columns/tables.
2. **Itemized Spare Parts** are not separate SQL rows; total invoice amount is stored in `payment.pay_amount` and receipts in Object Storage.
3. **Partial Refunds & Payout Withdrawals** are not supported as separate ledger tables in `schema.sql`.
4. **Support Ticket Subject & Attachment** are embedded/linked rather than dedicated `complaints` columns.
5. **Preferred Language (`EN`/`AR`)** is transmitted per request via `Accept-Language` rather than stored on `users`.
6. **Card Payment Gateway & Voice Media** use clean provider abstractions (no live merchant keys or media server in repo).

`database/schema.sql` remains **100% untouched**.
