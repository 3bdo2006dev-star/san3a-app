# HIRAFY — Security Architecture & Test Matrix

## 1. Threat Mitigations

| Threat | Mitigation |
|---|---|
| **SQL Injection** | 100% parameterized queries (`$1, $2, ...`) via `pg` Pool; allowlisted sort columns only. |
| **Broken Access Control / IDOR** | Every protected route verifies JWT `u_id` + `u_role` and DB resource ownership (`bo.u_id`, `bo.sr_id`, `seq.u_id`, `ad.u_id`, `conversation_participants`). |
| **Mass Assignment** | Strict Zod `.strict()` DTO validation; privileged fields (`u_role`, `u_status`, `sr_verification_status`) rejected on user-facing update routes. |
| **Brute Force / OTP Abuse** | Redis-backed rate limits: `/auth/login` (10/15m), `/auth/otp/verify` (5 attempts/OTP), `/auth/otp/resend` (45s cooldown), global limiter (100/m). |
| **Token Misuse** | Short-lived Access JWT (`15m`), rotated Refresh JWT (`30d`) with reuse-detection revoking all `user_sessions:{u_id}`, password reset revoking all sessions. |
| **Sensitive Data Exposure** | `u_password_hash` never serialized; customer contact masked on open `service_requests` until booking acceptance; `provider_documents` accessible only to owner or `admin`. |
| **File Upload Abuse** | 10 MB limit, MIME + magic-byte verification, UUID filenames, stored outside public webroot. |
| **Webhook Spoofing** | Payment webhook requires valid gateway HMAC signature over raw body. |

## 2. Mandatory Security & Concurrency Test Scenarios (Phase 7)
1. **Role Permissions (RBAC)**: Customer blocked from `/provider/*` and `/admin/*` (`403`); Provider blocked from `/admin/*` and customer-only booking creation (`403`).
2. **Unauthorized Resource Access (IDOR)**: Customer A cannot read/cancel/pay/review Customer B's booking or address (`403`); Provider A cannot transition Provider B's booking (`403`).
3. **Concurrent Booking Acceptance**: Two providers call `POST /api/v1/provider/requests/:seqId/accept` simultaneously -> `SELECT ... FOR UPDATE` ensures exactly **one** succeeds (`200`/`201`) and the second receives `409 REQUEST_ALREADY_TAKEN`.
4. **Duplicate Payments**: Calling `POST /api/v1/bookings/:boId/complete` or `POST /api/v1/bookings/:boId/pay` twice for an already-paid booking is rejected (`409`) or returns idempotently without creating a second `'paid'` row.
5. **OTP Brute Force & Replay**: 5 wrong OTP attempts lock/delete the OTP (`429`); reusing an already-verified OTP fails (`400 INVALID_OTP`).
6. **Refresh Token Reuse**: Reusing a rotated refresh token triggers `401 TOKEN_REUSE_DETECTED` and invalidates all active sessions for that user.
7. **Unauthorized Private File Access**: Unauthenticated user or another customer/provider requesting `GET /api/v1/files/provider_documents/...` receives `401`/`403`.
8. **Unauthorized Conversation Access**: Non-participant attempting `GET /conversations/:convId/messages`, `POST /messages`, or Socket.IO `conversation:join` receives `403`.
9. **Invalid Booking Transitions**: Attempting `accepted -> completed` directly (skipping `in_progress`) or mutating a `cancelled`/`completed` booking returns `422 INVALID_STATUS_TRANSITION`.
