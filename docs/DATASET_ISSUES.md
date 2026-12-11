# HIRAFY — Dataset Quality & Schema Compatibility Issues

1. **759 Rows with Missing `final_rating` in `service_feedback_dataset_Last.csv`**:
   - Out of 300,000 rows, **759** rows have empty `final_rating`. Since `reviews.rev_rating` is `SMALLINT NOT NULL CHECK (rev_rating BETWEEN 1 AND 5)`, those 759 rows are excluded before sampling (leaving **299,241** valid rows; 50% sample = **149,620** rows).
2. **15 `service_type` Values vs. 6 Seeded Categories**:
   - `seed.sql` originally had 6 categories and 7 services. The dataset contains 15 `service_type` values (`appliance_repair`, `it_support`, `satellite_installation`, `furniture_assembly`, `locksmith`, `roof_leak_repair`, `pest_control`, `furniture_moving`, `delivery`, plus the original 6). `seed_from_dataset.py` inserts the remaining services (and Category 7 `Moving & Delivery`) using `ON CONFLICT DO NOTHING` without touching `schema.sql`.
3. **Sub-Ratings Not Individually Modeled in `reviews`**:
   - `reviews` only has `rev_rating` (`1..5`) and `rev_comment` (`TEXT`). Multi-dimensional scores (`worker_satisfaction`, `customer_satisfaction`, `cost_satisfaction`, etc.) cannot be stored as separate columns without modifying `schema.sql`.
4. **No GPS Coordinates (`lat`/`lng`) in `egypt_areas_300k.csv`**:
   - `addresses.ad_latitude` and `addresses.ad_longitude` remain `NULL` for seeded dataset addresses.
5. **Scale Warning for 50% Sample (149,620 Rows)**:
   - 50% of valid rows = **149,620** requests + **149,620** bookings + **149,620** history rows + **149,620** reviews + **85,475** customers + **85,476** addresses + **19,990** providers (**~789,000 total rows**).
   - While `seed_from_dataset.py --ratio 0.5` supports the full 50% cleanly via batched `execute_values`, for quick live UI demos with Flutter we also support `--ratio 0.02` (~6,000 bookings) if faster seeding is preferred.
6. **Current Execution Blocker**:
   - `postgresql-x64-18` is running on `localhost:5432`, but requires the `postgres` user password (or a configured `DATABASE_URL` with an existing `hirafy_db`) before `seed_from_dataset.py` can execute against the live database.
