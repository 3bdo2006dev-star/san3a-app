# HIRAFY — Database-to-Feature Mapping (`schema.sql`)

Maps all **23 authoritative tables** in `database/schema.sql` to the Figma features they power.

| # | Table | Primary Key | Key Relationships | Figma Features Powered |
|---|---|---|---|---|
| 1 | `users` | `u_id` | Referenced by almost all domain tables | Sign Up, Login, Personal Info, Profile header, Role (`customer`/`provider`/`admin`) |
| 2 | `service_provider` | `sr_id` | `1:1` `users(u_id)` | Provider Dashboard (`sr_is_online`, `sr_avg_rating`, `sr_total_com_jobs`), Provider Profile, Verification Status |
| 3 | `provider_documents` | `pd_id` | `N:1` `service_provider(sr_id)`, `pd_verified_by -> users` | Identity Verification (ID Front/Back, Selfie), Security & ID Status, Update Document |
| 4 | `service_categories` | `sc_id` | `1:N` `services` | Home Categories grid, All Services filter chips, Choose Your Craft |
| 5 | `services` | `se_id` | `N:1` `service_categories(sc_id)` | Service selection, base price / market average reference, Booking details |
| 6 | `provider_services` | `prs_id` | `M:N` `service_provider` & `services` (`uq_provider_service`) | Provider craft/services, price range (`prs_price_from`..`prs_price_to`), Category Listings |
| 7 | `provider_availability` | `pra_id` | `N:1` `service_provider(sr_id)` | Provider weekly schedule / available time slots on Booking Details |
| 8 | `provider_unavailability` | `prau_id` | `N:1` `service_provider(sr_id)` | Blocking unavailable dates/times from Booking slot selection |
| 9 | `addresses` | `ad_id` | `N:1` `users(u_id)` | Saved Addresses, My Location, Select Location (map lat/lng), Service Location in Booking |
| 10 | `service_requests` | `seq_id` | `N:1` `users`, `services`, `addresses` | Create Request / Booking Details, Set Service Budget, Provider Pending Requests list |
| 11 | `service_request_media` | `sqm_id` | `N:1` `service_requests(seq_id)` | Attached Photos in Review Request |
| 12 | `provider_offers` | `pr_id` | `N:1` `service_requests`, `service_provider` | Provider Accept/Offer on open service requests, price negotiation |
| 13 | `booking` | `bo_id` | `seq_id`, `pr_id`, `se_id`, `u_id`, `sr_id`, `ad_id` | Booking Confirmed, My Orders (Upcoming/Completed), Active Job, Today's Schedule |
| 14 | `booking_status_history` | `bosh_id` | `N:1` `booking(bo_id)` | Audit trail for `pending` -> `accepted` -> `en_route` -> `arrived` -> `in_progress` -> `completed` / `cancelled` |
| 15 | `payment` | `pay_id` | `N:1` `booking(bo_id)`, `users(u_id)` | Invoice & Summary (`Cash` / card), My Wallet balance & transaction history, Today's Earnings |
| 16 | `cancellations` | `can_id` | `N:1` `booking(bo_id)`, `can_canceled_by -> users` | Order/Job cancellation with reason |
| 17 | `reviews` | `rev_id` | `1:1` `booking(bo_id)` (`uq_review_booking`), `users`, `service_provider` | Provider Reviews screen (`All`, `★ 5`, `★ 4`), avg rating aggregation |
| 18 | `complaints` | `com_id` | `booking`, `com_created_by`, `com_against_user_id`, `com_resolved_by` | Help & Support ("Email Us" / issue reporting) & dispute resolution |
| 19 | `favorite_provider` | `(u_id, prs_id)` | `M:N` `users` & `provider_services` | Bookmark/favorite providers (heart icon in `Components`) |
| 20 | `notification` | `not_id` | `N:1` `users(u_id)` | Push & in-app notifications (new request, offer accepted, provider arrived, payment) |
| 21 | `conversations` | `conv_id` | `1:1` optional `booking(bo_id)` | Inbox threads per booking or direct inquiry |
| 22 | `conversation_participants` | `(conv_id, u_id)` | `M:N` `conversations` & `users` | Chat access control & participant lookup |
| 23 | `message` | `mes_id` | `N:1` `conversations(conv_id)`, `users(u_id)` | Chat messages, attachments (`mes_media_url`), read receipts (`mes_read_at`) |
