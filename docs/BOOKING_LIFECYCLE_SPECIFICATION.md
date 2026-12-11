# HIRAFY — Booking Lifecycle & Concurrency Specification

## 1. Three Supported Booking Creation Flows

### Flow A: Direct Booking with a Selected Provider
- **Trigger**: Customer taps `Book Now` on a specific provider profile (`POST /api/v1/requests` with `sr_id` provided).
- **Transaction (`BEGIN ... COMMIT`)**:
  1. Verify `se_id` is active, `ad_id` belongs to `auth.u_id`, and `sr_id` is active, verified (`sr_verification_status = 'approved'`), and offers `se_id` in `provider_services`.
  2. Insert `service_requests` with `seq_status = 'direct_pending'`.
  3. Insert `booking` with `bo_status = 'pending'`, `seq_id`, `sr_id`, `u_id`, `se_id`, `ad_id`, `bo_scheduled_at`.
  4. Insert `booking_status_history` (`bosh_status = 'pending'`, `bosh_changed_by = auth.u_id`).
  5. Insert `notification` for the provider (`u_id` of `sr_id`).
- **Post-Commit**: Emit `request:new` and `notification:new` via Socket.IO + FCM.

### Flow B: Open Service Request with Provider Offers
- **Trigger**: Customer submits `POST /api/v1/requests` **without** `sr_id`.
- **Transaction**: Inserts `service_requests` (`seq_status = 'open'`) + optional `service_request_media`.
- **Provider Offer (`POST /api/v1/provider/offers`)**:
  - Verified provider submits offer (`pr_price`, `pr_estimated`, `pr_message`, `pr_status = 'pending'`).
  - Duplicate active offer by same `(seq_id, sr_id)` is rejected (`409`).
- **Customer Accepts Offer (`POST /api/v1/offers/:prId/accept`)**:
  - Inside `BEGIN ... COMMIT`:
    1. `SELECT ... FROM service_requests WHERE seq_id = $1 FOR UPDATE` — verify `u_id === auth.u_id` and `seq_status = 'open'`.
    2. Verify `provider_offers` row `pr_id` is `'pending'` and not expired (`pr_expires_at IS NULL OR pr_expires_at > NOW()`).
    3. Update `service_requests.seq_status = 'accepted'`.
    4. Update accepted `provider_offers.pr_status = 'accepted'`; update all other `'pending'` offers for `seq_id` to `'rejected'`.
    5. Insert `booking` (`bo_status = 'accepted'`, `pr_id`, `bo_agreed_at = NOW()`).
    6. Insert `booking_status_history` (`'accepted'`).
    7. Create `conversations` (`bo_id`) + `conversation_participants` (customer & provider).
    8. Insert `notification` for provider.

### Flow C: Direct Provider Acceptance of an Open Request
- **Trigger**: Provider taps `Accept Job` on an open request (`POST /api/v1/provider/requests/:seqId/accept`).
- **Concurrency & Exclusive Acceptance Protection**:
  - Inside `BEGIN ... COMMIT`:
    1. `SELECT seq_id, u_id, se_id, ad_id, seq_status, seq_budget_min, seq_scheduled_date, seq_time_from FROM service_requests WHERE seq_id = $1 FOR UPDATE`.
    2. If `seq_status !== 'open'` -> rollback and return `409 REQUEST_ALREADY_TAKEN`.
    3. Check no `booking` already exists for `seq_id` (`SELECT bo_id FROM booking WHERE seq_id = $1` -> `409` if exists).
    4. Check provider is verified (`sr_verification_status = 'approved'`) and offers `se_id`.
    5. Update `service_requests.seq_status = 'accepted'`, `seq_updated_at = NOW()`.
    6. Insert `booking` (`bo_status = 'accepted'`, `bo_agreed_at = NOW()`).
    7. Insert `booking_status_history` (`bosh_status = 'accepted'`, `bosh_changed_by = auth.u_id`).
    8. Reject any other pending `provider_offers` for `seq_id`.
    9. Create `conversations` (`bo_id`) + `conversation_participants`.
    10. Insert `notification` for customer.
- **Post-Commit**: Emit `booking:status_changed` & `notification:new` only **after** `COMMIT` succeeds.

---

## 2. Booking Status State Machine

| From Status | To Status | Who Can Trigger | Side Effects |
|---|---|---|---|
| `pending` (Flow A) | `accepted` | Assigned `provider` | Updates `seq_status = 'accepted'`, sets `bo_agreed_at = NOW()`, creates `conversations`, notifies customer |
| `pending` (Flow A) | `cancelled` | `customer` or assigned `provider` | Inserts `cancellations`, updates `seq_status = 'cancelled'`, notifies other party |
| `accepted` | `en_route` | Assigned `provider` | Inserts `booking_status_history`, notifies customer |
| `accepted` / `en_route` | `arrived` | Assigned `provider` | Inserts `booking_status_history`, notifies customer ("provider is outside") |
| `arrived` | `in_progress` | Assigned `provider` | Inserts `booking_status_history` (start timestamp), notifies customer |
| `in_progress` | `completed` | Assigned `provider` (`POST /bookings/:boId/complete`) | Requires proof photo, inserts `payment`, increments `service_provider.sr_total_com_jobs`, updates `seq_status = 'completed'`, notifies customer |
| `accepted` / `en_route` / `arrived` | `cancelled` | `customer` or assigned `provider` | Inserts `cancellations`, updates `seq_status = 'cancelled'`, notifies other party |

- **Forbidden**: Any backward transition, skipping from `accepted` directly to `completed` (must go through `in_progress`), or mutating a `completed`/`cancelled` booking returns `422 INVALID_STATUS_TRANSITION`.
- **Provider Decline of Open Request**: `POST /api/v1/provider/requests/:seqId/decline` records a Redis per-provider dismissal (`provider:declined:{sr_id}` set with TTL) so the request is hidden from that provider's `Pending` feed without closing the request for other providers. (For a Flow A direct booking, declining cancels that pending booking and inserts into `cancellations`.)
