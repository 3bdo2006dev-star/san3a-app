"""
HIRAFY Dataset ETL & Seeder
Reads CSV files from SRS-Project/dataset/srs dataset/ and populates PostgreSQL
strictly conforming to database/schema.sql without modifying schema.sql.

Usage:
  python seed_from_dataset.py --ratio 0.5 --dry-run
  python seed_from_dataset.py --ratio 0.5 --database-url postgresql://user:pass@localhost:5432/hirafy_db
"""
import argparse
import csv
import os
import sys
from collections import defaultdict
from datetime import datetime, timedelta, timezone
from pathlib import Path

try:
    import bcrypt
except ImportError:
    bcrypt = None

try:
    import psycopg2
    from psycopg2.extras import execute_values
except ImportError:
    psycopg2 = None
    execute_values = None

ROOT_DIR = Path(__file__).resolve().parent.parent
DATASET_DIR = ROOT_DIR / "dataset" / "srs dataset"

# Map all 15 dataset service_types -> (sc_id, se_id, se_name, se_base_price, se_estimated_duration, se_pricing_type)
SERVICE_MAP = {
    "plumbing": (1, 1, "Leak & Pipe Repair", 180.00, 60, "fixed"),
    "electrical": (2, 2, "Electrical Repair", 250.00, 60, "hourly"),
    "carpentry": (3, 4, "Furniture & Door Carpentry", 200.00, 90, "hourly"),
    "painting": (4, 5, "Interior Room Painting", 250.00, 240, "hourly"),
    "ac_repair": (5, 6, "AC Maintenance & Repair", 300.00, 75, "fixed"),
    "cleaning": (6, 7, "Deep Home Cleaning", 350.00, 180, "fixed"),
    "appliance_repair": (2, 8, "Appliance Repair", 220.00, 75, "fixed"),
    "it_support": (2, 9, "Computer & IT Support", 200.00, 60, "hourly"),
    "satellite_installation": (2, 10, "Satellite & Dish Installation", 180.00, 60, "fixed"),
    "furniture_assembly": (3, 11, "Furniture Assembly", 220.00, 90, "fixed"),
    "locksmith": (3, 12, "Locksmith & Keys", 150.00, 45, "fixed"),
    "roof_leak_repair": (1, 13, "Roof Leak & Insulation", 400.00, 150, "fixed"),
    "pest_control": (6, 14, "Pest Control", 280.00, 90, "fixed"),
    "furniture_moving": (7, 15, "Furniture Moving", 600.00, 240, "fixed"),
    "delivery": (7, 16, "Delivery & Errands", 100.00, 45, "fixed"),
}

CATEGORIES = [
    (1, "Plumbing", "Pipe leaks, bathroom fixtures, water heaters, and roof leak repair", "plumbing"),
    (2, "Electrical", "Wiring, outlets, appliances, IT support, and satellite setup", "electrical"),
    (3, "Carpentry", "Furniture assembly, door installation, locks, and wood repairs", "carpentry"),
    (4, "Painting", "Interior and exterior wall painting and decorative finishes", "painting"),
    (5, "AC Repair", "AC diagnostics, freon refill, filter cleaning, and installation", "ac_repair"),
    (6, "Cleaning", "Deep home cleaning, sanitization, and pest control", "cleaning"),
    (7, "Moving & Delivery", "Furniture moving and local delivery services", "delivery"),
]

DAY_TO_INT = {
    "Sunday": 0,
    "Monday": 1,
    "Tuesday": 2,
    "Wednesday": 3,
    "Thursday": 4,
    "Friday": 5,
    "Saturday": 6,
}

TIME_WINDOW = {
    "morning": ("09:00:00", "12:00:00"),
    "afternoon": ("13:00:00", "16:00:00"),
    "evening": ("17:00:00", "20:00:00"),
    "night": ("20:30:00", "22:30:00"),
}


def load_names(limit_needed: int):
    names = []
    with open(DATASET_DIR / "egyptian_male_names_300k.csv", "r", encoding="utf-8-sig", errors="replace") as fh:
        r = csv.DictReader(fh)
        for row in r:
            fn = (row.get("First_Name") or "").strip()[:100]
            ln = (row.get("Family_Name") or "").strip()[:100]
            if fn and ln:
                names.append((fn, ln))
            if len(names) >= limit_needed:
                break
    return names


def load_areas(limit_needed: int):
    areas = []
    with open(DATASET_DIR / "egypt_areas_300k.csv", "r", encoding="utf-8-sig", errors="replace") as fh:
        r = csv.DictReader(fh)
        for row in r:
            gov = (row.get("governorate") or "").strip()
            city = (row.get("city") or "").strip()
            area = (row.get("area") or "").strip()
            area_name = (row.get("area_name") or "").strip()
            if gov and city:
                areas.append((gov, city[:100], area[:100] if area else None, area_name or f"{gov} - {city}"))
            if len(areas) >= limit_needed:
                break
    return areas


def load_tech_table():
    techs = {}
    with open(DATASET_DIR / "models" / "tech_table.csv", "r", encoding="utf-8-sig", errors="replace") as fh:
        r = csv.DictReader(fh)
        for row in r:
            tid = int(row["technician_id"])
            techs[tid] = row
    return techs


def build_sample(ratio: float):
    feedback_path = DATASET_DIR / "service_feedback_dataset_Last.csv"
    total_rows = 0
    valid_rows = []
    skipped_null = 0
    skipped_invalid_rating = 0
    skipped_unknown_service = 0

    with open(feedback_path, "r", encoding="utf-8-sig", errors="replace") as fh:
        r = csv.DictReader(fh)
        for row in r:
            total_rows += 1
            tid = (row.get("technician_id") or "").strip()
            cid = (row.get("customer_id") or "").strip()
            svc = (row.get("service_type") or "").strip()
            rating_raw = (row.get("final_rating") or "").strip()

            if not tid or not cid or not rating_raw:
                skipped_null += 1
                continue
            if svc not in SERVICE_MAP:
                skipped_unknown_service += 1
                continue
            try:
                rating = int(round(float(rating_raw)))
                if rating < 1 or rating > 5:
                    skipped_invalid_rating += 1
                    continue
            except ValueError:
                skipped_invalid_rating += 1
                continue

            valid_rows.append((int(tid), int(cid), svc, row.get("day_of_week", "Sunday"), row.get("time_of_day", "morning"), rating, row))

    target_count = int(len(valid_rows) * ratio)
    # Deterministic evenly spaced sampling across valid rows
    step = max(1, len(valid_rows) // max(1, target_count))
    sampled = valid_rows[::step][:target_count]

    tech_ids = sorted({x[0] for x in sampled})
    cust_ids = sorted({x[1] for x in sampled})

    return {
        "total_rows": total_rows,
        "valid_rows": len(valid_rows),
        "skipped_null": skipped_null,
        "skipped_invalid_rating": skipped_invalid_rating,
        "skipped_unknown_service": skipped_unknown_service,
        "sampled": sampled,
        "tech_ids": tech_ids,
        "cust_ids": cust_ids,
    }


def main():
    parser = argparse.ArgumentParser(description="Seed HIRAFY PostgreSQL DB from dataset CSVs")
    parser.add_argument("--ratio", type=float, default=0.5, help="Fraction of valid feedback rows to sample (default: 0.5)")
    parser.add_argument("--database-url", type=str, default=os.getenv("DATABASE_URL", ""), help="PostgreSQL connection URL")
    parser.add_argument("--dry-run", action="store_true", help="Inspect sample counts and mappings without touching DB")
    args = parser.parse_args()

    stats = build_sample(args.ratio)
    tech_table = load_tech_table()
    names = load_names(len(stats["cust_ids"]) + 10)
    areas = load_areas(len(stats["cust_ids"]) + len(stats["tech_ids"]) + 10)

    print("=== Dataset Sampling Summary ===")
    print(f"Total feedback CSV rows   : {stats['total_rows']}")
    print(f"Valid rows                : {stats['valid_rows']}")
    print(f"Skipped (null rating/id)  : {stats['skipped_null']}")
    print(f"Skipped (invalid rating)  : {stats['skipped_invalid_rating']}")
    print(f"Skipped (unknown service) : {stats['skipped_unknown_service']}")
    print(f"Sampled rows ({args.ratio*100:.1f}%)    : {len(stats['sampled'])}")
    print(f"Unique technicians        : {len(stats['tech_ids'])}")
    print(f"Unique customers          : {len(stats['cust_ids'])}")
    print(f"Tech table entries        : {len(tech_table)}")
    print(f"Loaded Egyptian names     : {len(names)}")
    print(f"Loaded Egyptian areas     : {len(areas)}")

    if args.dry_run:
        print("Dry-run complete. No database changes made.")
        return

    if not args.database_url:
        print("ERROR: --database-url or DATABASE_URL is required when not using --dry-run.", file=sys.stderr)
        sys.exit(2)

    if psycopg2 is None:
        print("ERROR: psycopg2-binary is not installed. Run: pip install psycopg2-binary bcrypt", file=sys.stderr)
        sys.exit(2)

    if bcrypt is not None:
        demo_hash = bcrypt.hashpw(b"HirafyDemo123!", bcrypt.gensalt(rounds=10)).decode("utf-8")
    else:
        print("ERROR: bcrypt Python package is required for password hashing. Run: pip install bcrypt", file=sys.stderr)
        sys.exit(2)

    conn = psycopg2.connect(args.database_url)
    conn.autocommit = False
    try:
        with conn.cursor() as cur:
            # 1. Categories & Services
            execute_values(
                cur,
                """INSERT INTO service_categories (sc_id, sc_name, sc_description, sc_icon, sc_is_active)
                   VALUES %s ON CONFLICT (sc_id) DO NOTHING""",
                [(c[0], c[1], c[2], c[3], True) for c in CATEGORIES],
            )
            cur.execute("SELECT setval(pg_get_serial_sequence('service_categories','sc_id'), (SELECT MAX(sc_id) FROM service_categories))")

            svc_rows = [(v[1], v[0], v[2], f"{v[2]} home service", v[3], v[4], v[5], True) for v in SERVICE_MAP.values()]
            execute_values(
                cur,
                """INSERT INTO services (se_id, sc_id, se_name, se_description, se_base_price, se_estimated_duration, se_pricing_type, se_is_active)
                   VALUES %s ON CONFLICT (se_id) DO NOTHING""",
                svc_rows,
            )
            cur.execute("SELECT setval(pg_get_serial_sequence('services','se_id'), (SELECT MAX(se_id) FROM services))")

            # 2. Demo Admin, Demo Customer, Demo Provider
            demo_users = [
                ("Admin", "Hirafy", "+201099990000", "admin@demo.hirafy.local", demo_hash, "admin", "active"),
                ("Youssef", "Mahmoud", "+201099990001", "customer@demo.hirafy.local", demo_hash, "customer", "active"),
                ("Fares", "Ayman", "+201099990002", "provider@demo.hirafy.local", demo_hash, "provider", "active"),
            ]
            execute_values(
                cur,
                """INSERT INTO users (u_f_name, u_l_name, u_phone, u_email, u_password_hash, u_role, u_status)
                   VALUES %s ON CONFLICT (u_email) DO NOTHING""",
                demo_users,
            )

            # 3. Customers & Providers from Dataset
            cust_user_rows = []
            for idx, cid in enumerate(stats["cust_ids"]):
                fn, ln = names[idx % len(names)]
                cust_user_rows.append((fn, ln, f"+2011{cid:08d}"[:20], f"cust_{cid}@demo.hirafy.local", demo_hash, "customer", "active"))

            prov_user_rows = []
            for tid in stats["tech_ids"]:
                t = tech_table.get(tid, {})
                full = (t.get("technician_name") or f"Tech {tid}").strip().split()
                fn = full[0][:100]
                ln = (" ".join(full[1:]) or "Craftsman")[:100]
                prov_user_rows.append((fn, ln, f"+2012{tid:08d}"[:20], f"tech_{tid}@demo.hirafy.local", demo_hash, "provider", "active"))

            execute_values(
                cur,
                """INSERT INTO users (u_f_name, u_l_name, u_phone, u_email, u_password_hash, u_role, u_status)
                   VALUES %s ON CONFLICT (u_email) DO NOTHING""",
                cust_user_rows + prov_user_rows,
                page_size=2000,
            )

            # Lookup user IDs
            cur.execute("SELECT u_id, u_email FROM users WHERE u_email LIKE '%@demo.hirafy.local'")
            email_to_uid = {row[1]: row[0] for row in cur.fetchall()}

            # 4. service_provider records
            sp_rows = []
            for tid in stats["tech_ids"]:
                uid = email_to_uid[f"tech_{tid}@demo.hirafy.local"]
                t = tech_table.get(tid, {})
                avg_r = min(5.0, max(0.0, round(float(t.get("avg_rating") or 4.5), 2)))
                n_jobs = max(0, int(float(t.get("n_jobs") or 0)))
                sp_rows.append((uid, f"Verified {t.get('service_type', 'home')} specialist", max(1, n_jobs // 5), "available", avg_r, n_jobs, True, "approved"))

            demo_prov_uid = email_to_uid["provider@demo.hirafy.local"]
            sp_rows.append((demo_prov_uid, "Demo verified electrician", 5, "available", 4.90, 12, True, "approved"))

            execute_values(
                cur,
                """INSERT INTO service_provider (u_id, sr_bio, sr_years_of_ex, sr_availability_st, sr_avg_rating, sr_total_com_jobs, sr_is_online, sr_verification_status)
                   VALUES %s ON CONFLICT (u_id) DO NOTHING""",
                sp_rows,
                page_size=2000,
            )

            cur.execute("SELECT sr_id, u_id FROM service_provider")
            uid_to_srid = {row[1]: row[0] for row in cur.fetchall()}

            # 5. provider_services
            ps_rows = []
            for tid in stats["tech_ids"]:
                uid = email_to_uid[f"tech_{tid}@demo.hirafy.local"]
                srid = uid_to_srid[uid]
                t = tech_table.get(tid, {})
                svc_key = t.get("service_type", "plumbing")
                se_id = SERVICE_MAP.get(svc_key, SERVICE_MAP["plumbing"])[1]
                avg_p = max(50.0, round(float(t.get("avg_price") or 200.0), 2))
                ps_rows.append((srid, se_id, 3, round(avg_p * 0.85, 2), round(avg_p * 1.15, 2), True))

            ps_rows.append((uid_to_srid[demo_prov_uid], 2, 5, 150.00, 300.00, True))
            execute_values(
                cur,
                """INSERT INTO provider_services (sr_id, se_id, prs_ex_years, prs_price_from, prs_price_to, prs_is_active)
                   VALUES %s ON CONFLICT (sr_id, se_id) DO NOTHING""",
                ps_rows,
                page_size=2000,
            )

            # 6. Addresses (1 per customer + demo customer)
            addr_rows = []
            all_cust_uids = [email_to_uid["customer@demo.hirafy.local"]] + [
                email_to_uid[f"cust_{cid}@demo.hirafy.local"] for cid in stats["cust_ids"]
            ]
            for idx, uid in enumerate(all_cust_uids):
                gov, city, area, area_name = areas[idx % len(areas)]
                addr_rows.append((uid, "Home", area_name, city, area))

            execute_values(
                cur,
                """INSERT INTO addresses (u_id, ad_label, ad_address_line, ad_city, ad_area)
                   VALUES %s""",
                addr_rows,
                page_size=2000,
            )
            cur.execute("SELECT MIN(ad_id), u_id FROM addresses GROUP BY u_id")
            uid_to_adid = {row[1]: row[0] for row in cur.fetchall()}

            # 7. Service Requests -> Bookings -> Booking Status History -> Reviews
            base_dt = datetime(2026, 10, 1, 9, 0, tzinfo=timezone.utc)
            req_rows = []
            sampled_meta = []
            for idx, (tid, cid, svc, dow, tod, rating, raw_row) in enumerate(stats["sampled"]):
                cust_uid = email_to_uid[f"cust_{cid}@demo.hirafy.local"]
                prov_uid = email_to_uid[f"tech_{tid}@demo.hirafy.local"]
                prov_srid = uid_to_srid[prov_uid]
                se_id = SERVICE_MAP[svc][1]
                ad_id = uid_to_adid[cust_uid]
                t_from, t_to = TIME_WINDOW.get(tod, ("09:00:00", "12:00:00"))
                sched_date = (base_dt + timedelta(days=idx % 60)).date()
                avg_p = max(50.0, round(float(tech_table.get(tid, {}).get("avg_price") or SERVICE_MAP[svc][3]), 2))

                req_rows.append((cust_uid, se_id, ad_id, f"{svc.replace('_', ' ').title()} service request", sched_date, t_from, t_to, avg_p, avg_p, "completed"))
                sampled_meta.append((cust_uid, prov_srid, se_id, ad_id, rating, raw_row, sched_date))

            inserted_seq_ids = execute_values(
                cur,
                """INSERT INTO service_requests (u_id, se_id, ad_id, seq_description, seq_scheduled_date, seq_time_from, seq_time_to, seq_budget_min, seq_budget_max, seq_status)
                   VALUES %s RETURNING seq_id""",
                req_rows,
                page_size=2000,
                fetch=True,
            )

            bo_rows = []
            for i, (seq_row,) in enumerate(inserted_seq_ids):
                cust_uid, prov_srid, se_id, ad_id, rating, raw_row, sched_date = sampled_meta[i]
                bo_rows.append((seq_row, se_id, cust_uid, prov_srid, ad_id, datetime.combine(sched_date, datetime.min.time(), tzinfo=timezone.utc), "completed"))

            inserted_bo_ids = execute_values(
                cur,
                """INSERT INTO booking (seq_id, se_id, u_id, sr_id, ad_id, bo_scheduled_at, bo_status)
                   VALUES %s RETURNING bo_id""",
                bo_rows,
                page_size=2000,
                fetch=True,
            )

            hist_rows = []
            rev_rows = []
            for i, (bo_id,) in enumerate(inserted_bo_ids):
                cust_uid, prov_srid, se_id, ad_id, rating, raw_row, sched_date = sampled_meta[i]
                hist_rows.append((bo_id, "completed", cust_uid, "Imported historical completed service"))
                rev_rows.append((bo_id, cust_uid, prov_srid, rating, f"Service quality: punctuality {raw_row.get('punctuality_rating')}, professionalism {raw_row.get('professionalism_rating')}"))

            execute_values(
                cur,
                """INSERT INTO booking_status_history (bo_id, bosh_status, bosh_changed_by, bosh_reason) VALUES %s""",
                hist_rows,
                page_size=2000,
            )
            execute_values(
                cur,
                """INSERT INTO reviews (bo_id, u_id, sr_id, rev_rating, rev_comment) VALUES %s ON CONFLICT (bo_id) DO NOTHING""",
                rev_rows,
                page_size=2000,
            )

        conn.commit()
        print("SUCCESS: Dataset seeded into PostgreSQL.")
    except Exception:
        conn.rollback()
        raise
    finally:
        conn.close()


if __name__ == "__main__":
    main()
