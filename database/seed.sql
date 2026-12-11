-- =============================================================================
-- HIRAFY (SAN3A) - Initial Seed Data (Idempotent)
-- =============================================================================

BEGIN;

INSERT INTO service_categories (sc_id, sc_name, sc_description, sc_icon, sc_is_active)
VALUES
    (1, 'Plumbing', 'Pipe leaks, bathroom fixtures, water heaters, and drain cleaning', 'plumbing', TRUE),
    (2, 'Electrical', 'Wiring, outlets, circuit breakers, lighting, and smart home setup', 'electrical', TRUE),
    (3, 'Carpentry', 'Furniture assembly, door installation, locks, and wood repairs', 'carpentry', TRUE),
    (4, 'Painting', 'Interior and exterior wall painting, priming, and decorative finishes', 'painting', TRUE),
    (5, 'AC Repair', 'AC diagnostics, freon refill, filter cleaning, and unit installation', 'ac_repair', TRUE),
    (6, 'Cleaning', 'Deep home cleaning, kitchen/bath sanitization, and post-renovation', 'cleaning', TRUE)
ON CONFLICT (sc_id) DO NOTHING;

SELECT setval(pg_get_serial_sequence('service_categories', 'sc_id'), COALESCE((SELECT MAX(sc_id) FROM service_categories), 1));

INSERT INTO services (se_id, sc_id, se_name, se_description, se_base_price, se_estimated_duration, se_pricing_type, se_is_active)
VALUES
    (1, 1, 'Leak & Pipe Repair', 'Fix leaking faucets, pipes, and bathroom valves', 180.00, 60, 'fixed', TRUE),
    (2, 2, 'Electrical Repair', 'Fix sparking outlets, switches, and circuit breakers', 250.00, 60, 'hourly', TRUE),
    (3, 2, 'Ceiling Fan & Lighting Setup', 'Install ceiling fans, chandeliers, and LED fixtures', 150.00, 90, 'fixed', TRUE),
    (4, 3, 'Furniture & Door Carpentry', 'Assemble furniture, repair hinges, and install doors', 200.00, 90, 'hourly', TRUE),
    (5, 4, 'Interior Room Painting', 'Full wall prep and two-coat interior painting', 250.00, 240, 'hourly', TRUE),
    (6, 5, 'AC Maintenance & Repair', 'AC cooling troubleshooting, filter wash, and gas check', 300.00, 75, 'fixed', TRUE),
    (7, 6, 'Deep Home Cleaning', 'Thorough apartment cleaning and sanitization', 350.00, 180, 'fixed', TRUE)
ON CONFLICT (se_id) DO NOTHING;

SELECT setval(pg_get_serial_sequence('services', 'se_id'), COALESCE((SELECT MAX(se_id) FROM services), 1));

COMMIT;
