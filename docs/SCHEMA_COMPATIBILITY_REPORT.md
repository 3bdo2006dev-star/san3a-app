# HIRAFY — Database Schema Compatibility Report

This report validates every table and column referenced across `SYSTEM_ARCHITECTURE.md`, `API_SPECIFICATION.md`, `API_CONTRACT.md`, `DATABASE_TO_FEATURE_MAPPING.md`, and planned SQL queries against the authoritative [schema.sql](file:///c:/Users/LOGHAT%20ELASR/OneDrive/Desktop/srs/SRS-Project/database/schema.sql).

**Status**: `schema.sql` is **100% untouched** (23 tables, 12 indexes).

---

## 1. Explicitly Requested Field Verifications

| Column | Table | Exists in `schema.sql`? | Exact Definition |
|---|---|---|---|
| `sc_description` | `service_categories` | **YES** | `sc_description TEXT` |
| `se_name` | `services` | **YES** | `se_name VARCHAR(150) NOT NULL` |
| `mes_read_at` | `message` | **YES** | `mes_read_at TIMESTAMPTZ` |
| `rev_comment` | `reviews` | **YES** | `rev_comment TEXT` |

---

## 2. Complete Table-by-Table Column Verification

| Table | Verified Authoritative Columns | Constraints & FK Rules Checked |
|---|---|---|
| `users` | `u_id`, `u_f_name`, `u_l_name`, `u_phone`, `u_email`, `u_password_hash`, `u_profile_image`, `u_role`, `u_status`, `u_created_at`, `u_updated_at` | `u_role IN ('customer','provider','admin')`, `chk_user_contact`, `u_phone`/`u_email` `UNIQUE` |
| `service_provider` | `sr_id`, `u_id`, `sr_bio`, `sr_years_of_ex`, `sr_availability_st`, `sr_avg_rating`, `sr_total_com_jobs`, `sr_is_online`, `sr_verification_status`, `sr_created_at`, `sr_updated_at` | `u_id UNIQUE` (`CASCADE`), `sr_avg_rating` `0..5`, `sr_years_of_ex >= 0`, `sr_total_com_jobs >= 0` |
| `provider_documents` | `pd_id`, `sr_id`, `pd_doc_type`, `pd_doc_url`, `pd_doc_num`, `pd_status`, `pd_verified_by`, `pd_verified_at`, `pd_expires_at`, `pd_created_at` | `sr_id` (`CASCADE`), `pd_verified_by -> users` (`SET NULL`) |
| `service_categories` | `sc_id`, `sc_name`, `sc_description`, `sc_icon`, `sc_image`, `sc_is_active`, `sc_created_at` | `sc_is_active DEFAULT TRUE` |
| `services` | `se_id`, `sc_id`, `se_name`, `se_description`, `se_base_price`, `se_estimated_duration`, `se_pricing_type`, `se_is_active`, `se_created_at` | `sc_id` (`RESTRICT`), `se_base_price >= 0`, `se_estimated_duration > 0` |
| `provider_services` | `prs_id`, `sr_id`, `se_id`, `prs_ex_years`, `prs_price_from`, `prs_price_to`, `prs_is_active`, `prs_created_at` | `uq_provider_service (sr_id, se_id)`, `prs_price_to >= prs_price_from` |
| `provider_availability` | `pra_id`, `sr_id`, `pra_day_of_week`, `pra_start_time`, `pra_end_time`, `pra_is_available` | `pra_day_of_week BETWEEN 0 AND 6`, `chk_pra_times` |
| `provider_unavailability` | `prau_id`, `sr_id`, `prau_start_datetime`, `prau_end_datetime`, `prau_reason` | `chk_prau_datetimes` |
| `addresses` | `ad_id`, `u_id`, `ad_label`, `ad_address_line`, `ad_city`, `ad_area`, `ad_latitude`, `ad_longitude`, `ad_building_num`, `ad_floor`, `ad_apartment`, `ad_additional_notes` | `u_id` (`CASCADE`), `NUMERIC(9,6)` coords |
| `service_requests` | `seq_id`, `u_id`, `se_id`, `ad_id`, `seq_description`, `seq_scheduled_date`, `seq_time_from`, `seq_time_to`, `seq_budget_min`, `seq_budget_max`, `seq_status`, `seq_created_at`, `seq_updated_at` | `chk_seq_budget`, `chk_seq_time` |
| `service_request_media` | `sqm_id`, `seq_id`, `sqm_media_type`, `sqm_media_url`, `sqm_created_at` | `seq_id` (`CASCADE`) |
| `provider_offers` | `pr_id`, `seq_id`, `sr_id`, `pr_price`, `pr_estimated`, `pr_message`, `pr_available`, `pr_status`, `pr_expires_at`, `pr_created_at` | `pr_price >= 0`, `pr_estimated > 0` |
| `booking` | `bo_id`, `seq_id`, `pr_id`, `se_id`, `u_id`, `sr_id`, `ad_id`, `bo_scheduled_at`, `bo_agreed_at`, `bo_status`, `bo_created_at`, `bo_updated_at` | `pr_id` (`SET NULL`), others (`RESTRICT`) |
| `booking_status_history` | `bosh_id`, `bo_id`, `bosh_status`, `bosh_changed_by`, `bosh_reason`, `bosh_created_at` | `bo_id` (`CASCADE`), `bosh_changed_by` (`SET NULL`) |
| `payment` | `pay_id`, `bo_id`, `u_id`, `pay_amount`, `pay_currency`, `pay_payment_method`, `pay_payment_status`, `pay_transaction_reference`, `pay_paid_at`, `pay_created_at` | `pay_amount >= 0`, `pay_currency DEFAULT 'EGP'` |
| `cancellations` | `can_id`, `bo_id`, `can_canceled_by`, `can_reason`, `can_description`, `can_created_at` | `bo_id` (`CASCADE`), `can_canceled_by` (`RESTRICT`) |
| `reviews` | `rev_id`, `bo_id`, `u_id`, `sr_id`, `rev_rating`, `rev_comment`, `rev_created_at` | `rev_rating 1..5`, `uq_review_booking (bo_id)` |
| `complaints` | `com_id`, `bo_id`, `com_created_by`, `com_against_user_id`, `com_category`, `com_description`, `com_status`, `com_resolution`, `com_resolved_by`, `com_created_at`, `com_resolved_at` | `bo_id` (`SET NULL`), `com_created_by` (`CASCADE`) |
| `favorite_provider` | `u_id`, `prs_id`, `fav_created_at` | Composite PK `(u_id, prs_id)` |
| `notification` | `not_id`, `u_id`, `not_type`, `not_title`, `not_body`, `not_data`, `not_is_read`, `not_created_at` | `u_id` (`CASCADE`), `not_data JSONB` |
| `conversations` | `conv_id`, `bo_id`, `conv_created_at` | `bo_id UNIQUE` (`SET NULL`) |
| `conversation_participants` | `conv_id`, `u_id` | Composite PK `(conv_id, u_id)` |
| `message` | `mes_id`, `conv_id`, `u_id`, `mes_message`, `mes_message_type`, `mes_media_url`, `mes_created_at`, `mes_read_at` | `conv_id` (`CASCADE`), `u_id` (`CASCADE`) |

---

## 3. Contract-to-Column Alignment Corrections Applied in Phase 5.1
1. **`users.u_status` values**: Used consistently for account verification state (`'pending_verification'`, `'active'`, `'suspended'`) without adding any new column.
2. **`provider_services` pricing**: `prs_price_from` / `prs_price_to` + `services.se_pricing_type` (never `services.se_price`).
3. **`complaints`**: Uses `com_category` and `com_description` (subject formatted inside `com_description` as `[Subject] ...`; no invented `com_subject` column).
4. **`booking` timestamps**: Execution timestamps (`en_route`, `arrived`, `in_progress`, `completed`) are queried from `booking_status_history.bosh_created_at` (no invented `bo_started_at` / `bo_completed_at` columns).
5. **Computed/Non-DB fields**: `distance_km`, `unread_count`, `total_reviews`, `work_area`, `proof_url` are explicitly marked as **computed / Redis / Object Storage** fields in `API_CONTRACT.md`, never claimed as SQL columns.
