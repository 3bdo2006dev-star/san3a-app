# HIRAFY — Authentication & Authorization Architecture

## 1. Account Verification State (Using `users.u_status` — No Schema Change)
`users.u_status` (`VARCHAR(30) NOT NULL DEFAULT 'active'`) represents account lifecycle state without adding any column:
- `'pending_verification'`: Set on `POST /api/v1/auth/register` until the 4-digit OTP is verified.
- `'active'`: Set atomically upon successful `POST /api/v1/auth/otp/verify`.
- `'suspended'`: Admin-disabled account.

**Login Restriction for Unverified Accounts**:
- `POST /api/v1/auth/login` checks `u_status`:
  - If `u_status === 'pending_verification'`: returns `403 ACCOUNT_NOT_VERIFIED` and triggers/allows OTP resend so the Flutter app can route directly to the OTP screen.
  - If `u_status === 'suspended'`: returns `403 ACCOUNT_SUSPENDED`.
  - Only `u_status === 'active'` receives JWT tokens.

---

## 2. OTP Security, Purpose Separation & Replay Prevention
- **Purpose Separation**: Redis keys include the explicit purpose:
  - `otp:verify_account:{target}` (Account activation after registration)
  - `otp:reset_password:{target}` (Password recovery)
  - An OTP generated for `verify_account` **cannot** be used for `reset_password` and vice versa.
- **Expiration & Attempt Limits**:
  - 4-digit code stored as HMAC-SHA256 hash in Redis with **300s (5 min) TTL**.
  - Resend cooldown: **45s** (`otp:cooldown:{purpose}:{target}`).
  - Attempt counter: max **5 failed attempts** per OTP; on 5th failure, the OTP key is deleted (`429 TOO_MANY_ATTEMPTS`) and user must request a new code.
- **Replay Prevention**:
  - Verification uses atomic Redis `GETDEL` / Lua script so the same OTP can **never** be verified twice, even under concurrent requests.

---

## 3. JWT Tokens, Refresh Rotation & Session Invalidation
- **Access Token (JWT)**: `15m` expiry, payload `{ sub: u_id, role: u_role, sr_id: number | null, jti }`.
- **Refresh Token (JWT)**: `30d` expiry, `jti` stored in Redis set `user_sessions:{u_id}` and key `refresh:{u_id}:{jti}`.
- **Rotation & Reuse Detection**:
  - `POST /api/v1/auth/refresh` atomically deletes old `refresh:{u_id}:{jti}` and issues a new pair.
  - If a previously rotated/revoked `jti` is presented again, **all** sessions in `user_sessions:{u_id}` are immediately revoked (`401 TOKEN_REUSE_DETECTED`).
- **Session Invalidation on Password Reset**:
  - `POST /api/v1/auth/password/reset` updates `users.u_password_hash` and deletes **all** keys in `user_sessions:{u_id}`, forcing re-login on all devices.

---

## 4. Authorization (RBAC & Resource Ownership)
- `u_role` (`customer`, `provider`, `admin`) and `sr_id` are always derived from the verified JWT / database—never trusted from client input.
- `POST /api/v1/auth/register` only accepts `role: 'customer' | 'provider'` (`admin` accounts are seeded/provisioned server-side).
- **Ownership Middleware**: Every `:boId`, `:seqId`, `:adId`, `:convId`, `:notId` route verifies `auth.u_id` or `auth.sr_id` ownership in PostgreSQL before returning or mutating data.
- **Contact Privacy Rule**: Customer phone and exact street address are masked on `service_requests` until a `booking` is accepted (`bo_status IN ('accepted', 'en_route', 'arrived', 'in_progress')`).
