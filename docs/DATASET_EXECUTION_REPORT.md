# HIRAFY — Dataset Execution & Live PostgreSQL Verification Report

- **Target Database**: `srs_project` (PostgreSQL `18.4` on `localhost:5432`)
- **Seeder Script**: `database/seed_from_dataset.mjs --ratio 0.02` (2% valid sample)
- **Schema Status**: `database/schema.sql` remains **100% untouched** (23 tables, 12 indexes).
- **Redis Mode**: `USE_IN_MEMORY_REDIS=true` (local Redis server not installed on host; PostgreSQL is 100% live).

---

## 1. Sampling & Cleaning Summary
- **Original CSV rows (`service_feedback_dataset_Last.csv`)**: `300,000`
- **Excluded rows (null `final_rating` / missing keys)**: `759`
- **Valid rows**: `299,241`
- **Sampled rows (`--ratio 0.02`)**: `5,984`
- **Second run (Idempotency check)**: `newly_inserted_bookings: 0` (no duplicates created).

---

## 2. Actual Row Counts in PostgreSQL `srs_project`

| Table | Actual Rows | Notes |
|---|---|---|
| `users` | **10,997** | `5,830` customers + `5,166` providers + `1` admin |
| `service_categories` | **7** | 6 core categories + Moving & Delivery |
| `services` | **15** | Mapped from all 15 `service_type` values in dataset |
| `service_provider` | **5,166** | 5,165 from dataset + 1 Demo verified provider |
| `provider_services` | **5,166** | Every provider linked to their service & EGP price range |
| `addresses` | **5,830** | 1 Egyptian address per customer from `egypt_areas_300k.csv` |
| `service_requests` | **5,984** | Sampled historical completed requests |
| `booking` | **5,984** | 1:1 with sampled requests |
| `booking_status_history` | **5,984** | Audit trail (`completed`) |
| `reviews` | **5,984** | `1..5` integer ratings + punctuality/professionalism summary |

---

## 3. Results of All 14 Live Verification Tests (PostgreSQL 18.4 + Express)

| # | Test Description | Result | Observed Output |
|---|---|---|---|
| 1 | `users` inserted | **PASS** | `10,997` users |
| 2 | Customers & Providers split | **PASS** | `5,830` customers, `5,166` providers, `1` admin |
| 3 | Categories & Services inserted | **PASS** | `7` categories, `15` services |
| 4 | `provider_services` inserted | **PASS** | `5,166` rows |
| 5 | `addresses` inserted | **PASS** | `5,830` rows |
| 6 | `service_requests` & `booking` inserted | **PASS** | `5,984` requests, `5,984` bookings, `5,984` history rows |
| 7 | `reviews` inserted | **PASS** | `5,984` reviews |
| 8 | Zero broken Foreign Keys / orphans | **PASS** | `orphan_providers=0`, `orphan_ps=0`, `orphan_addresses=0`, `orphan_bookings=0`, `orphan_reviews=0` |
| 9 | Zero duplicate emails/IDs | **PASS** | `dup_emails=0`; Idempotency re-run inserted `0` new rows |
| 10 | Every provider has services | **PASS** | `providers_without_services=0` |
| 11 | Every review linked to valid booking | **PASS** | `orphan_reviews=0` |
| 12 | Demo accounts login via API (`POST /api/v1/auth/login`) | **PASS** | Customer (`200`), Provider (`200`) |
| 13 | Catalog & Providers APIs (`GET /categories`, `/services`, `/providers`) | **PASS** | `7` categories (`200`), `15` services (`200`), `5,166` total providers (`200`) |
| 14 | Authenticated profile, addresses & provider dashboard APIs | **PASS** | `/users/me` (`200`), `/addresses` (`200`, `1` row), `/provider/dashboard` (`200`), `/providers/:srId` (`200`), `/providers/:srId/reviews` (`200`) |

---

## 4. Demo Login Accounts (For Presentation & Flutter Testing)
*(Passwords are bcrypt-hashed in PostgreSQL; accounts are `active` and providers are `approved`.)*

| Role | Email | Phone | Password (Demo) |
|---|---|---|---|
| **Customer** | `customer@demo.hirafy.local` | `+201099990001` | `HirafyDemo123!` |
| **Provider (Verified)** | `provider@demo.hirafy.local` | `+201099990002` | `HirafyDemo123!` |
| **Admin** | `admin@demo.hirafy.local` | `+201099990000` | `HirafyDemo123!` |

---

## 5. Known Limitations & Readiness Conclusion
- **Readiness**: PostgreSQL `srs_project` is populated with **2%** of valid dataset records (`5,984` bookings/reviews, `5,166` providers, `5,830` customers) and **ready for Flutter Integration & live demo**.
- **Redis Note**: Live API tests used `USE_IN_MEMORY_REDIS=true` because Redis 7 is not installed on this Windows host; `provider/work-area` Geo filtering requires starting Redis 7 in production/Docker.
- **Scale Option**: Ready to scale to `10%` (`--ratio 0.1`) or `50%` (`--ratio 0.5`) whenever approved.
