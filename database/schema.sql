-- =============================================================================
-- On-Demand Home Services Mobile Application - PostgreSQL Relational Schema
-- =============================================================================

BEGIN;

-- =============================================================================
-- 1. USERS & SERVICE PROVIDERS
-- =============================================================================
CREATE TABLE IF NOT EXISTS users (
    u_id BIGSERIAL PRIMARY KEY,
    u_f_name VARCHAR(100) NOT NULL,
    u_l_name VARCHAR(100) NOT NULL,
    u_phone VARCHAR(20) UNIQUE,
    u_email VARCHAR(255) UNIQUE,
    u_password_hash TEXT NOT NULL,
    u_profile_image TEXT,
    u_role VARCHAR(30) NOT NULL CHECK (u_role IN ('customer', 'provider', 'admin')),
    u_status VARCHAR(30) NOT NULL DEFAULT 'active',
    u_created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    u_updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT chk_user_contact CHECK (u_phone IS NOT NULL OR u_email IS NOT NULL)
);

CREATE TABLE IF NOT EXISTS service_provider (
    sr_id BIGSERIAL PRIMARY KEY,
    u_id BIGINT NOT NULL UNIQUE REFERENCES users(u_id) ON DELETE CASCADE,
    sr_bio TEXT,
    sr_years_of_ex INTEGER NOT NULL DEFAULT 0 CHECK (sr_years_of_ex >= 0),
    sr_availability_st VARCHAR(30) NOT NULL DEFAULT 'available',
    sr_avg_rating NUMERIC(3, 2) NOT NULL DEFAULT 0.00 CHECK (sr_avg_rating >= 0 AND sr_avg_rating <= 5),
    sr_total_com_jobs INTEGER NOT NULL DEFAULT 0 CHECK (sr_total_com_jobs >= 0),
    sr_is_online BOOLEAN NOT NULL DEFAULT FALSE,
    sr_verification_status VARCHAR(30) NOT NULL DEFAULT 'pending',
    sr_created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    sr_updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS provider_documents (
    pd_id BIGSERIAL PRIMARY KEY,
    sr_id BIGINT NOT NULL REFERENCES service_provider(sr_id) ON DELETE CASCADE,
    pd_doc_type VARCHAR(100) NOT NULL,
    pd_doc_url TEXT NOT NULL,
    pd_doc_num VARCHAR(100),
    pd_status VARCHAR(30) NOT NULL DEFAULT 'pending',
    pd_verified_by BIGINT REFERENCES users(u_id) ON DELETE SET NULL,
    pd_verified_at TIMESTAMPTZ,
    pd_expires_at TIMESTAMPTZ,
    pd_created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- =============================================================================
-- 2. CATEGORIES, SERVICES & PROVIDER SERVICES
-- =============================================================================
CREATE TABLE IF NOT EXISTS service_categories (
    sc_id BIGSERIAL PRIMARY KEY,
    sc_name VARCHAR(150) NOT NULL,
    sc_description TEXT,
    sc_icon TEXT,
    sc_image TEXT,
    sc_is_active BOOLEAN NOT NULL DEFAULT TRUE,
    sc_created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS services (
    se_id BIGSERIAL PRIMARY KEY,
    sc_id BIGINT NOT NULL REFERENCES service_categories(sc_id) ON DELETE RESTRICT,
    se_name VARCHAR(150) NOT NULL,
    se_description TEXT,
    se_base_price NUMERIC(10, 2) NOT NULL DEFAULT 0.00 CHECK (se_base_price >= 0),
    se_estimated_duration INTEGER CHECK (se_estimated_duration > 0), -- Duration in minutes
    se_pricing_type VARCHAR(30) NOT NULL DEFAULT 'fixed',
    se_is_active BOOLEAN NOT NULL DEFAULT TRUE,
    se_created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS provider_services (
    prs_id BIGSERIAL PRIMARY KEY,
    sr_id BIGINT NOT NULL REFERENCES service_provider(sr_id) ON DELETE CASCADE,
    se_id BIGINT NOT NULL REFERENCES services(se_id) ON DELETE RESTRICT,
    prs_ex_years INTEGER NOT NULL DEFAULT 0 CHECK (prs_ex_years >= 0),
    prs_price_from NUMERIC(10, 2) NOT NULL DEFAULT 0.00 CHECK (prs_price_from >= 0),
    prs_price_to NUMERIC(10, 2) CHECK (prs_price_to IS NULL OR prs_price_to >= prs_price_from),
    prs_is_active BOOLEAN NOT NULL DEFAULT TRUE,
    prs_created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT uq_provider_service UNIQUE (sr_id, se_id)
);

-- =============================================================================
-- 3. AVAILABILITY & UNAVAILABILITY
-- =============================================================================
CREATE TABLE IF NOT EXISTS provider_availability (
    pra_id BIGSERIAL PRIMARY KEY,
    sr_id BIGINT NOT NULL REFERENCES service_provider(sr_id) ON DELETE CASCADE,
    pra_day_of_week SMALLINT NOT NULL CHECK (pra_day_of_week BETWEEN 0 AND 6), -- 0 = Sunday ... 6 = Saturday
    pra_start_time TIME NOT NULL,
    pra_end_time TIME NOT NULL,
    pra_is_available BOOLEAN NOT NULL DEFAULT TRUE,
    CONSTRAINT chk_pra_times CHECK (pra_end_time > pra_start_time)
);

CREATE TABLE IF NOT EXISTS provider_unavailability (
    prau_id BIGSERIAL PRIMARY KEY,
    sr_id BIGINT NOT NULL REFERENCES service_provider(sr_id) ON DELETE CASCADE,
    prau_start_datetime TIMESTAMPTZ NOT NULL,
    prau_end_datetime TIMESTAMPTZ NOT NULL,
    prau_reason TEXT,
    CONSTRAINT chk_prau_datetimes CHECK (prau_end_datetime > prau_start_datetime)
);

-- =============================================================================
-- 4. ADDRESSES, SERVICE REQUESTS & OFFERS
-- =============================================================================
CREATE TABLE IF NOT EXISTS addresses (
    ad_id BIGSERIAL PRIMARY KEY,
    u_id BIGINT NOT NULL REFERENCES users(u_id) ON DELETE CASCADE,
    ad_label VARCHAR(100),
    ad_address_line TEXT NOT NULL,
    ad_city VARCHAR(100) NOT NULL,
    ad_area VARCHAR(100),
    ad_latitude NUMERIC(9, 6),
    ad_longitude NUMERIC(9, 6),
    ad_building_num VARCHAR(50),
    ad_floor VARCHAR(50),
    ad_apartment VARCHAR(50),
    ad_additional_notes TEXT
);

CREATE TABLE IF NOT EXISTS service_requests (
    seq_id BIGSERIAL PRIMARY KEY,
    u_id BIGINT NOT NULL REFERENCES users(u_id) ON DELETE CASCADE,
    se_id BIGINT NOT NULL REFERENCES services(se_id) ON DELETE RESTRICT,
    ad_id BIGINT NOT NULL REFERENCES addresses(ad_id) ON DELETE RESTRICT,
    seq_description TEXT,
    seq_scheduled_date DATE,
    seq_time_from TIME,
    seq_time_to TIME,
    seq_budget_min NUMERIC(10, 2) CHECK (seq_budget_min IS NULL OR seq_budget_min >= 0),
    seq_budget_max NUMERIC(10, 2) CHECK (seq_budget_max IS NULL OR seq_budget_max >= 0),
    seq_status VARCHAR(30) NOT NULL DEFAULT 'open',
    seq_created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    seq_updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT chk_seq_budget CHECK (
        seq_budget_min IS NULL OR seq_budget_max IS NULL OR seq_budget_max >= seq_budget_min
    ),
    CONSTRAINT chk_seq_time CHECK (
        seq_time_from IS NULL OR seq_time_to IS NULL OR seq_time_to > seq_time_from
    )
);

CREATE TABLE IF NOT EXISTS service_request_media (
    sqm_id BIGSERIAL PRIMARY KEY,
    seq_id BIGINT NOT NULL REFERENCES service_requests(seq_id) ON DELETE CASCADE,
    sqm_media_type VARCHAR(30) NOT NULL, -- image, video, etc.
    sqm_media_url TEXT NOT NULL,
    sqm_created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS provider_offers (
    pr_id BIGSERIAL PRIMARY KEY,
    seq_id BIGINT NOT NULL REFERENCES service_requests(seq_id) ON DELETE CASCADE,
    sr_id BIGINT NOT NULL REFERENCES service_provider(sr_id) ON DELETE CASCADE,
    pr_price NUMERIC(10, 2) NOT NULL CHECK (pr_price >= 0),
    pr_estimated INTEGER CHECK (pr_estimated > 0), -- Estimated duration or timeframe
    pr_message TEXT,
    pr_available BOOLEAN NOT NULL DEFAULT TRUE,
    pr_status VARCHAR(30) NOT NULL DEFAULT 'pending',
    pr_expires_at TIMESTAMPTZ,
    pr_created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- =============================================================================
-- 5. BOOKINGS, STATUS HISTORY, PAYMENTS & CANCELLATIONS
-- =============================================================================
CREATE TABLE IF NOT EXISTS booking (
    bo_id BIGSERIAL PRIMARY KEY,
    seq_id BIGINT NOT NULL REFERENCES service_requests(seq_id) ON DELETE RESTRICT,
    pr_id BIGINT REFERENCES provider_offers(pr_id) ON DELETE SET NULL,
    se_id BIGINT NOT NULL REFERENCES services(se_id) ON DELETE RESTRICT,
    u_id BIGINT NOT NULL REFERENCES users(u_id) ON DELETE RESTRICT,
    sr_id BIGINT NOT NULL REFERENCES service_provider(sr_id) ON DELETE RESTRICT,
    ad_id BIGINT NOT NULL REFERENCES addresses(ad_id) ON DELETE RESTRICT,
    bo_scheduled_at TIMESTAMPTZ,
    bo_agreed_at TIMESTAMPTZ,
    bo_status VARCHAR(30) NOT NULL DEFAULT 'pending',
    bo_created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    bo_updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS booking_status_history (
    bosh_id BIGSERIAL PRIMARY KEY,
    bo_id BIGINT NOT NULL REFERENCES booking(bo_id) ON DELETE CASCADE,
    bosh_status VARCHAR(30) NOT NULL,
    bosh_changed_by BIGINT REFERENCES users(u_id) ON DELETE SET NULL,
    bosh_reason TEXT,
    bosh_created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS payment (
    pay_id BIGSERIAL PRIMARY KEY,
    bo_id BIGINT NOT NULL REFERENCES booking(bo_id) ON DELETE RESTRICT,
    u_id BIGINT NOT NULL REFERENCES users(u_id) ON DELETE RESTRICT,
    pay_amount NUMERIC(10, 2) NOT NULL CHECK (pay_amount >= 0),
    pay_currency VARCHAR(10) NOT NULL DEFAULT 'EGP',
    pay_payment_method VARCHAR(50) NOT NULL,
    pay_payment_status VARCHAR(30) NOT NULL DEFAULT 'pending',
    pay_transaction_reference VARCHAR(255),
    pay_paid_at TIMESTAMPTZ,
    pay_created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS cancellations (
    can_id BIGSERIAL PRIMARY KEY,
    bo_id BIGINT NOT NULL REFERENCES booking(bo_id) ON DELETE CASCADE,
    can_canceled_by BIGINT NOT NULL REFERENCES users(u_id) ON DELETE RESTRICT,
    can_reason VARCHAR(150),
    can_description TEXT,
    can_created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- =============================================================================
-- 6. REVIEWS, COMPLAINTS, FAVORITES & NOTIFICATIONS
-- =============================================================================
CREATE TABLE IF NOT EXISTS reviews (
    rev_id BIGSERIAL PRIMARY KEY,
    bo_id BIGINT NOT NULL REFERENCES booking(bo_id) ON DELETE CASCADE,
    u_id BIGINT NOT NULL REFERENCES users(u_id) ON DELETE CASCADE,
    sr_id BIGINT NOT NULL REFERENCES service_provider(sr_id) ON DELETE CASCADE,
    rev_rating SMALLINT NOT NULL CHECK (rev_rating BETWEEN 1 AND 5),
    rev_comment TEXT,
    rev_created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT uq_review_booking UNIQUE (bo_id)
);

CREATE TABLE IF NOT EXISTS complaints (
    com_id BIGSERIAL PRIMARY KEY,
    bo_id BIGINT REFERENCES booking(bo_id) ON DELETE SET NULL,
    com_created_by BIGINT NOT NULL REFERENCES users(u_id) ON DELETE CASCADE,
    com_against_user_id BIGINT REFERENCES users(u_id) ON DELETE SET NULL,
    com_category VARCHAR(100) NOT NULL,
    com_description TEXT NOT NULL,
    com_status VARCHAR(30) NOT NULL DEFAULT 'open',
    com_resolution TEXT,
    com_resolved_by BIGINT REFERENCES users(u_id) ON DELETE SET NULL,
    com_created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    com_resolved_at TIMESTAMPTZ
);

CREATE TABLE IF NOT EXISTS favorite_provider (
    u_id BIGINT NOT NULL REFERENCES users(u_id) ON DELETE CASCADE,
    prs_id BIGINT NOT NULL REFERENCES provider_services(prs_id) ON DELETE CASCADE,
    fav_created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    PRIMARY KEY (u_id, prs_id)
);

CREATE TABLE IF NOT EXISTS notification (
    not_id BIGSERIAL PRIMARY KEY,
    u_id BIGINT NOT NULL REFERENCES users(u_id) ON DELETE CASCADE,
    not_type VARCHAR(50) NOT NULL,
    not_title VARCHAR(200) NOT NULL,
    not_body TEXT NOT NULL,
    not_data JSONB,
    not_is_read BOOLEAN NOT NULL DEFAULT FALSE,
    not_created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- =============================================================================
-- 7. CHAT (CONVERSATIONS, PARTICIPANTS & MESSAGES)
-- =============================================================================
CREATE TABLE IF NOT EXISTS conversations (
    conv_id BIGSERIAL PRIMARY KEY,
    bo_id BIGINT UNIQUE REFERENCES booking(bo_id) ON DELETE SET NULL,
    conv_created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS conversation_participants (
    conv_id BIGINT NOT NULL REFERENCES conversations(conv_id) ON DELETE CASCADE,
    u_id BIGINT NOT NULL REFERENCES users(u_id) ON DELETE CASCADE,
    PRIMARY KEY (conv_id, u_id)
);

CREATE TABLE IF NOT EXISTS message (
    mes_id BIGSERIAL PRIMARY KEY,
    conv_id BIGINT NOT NULL REFERENCES conversations(conv_id) ON DELETE CASCADE,
    u_id BIGINT NOT NULL REFERENCES users(u_id) ON DELETE CASCADE,
    mes_message TEXT,
    mes_message_type VARCHAR(30) NOT NULL DEFAULT 'text',
    mes_media_url TEXT,
    mes_created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    mes_read_at TIMESTAMPTZ
);

-- =============================================================================
-- 7b. AI RECOMMENDATION & PRICING LOGS
-- =============================================================================
CREATE TABLE IF NOT EXISTS recommendation_logs (
    rec_id           BIGSERIAL PRIMARY KEY,
    u_id             BIGINT REFERENCES users(u_id) ON DELETE SET NULL,
    se_id            BIGINT REFERENCES services(se_id) ON DELETE SET NULL,
    service_type     VARCHAR(80) NOT NULL,
    governorate      VARCHAR(100),
    city             VARCHAR(100),
    area             VARCHAR(100),
    problem_text     TEXT,
    quoted_total_egp NUMERIC(10, 2),
    top_k            INTEGER NOT NULL DEFAULT 5,
    results_json     JSONB NOT NULL DEFAULT '[]'::jsonb,
    model_version    VARCHAR(60) NOT NULL DEFAULT 'heuristic_v1',
    created_at       TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- =============================================================================
-- 8. INDEXES FOR COMMON QUERIES
-- =============================================================================
CREATE INDEX IF NOT EXISTS idx_services_sc_id ON services(sc_id);
CREATE INDEX IF NOT EXISTS idx_provider_services_sr_id ON provider_services(sr_id);
CREATE INDEX IF NOT EXISTS idx_provider_services_se_id ON provider_services(se_id);
CREATE INDEX IF NOT EXISTS idx_service_requests_u_id ON service_requests(u_id);
CREATE INDEX IF NOT EXISTS idx_service_requests_se_status ON service_requests(se_id, seq_status);
CREATE INDEX IF NOT EXISTS idx_provider_offers_seq_id ON provider_offers(seq_id);
CREATE INDEX IF NOT EXISTS idx_provider_offers_sr_id ON provider_offers(sr_id);
CREATE INDEX IF NOT EXISTS idx_booking_u_id ON booking(u_id);
CREATE INDEX IF NOT EXISTS idx_booking_sr_id ON booking(sr_id);
CREATE INDEX IF NOT EXISTS idx_booking_status ON booking(bo_status);
CREATE INDEX IF NOT EXISTS idx_notification_u_id_read ON notification(u_id, not_is_read);
CREATE INDEX IF NOT EXISTS idx_message_conv_created ON message(conv_id, mes_created_at DESC);
CREATE INDEX IF NOT EXISTS idx_recommendation_logs_u_created ON recommendation_logs(u_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_recommendation_logs_service ON recommendation_logs(service_type, created_at DESC);

COMMIT;
