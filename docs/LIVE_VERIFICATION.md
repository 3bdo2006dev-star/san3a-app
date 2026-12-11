# HIRAFY Backend — Live Verification Guide (Windows PowerShell)

Use this guide on a Windows machine with **Docker Desktop** (or native PostgreSQL 16 + Redis 7) to perform live end-to-end verification before Flutter integration handoff.

---

## 1. PostgreSQL 16 & Redis 7 (AOF) Setup via Docker Compose

`backend/docker-compose.yml` starts:
- **PostgreSQL 16 (`postgres:16-alpine`)**: Mounts `../database/schema.sql` as `01-schema.sql` and `../database/seed.sql` as `02-seed.sql` into `/docker-entrypoint-initdb.d/` (executed in alphabetical order on a fresh `pgdata` volume).
- **Redis 7 (`redis:7-alpine`)**: Runs with `--appendonly yes --appendfsync everysec` for AOF persistence.

```powershell
cd SRS-Project\backend
docker compose up -d
docker compose ps
```

If you need to re-initialize a fresh database from scratch:
```powershell
docker compose down -v
docker compose up -d
```

---

## 2. Environment Configuration (`.env`)

```powershell
Copy-Item .env.example .env
```

Required variables in `.env` (replace secrets with strong random values; never commit `.env`):
```env
NODE_ENV=development
PORT=3000
CORS_ORIGIN=*
DATABASE_URL=postgresql://hirafy:hirafy_dev_password@localhost:5432/hirafy_db
REDIS_URL=redis://localhost:6379
USE_IN_MEMORY_REDIS=false
JWT_ACCESS_SECRET=replace_with_32_plus_char_random_access_secret
JWT_REFRESH_SECRET=replace_with_32_plus_char_random_refresh_secret
OTP_HMAC_SECRET=replace_with_32_plus_char_random_otp_secret
OTP_DEV_FIXED_CODE=1234
STORAGE_DRIVER=local
STORAGE_LOCAL_DIR=./storage
PAYMENT_GATEWAY=sandbox
PAYMENT_WEBHOOK_SECRET=replace_with_webhook_hmac_secret
FCM_ENABLED=false
```
*(Set `OTP_DEV_FIXED_CODE=` empty in production so random 4-digit codes are generated.)*

---

## 3. Database & Redis Connectivity Verification

### Verify PostgreSQL 16 Tables & Seed Data
```powershell
docker exec -it hirafy-postgres psql -U hirafy -d hirafy_db -c "\dt"
docker exec -it hirafy-postgres psql -U hirafy -d hirafy_db -c "SELECT sc_id, sc_name FROM service_categories ORDER BY sc_id;"
docker exec -it hirafy-postgres psql -U hirafy -d hirafy_db -c "SELECT se_id, sc_id, se_name, se_base_price FROM services ORDER BY se_id;"
```
Expected: **23 tables**, **6 categories**, **7 seeded services**.

### Verify Redis 7 AOF Persistence & Recovery
```powershell
docker exec -it hirafy-redis redis-cli PING
docker exec -it hirafy-redis redis-cli CONFIG GET appendonly
docker exec -it hirafy-redis redis-cli SET live_verify_key "ok"
docker compose restart redis
docker exec -it hirafy-redis redis-cli GET live_verify_key
docker exec -it hirafy-redis redis-cli DEL live_verify_key
```
Expected: `PONG`, `appendonly` = `yes`, and `live_verify_key` survives `restart redis`.

---

## 4. Start Backend & Smoke Tests

```powershell
cd SRS-Project\backend
npm install
npm run build
npm start
```

In a second PowerShell window:
```powershell
# Health check (verifies live Postgres + Redis)
Invoke-RestMethod -Uri "http://localhost:3000/health" | ConvertTo-Json -Depth 5
# Expected: { "success": true, "status": "ok", "dependencies": { "postgres": "up", "redis": "up" } }

# Categories smoke test
Invoke-RestMethod -Uri "http://localhost:3000/api/v1/categories" | ConvertTo-Json -Depth 5
# Expected: 200 OK with 6 categories
```

---

## 5. Payment Amount Query Verification (All 3 Booking Flows)
Both `POST /api/v1/bookings/:boId/complete` and `POST /api/v1/bookings/:boId/pay` compute the agreed price using:
```sql
COALESCE(po.pr_price, sr.seq_budget_min, s.se_base_price, 0)
```
- **Flow A (Direct booking)**: `po.pr_price` is `NULL` -> uses customer's `seq_budget_min` (or `se_base_price`).
- **Flow B (Open request + accepted offer)**: `po.pr_price` is populated -> accepted offer price takes precedence.
- **Flow C (Direct provider acceptance of open request)**: `po.pr_price` is `NULL` -> uses `seq_budget_min` (or `se_base_price`).

---

## 6. End-to-End PowerShell Verification Sequence

```powershell
$base = "http://localhost:3000/api/v1"

# 1. Register Customer & Provider
Invoke-RestMethod -Method Post "$base/auth/register" -ContentType "application/json" -Body '{"role":"customer","full_name":"Youssef Mahmoud","phone":"+201000000001","password":"Password123!"}'
Invoke-RestMethod -Method Post "$base/auth/register" -ContentType "application/json" -Body '{"role":"provider","full_name":"Fares Ayman","phone":"+201000000002","password":"Password123!"}'

# 2. Verify OTP (using OTP_DEV_FIXED_CODE=1234 in dev)
$custAuth = Invoke-RestMethod -Method Post "$base/auth/otp/verify" -ContentType "application/json" -Body '{"target":"+201000000001","code":"1234","purpose":"verify_account"}'
$provAuth = Invoke-RestMethod -Method Post "$base/auth/otp/verify" -ContentType "application/json" -Body '{"target":"+201000000002","code":"1234","purpose":"verify_account"}'

$custHeaders = @{ Authorization = "Bearer $($custAuth.data.access_token)" }
$provHeaders = @{ Authorization = "Bearer $($provAuth.data.access_token)" }

# 3. Customer creates Address
$addr = Invoke-RestMethod -Method Post "$base/addresses" -Headers $custHeaders -ContentType "application/json" -Body '{"ad_label":"Home","ad_address_line":"Station St","ad_city":"El-Mahmoudeya","ad_latitude":31.1845,"ad_longitude":30.5210}'

# 4. Provider sets Craft Service & Work Area, then Admin approves verification
Invoke-RestMethod -Method Post "$base/provider/services" -Headers $provHeaders -ContentType "application/json" -Body '{"services":[{"se_id":2,"prs_ex_years":5,"prs_price_from":150,"prs_price_to":300}]}'
Invoke-RestMethod -Method Put "$base/provider/work-area" -Headers $provHeaders -ContentType "application/json" -Body '{"city":"El-Mahmoudeya","area":"Beheira","lat":31.1845,"lng":30.5210,"radius_km":10}'

# (Seed/promote an admin in psql if testing admin verify endpoint, then approve sr_id)
# UPDATE users SET u_role='admin', u_status='active' WHERE ...;

# 5. Customer creates open Service Request -> Provider submits Offer -> Customer accepts Offer
$reqRes = Invoke-RestMethod -Method Post "$base/requests" -Headers $custHeaders -ContentType "application/json" -Body "{`"se_id`":2,`"ad_id`":$($addr.data.ad_id),`"seq_description`":`"Outlet sparking`",`"seq_budget_min`":250,`"seq_budget_max`":300}"
$seqId = $reqRes.data.request.seq_id

$offerRes = Invoke-RestMethod -Method Post "$base/provider/offers" -Headers $provHeaders -ContentType "application/json" -Body "{`"seq_id`":$seqId,`"pr_price`":260,`"pr_estimated`":60,`"pr_message`":`"Can fix today`"}"
$acceptRes = Invoke-RestMethod -Method Post "$base/offers/$($offerRes.data.pr_id)/accept" -Headers $custHeaders
$boId = $acceptRes.data.booking.bo_id
$convId = $acceptRes.data.conv_id

# 6. Provider transitions booking (en_route -> arrived -> in_progress)
Invoke-RestMethod -Method Patch "$base/bookings/$boId/status" -Headers $provHeaders -ContentType "application/json" -Body '{"status":"en_route"}'
Invoke-RestMethod -Method Patch "$base/bookings/$boId/status" -Headers $provHeaders -ContentType "application/json" -Body '{"status":"arrived"}'
Invoke-RestMethod -Method Patch "$base/bookings/$boId/status" -Headers $provHeaders -ContentType "application/json" -Body '{"status":"in_progress"}'

# 7. Chat message
Invoke-RestMethod -Method Post "$base/conversations/$convId/messages" -Headers $custHeaders -ContentType "application/json" -Body '{"mes_message":"Please call on arrival","client_temp_id":"e2e-msg-1"}'

# 8. Complete booking (multipart with proof_photo) -> Customer submits review
curl.exe -X POST "$base/bookings/$boId/complete" -H "Authorization: Bearer $($provAuth.data.access_token)" -F "payment_method=cash" -F "proof_photo=@sample.jpg;type=image/jpeg"
Invoke-RestMethod -Method Post "$base/bookings/$boId/review" -Headers $custHeaders -ContentType "application/json" -Body '{"rev_rating":5,"rev_comment":"Great work!"}'
```
