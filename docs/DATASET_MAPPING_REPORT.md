# HIRAFY — Dataset-to-Schema Mapping Report

## 1. Source Files Inspected (`SRS-Project/dataset/srs dataset/`)
- `service_feedback_dataset_Last.csv`: 300,000 rows, 20 columns (`technician_id`, `customer_id`, `service_type`, `day_of_week`, `time_of_day`, `weather_condition`, `job_duration_minutes`, `response_time_minutes`, `punctuality_rating`, `professionalism_rating`, `communication_rating`, `handling_quality`, `cost_satisfaction`, `customer_satisfaction`, `customer_behavior`, `clarity_of_issue`, `safety_and_environment`, `customer_punctuality`, `worker_satisfaction`, `final_rating`).
- `models/tech_table.csv`: 20,000 rows (`technician_id`, `service_type`, `n_jobs`, `avg_rating`, `avg_response`, `avg_price`, `bayes_rating`, `technician_name`, `governorate`, `city`, `area`).
- `egyptian_male_names_300k.csv`: 300,000 rows (`Full_Name`, `First_Name`, `Family_Name`, `Gender`).
- `egypt_areas_300k.csv`: 300,000 rows (`area_id`, `governorate`, `governorate_en`, `region`, `city`, `area`, `area_type`, `area_name`).
- `models/price_model.joblib`: `scikit-learn` ML price prediction model (remains an external ML artifact; **not** inserted into PostgreSQL).

---

## 2. Table & Column Mapping

| Source File / Column | Target PostgreSQL Table & Column | Transformation / Rule |
|---|---|---|
| `service_type` (15 values) | `service_categories` (`sc_id` 1..7) + `services` (`se_id` 1..16) | Mapped 15 `service_type` values into 7 categories and 16 services (preserving existing IDs `1..7` from `seed.sql`). |
| `tech_table.csv` (`technician_id`, `technician_name`) | `users` (`u_f_name`, `u_l_name`, `u_phone`, `u_email`, `u_password_hash`, `u_role='provider'`, `u_status='active'`) | Split `technician_name` into first/last name; deterministic email `tech_<id>@demo.hirafy.local`; bcrypt hash (`HirafyDemo123!`). |
| `tech_table.csv` (`avg_rating`, `n_jobs`, `service_type`) | `service_provider` (`u_id`, `sr_bio`, `sr_years_of_ex`, `sr_avg_rating`, `sr_total_com_jobs`, `sr_is_online=TRUE`, `sr_verification_status='approved'`) | Clamped `avg_rating` to `0.00..5.00`; `n_jobs >= 0`. |
| `tech_table.csv` (`service_type`, `avg_price`) | `provider_services` (`sr_id`, `se_id`, `prs_ex_years`, `prs_price_from`, `prs_price_to`) | `prs_price_from = round(avg_price * 0.85, 2)`, `prs_price_to = round(avg_price * 1.15, 2)` in EGP. |
| `customer_id` + `egyptian_male_names_300k.csv` | `users` (`u_f_name`, `u_l_name`, `u_phone`, `u_email`, `u_password_hash`, `u_role='customer'`, `u_status='active'`) | Deterministic email `cust_<id>@demo.hirafy.local`; bcrypt hash (`HirafyDemo123!`). |
| `egypt_areas_300k.csv` (`governorate`, `city`, `area`, `area_name`) | `addresses` (`u_id`, `ad_label='Home'`, `ad_address_line`, `ad_city`, `ad_area`) | Truncated `ad_city` and `ad_area` to `VARCHAR(100)`. |
| `service_feedback_dataset_Last.csv` (`customer_id`, `service_type`, `day_of_week`, `time_of_day`) | `service_requests` (`u_id`, `se_id`, `ad_id`, `seq_scheduled_date`, `seq_time_from`, `seq_time_to`, `seq_budget_min`, `seq_budget_max`, `seq_status='completed'`) | `time_of_day` mapped to valid `TIME` windows (`morning`, `afternoon`, `evening`, `night`) satisfying `seq_time_to > seq_time_from`. |
| Sampled request + `technician_id` | `booking` (`seq_id`, `se_id`, `u_id`, `sr_id`, `ad_id`, `bo_scheduled_at`, `bo_status='completed'`) | 1:1 with sampled completed request; no fake `payment` rows created as paid. |
| Sampled booking | `booking_status_history` (`bo_id`, `bosh_status='completed'`, `bosh_changed_by`, `bosh_reason`) | Audit trail for historical completed booking. |
| `final_rating`, `punctuality_rating`, `professionalism_rating` | `reviews` (`bo_id`, `u_id`, `sr_id`, `rev_rating`, `rev_comment`) | `final_rating` rounded to `SMALLINT` `1..5`; sub-scores summarized in `rev_comment`. |

---

## 3. Excluded / Unmapped Columns & Reasons
- `weather_condition`, `job_duration_minutes`, `response_time_minutes`, `communication_rating`, `handling_quality`, `cost_satisfaction`, `customer_satisfaction`, `customer_behavior`, `clarity_of_issue`, `safety_and_environment`, `customer_punctuality`, `worker_satisfaction`: No dedicated columns exist in `schema.sql` (`reviews` only stores `rev_rating` `1..5` and `rev_comment`). Punctuality and professionalism scores are preserved inside `reviews.rev_comment`.
- `egypt_areas_300k.csv` (`area_id`, `governorate_en`, `region`, `area_type`): Not needed by `addresses` table (`ad_latitude`/`ad_longitude` are not present in `egypt_areas_300k.csv`, so they remain `NULL`).
- `models/price_model.joblib`: ML inference artifact for `app.py`; should remain an external Python/ML microservice if price prediction is exposed later.
