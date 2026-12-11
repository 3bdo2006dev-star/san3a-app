# HIRAFY — Payment & Provider Wallet Specification

## 1. Authoritative Schema Constraints (`payment` Table)
Columns: `pay_id`, `bo_id`, `u_id`, `pay_amount` (`NUMERIC(10,2) >= 0`), `pay_currency` (`DEFAULT 'EGP'`), `pay_payment_method`, `pay_payment_status` (`DEFAULT 'pending'`), `pay_transaction_reference`, `pay_paid_at`, `pay_created_at`.

---

## 2. Cash Payment Lifecycle (Primary Flow in Figma)
1. On `POST /api/v1/bookings/:boId/complete` with `payment_method = 'cash'`:
   - Backend computes `total_amount = agreed_price + extra_amount` (where `agreed_price` comes from accepted `provider_offers.pr_price` or `service_requests.seq_budget_min` or `services.se_base_price`).
   - Inside the completion transaction:
     - Checks if a `paid` payment already exists for `bo_id` (prevents duplicate payment).
     - Inserts `payment`: `pay_amount = total_amount`, `pay_currency = 'EGP'`, `pay_payment_method = 'cash'`, `pay_payment_status = 'paid'`, `pay_paid_at = NOW()`.
   - Invoice screen displays `Payment Collected (Cash) ✓ Paid`.

---

## 3. Card / Online Payment Lifecycle (Gateway-Abstracted)
Because no external payment gateway (e.g., Paymob / Stripe) credentials or merchant account are configured yet:
1. **Initiation (`POST /api/v1/bookings/:boId/pay`)**:
   - Accepts `Idempotency-Key` header (cached in Redis for 24h to prevent duplicate charges).
   - Creates/reuses a `payment` row with `pay_payment_status = 'pending'`, `pay_payment_method = 'card'`, and a unique `pay_transaction_reference` (`HIRAFY-{bo_id}-{uuid}`).
   - Calls an abstracted `PaymentGateway` interface (`PaymobGateway` / `StripeGateway` / `SandboxGateway` in dev). Returns `checkout_url` or `client_secret` to Flutter.
2. **Verification & Webhook (`POST /api/v1/payments/webhook`)**:
   - **Must** verify the gateway's HMAC/signature header (`X-Paymob-Signature` / `Stripe-Signature`) using raw request body.
   - Looks up `payment` by `pay_transaction_reference` (`FOR UPDATE`).
   - If already `'paid'`, returns `200` idempotently.
   - Updates `pay_payment_status = 'paid'` (and `pay_paid_at = NOW()`) or `'failed'`.
3. **Failed / Pending Handling**:
   - If `'failed'`, customer can retry `POST /api/v1/bookings/:boId/pay` (creates a new `'pending'` attempt only if no `'paid'` record exists for `bo_id`).
4. **Refund Limitation**:
   - `schema.sql` has no `refunds` table or `pay_refunded_amount` column. Refunds can only update `pay_payment_status = 'refunded'` on the single `payment` row (partial refunds cannot be itemized without a future schema update).

---

## 4. Provider Wallet & Earnings Calculations (Read-Only from `payment` + `booking`)
- **Total Balance**:
  ```sql
  SELECT COALESCE(SUM(p.pay_amount), 0) AS total_balance
  FROM payment p
  JOIN booking b ON b.bo_id = p.bo_id
  WHERE b.sr_id = $1 AND p.pay_payment_status = 'paid';
  ```
- **Today's Earnings**:
  ```sql
  SELECT COALESCE(SUM(p.pay_amount), 0) AS today_earnings
  FROM payment p
  JOIN booking b ON b.bo_id = p.bo_id
  WHERE b.sr_id = $1
    AND p.pay_payment_status = 'paid'
    AND p.pay_paid_at >= DATE_TRUNC('day', NOW() AT TIME ZONE 'Africa/Cairo');
  ```
- **Recent Transactions**: Paginated `payment` rows joined with `booking` and customer `users` (`u_f_name`, `u_l_name`), ordered by `p.pay_paid_at DESC NULLS LAST, p.pay_created_at DESC`.
- **Limitation**: No bank payout/withdrawal ledger exists in `schema.sql`; `My Wallet` is an earnings & transaction ledger only.
