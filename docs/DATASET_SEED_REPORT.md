# HIRAFY — Dataset Seed & Verification Report

## 1. Dry-Run Sampling Results (`--ratio 0.5`)
Executed `python SRS-Project\database\seed_from_dataset.py --ratio 0.5 --dry-run`:

| Metric | Count |
|---|---|
| Original `service_feedback_dataset_Last.csv` rows | 300,000 |
| Excluded rows (null `final_rating`) | 759 |
| Valid rows | 299,241 |
| **Selected 50% sample** | **149,620** |
| Unique Technicians extracted | 19,990 (from 20,000 in `tech_table.csv`) |
| Unique Customers extracted | 85,475 |
| Categories (`service_categories`) | 7 |
| Services (`services`) | 16 |
| Demo Accounts (`admin`, `customer`, `provider`) | 3 |

## 2. Live Execution Status: **PENDING DATABASE CREDENTIALS**
- `postgresql-x64-18` is running on `localhost:5432`, but `psql` prompts for the `postgres` password and `hirafy_db` has not been created/configured in `.env` yet.
- Also ensure Python packages `psycopg2-binary` and `bcrypt` are installed (`pip install psycopg2-binary bcrypt`) when running `seed_from_dataset.py`.

## 3. Demo Login Accounts (Created by `seed_from_dataset.py`)
All demo accounts use `bcrypt` password hashing (compatible with `auth.service.ts`) and `u_status = 'active'` (OTP already verified):

| Role | Email | Phone | Password |
|---|---|---|---|
| **Customer (Demo)** | `customer@demo.hirafy.local` | `+201099990001` | `HirafyDemo123!` |
| **Provider (Demo, Verified)** | `provider@demo.hirafy.local` | `+201099990002` | `HirafyDemo123!` |
| **Admin (Demo)** | `admin@demo.hirafy.local` | `+201099990000` | `HirafyDemo123!` |

*(Dataset users use `cust_<customer_id>@demo.hirafy.local` and `tech_<technician_id>@demo.hirafy.local` with password `HirafyDemo123!`.)*

## 4. How to Run Live Seeding & Post-Seed Verification
```powershell
# 1. Create database & schema (once)
& "C:\Program Files\PostgreSQL\18\bin\psql.exe" -U postgres -c "CREATE DATABASE hirafy_db;"
& "C:\Program Files\PostgreSQL\18\bin\psql.exe" -U postgres -d hirafy_db -f SRS-Project\database\schema.sql

# 2. Install Python deps & run 50% seeder
pip install psycopg2-binary bcrypt
python SRS-Project\database\seed_from_dataset.py --ratio 0.5 --database-url "postgresql://postgres:<PASSWORD>@localhost:5432/hirafy_db"
```
