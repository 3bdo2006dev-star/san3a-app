import fs from 'fs';
import path from 'path';
import bcrypt from 'bcryptjs';
import { DbClient, withTransaction } from './database';
import { logger } from './logger';
import { redisStore } from './redis';

const BOOTSTRAP_ADVISORY_LOCK_ID = 73829104;

function resolveDatabaseFile(filename: string): string {
  const candidates = [
    path.resolve(__dirname, '../../../database', filename),
    path.resolve(process.cwd(), '../database', filename),
    path.resolve(process.cwd(), 'database', filename),
  ];
  for (const candidate of candidates) {
    if (fs.existsSync(candidate)) {
      return candidate;
    }
  }
  throw new Error(`Database file not found: ${filename} (searched: ${candidates.join(', ')})`);
}

function tryResolveDatabaseFile(filename: string): string | null {
  try {
    return resolveDatabaseFile(filename);
  } catch {
    return null;
  }
}

function stripTransactionWrapper(sql: string): string {
  return sql
    .replace(/^\s*BEGIN\s*;\s*/i, '')
    .replace(/\s*COMMIT\s*;\s*$/i, '')
    .trim();
}

function hasPoolConnect(db: DbClient): db is DbClient & { connect: () => Promise<any> } {
  return typeof (db as any)?.connect === 'function';
}

async function runInBootstrapTransaction(
  db: DbClient,
  fn: (tx: DbClient) => Promise<void>
): Promise<void> {
  if (hasPoolConnect(db)) {
    await withTransaction(async (tx) => {
      await tx.query('SELECT pg_advisory_xact_lock($1)', [BOOTSTRAP_ADVISORY_LOCK_ID]);
      await fn(tx);
    }, db);
    return;
  }
  await fn(db);
}

interface SeedCategoryDef {
  scId: number;
  name: string;
  description: string;
  icon: string;
}

interface SeedServiceDef {
  seId: number;
  scId: number;
  name: string;
  description: string;
  basePrice: number;
  estimatedDuration: number;
  pricingType: 'fixed' | 'hourly';
}

const DEFAULT_CATEGORIES: SeedCategoryDef[] = [
  {
    scId: 1,
    name: 'Plumbing',
    description: 'Pipe leaks, bathroom fixtures, water heaters, and drain cleaning',
    icon: 'plumbing',
  },
  {
    scId: 2,
    name: 'Electrical',
    description: 'Wiring, outlets, circuit breakers, lighting, and smart home setup',
    icon: 'electrical',
  },
  {
    scId: 3,
    name: 'Carpentry',
    description: 'Furniture assembly, door installation, locks, and wood repairs',
    icon: 'carpentry',
  },
  {
    scId: 4,
    name: 'Painting',
    description: 'Interior and exterior wall painting, priming, and decorative finishes',
    icon: 'painting',
  },
  {
    scId: 5,
    name: 'AC Repair',
    description: 'AC diagnostics, freon refill, filter cleaning, and unit installation',
    icon: 'ac_repair',
  },
  {
    scId: 6,
    name: 'Cleaning',
    description: 'Deep home cleaning, kitchen/bath sanitization, and post-renovation',
    icon: 'cleaning',
  },
];

const DEFAULT_SERVICES: SeedServiceDef[] = [
  {
    seId: 1,
    scId: 1,
    name: 'Leak & Pipe Repair',
    description: 'Fix leaking faucets, pipes, and bathroom valves',
    basePrice: 180.0,
    estimatedDuration: 60,
    pricingType: 'fixed',
  },
  {
    seId: 2,
    scId: 2,
    name: 'Electrical Repair',
    description: 'Fix sparking outlets, switches, and circuit breakers',
    basePrice: 250.0,
    estimatedDuration: 60,
    pricingType: 'hourly',
  },
  {
    seId: 3,
    scId: 2,
    name: 'Ceiling Fan & Lighting Setup',
    description: 'Install ceiling fans, chandeliers, and LED fixtures',
    basePrice: 150.0,
    estimatedDuration: 90,
    pricingType: 'fixed',
  },
  {
    seId: 4,
    scId: 3,
    name: 'Furniture & Door Carpentry',
    description: 'Assemble furniture, repair hinges, and install doors',
    basePrice: 200.0,
    estimatedDuration: 90,
    pricingType: 'hourly',
  },
  {
    seId: 5,
    scId: 4,
    name: 'Interior Room Painting',
    description: 'Full wall prep and two-coat interior painting',
    basePrice: 250.0,
    estimatedDuration: 240,
    pricingType: 'hourly',
  },
  {
    seId: 6,
    scId: 5,
    name: 'AC Maintenance & Repair',
    description: 'AC cooling troubleshooting, filter wash, and gas check',
    basePrice: 300.0,
    estimatedDuration: 75,
    pricingType: 'fixed',
  },
  {
    seId: 7,
    scId: 6,
    name: 'Deep Home Cleaning',
    description: 'Thorough apartment cleaning and sanitization',
    basePrice: 350.0,
    estimatedDuration: 180,
    pricingType: 'fixed',
  },
];

interface SeedProviderDef {
  fName: string;
  lName: string;
  phone: string;
  email: string;
  password: string;
  bio: string;
  years: number;
  rating: number;
  jobs: number;
  seId: number;
  priceFrom: number;
  priceTo: number;
  lat: number;
  lng: number;
  city: string;
  area: string;
}

const DEMO_PROVIDERS: SeedProviderDef[] = [
  {
    fName: 'Ahmed',
    lName: 'Hassan',
    phone: '01011111111',
    email: 'provider@san3a.app',
    password: 'Provider123',
    bio: 'Master electrician specialized in home electrical networks, circuit breakers, and smart home repairs.',
    years: 10,
    rating: 4.9,
    jobs: 142,
    seId: 2,
    priceFrom: 150,
    priceTo: 300,
    lat: 31.184512,
    lng: 30.521044,
    city: 'El-Mahmoudeya',
    area: 'Beheira',
  },
  {
    fName: 'Mahmoud',
    lName: 'Ahmed',
    phone: '01022222222',
    email: 'mahmoud.plumber@san3a.app',
    password: 'Provider123',
    bio: 'Expert plumber for leak repairs, bathroom fixtures, water heaters, and drain maintenance.',
    years: 8,
    rating: 4.8,
    jobs: 98,
    seId: 1,
    priceFrom: 180,
    priceTo: 320,
    lat: 31.1901,
    lng: 30.5152,
    city: 'El-Mahmoudeya',
    area: 'Beheira',
  },
  {
    fName: 'Tarek',
    lName: 'Ziad',
    phone: '01033333333',
    email: 'tarek.carpenter@san3a.app',
    password: 'Provider123',
    bio: 'Experienced carpenter for furniture assembly, door locks, and custom wood repairs.',
    years: 7,
    rating: 4.7,
    jobs: 64,
    seId: 4,
    priceFrom: 200,
    priceTo: 380,
    lat: 31.0409,
    lng: 30.4698,
    city: 'Damanhour',
    area: 'Beheira',
  },
  {
    fName: 'Omar',
    lName: 'Ali',
    phone: '01044444444',
    email: 'omar.painter@san3a.app',
    password: 'Provider123',
    bio: 'Interior and exterior home painter delivering clean, durable decorative finishes.',
    years: 9,
    rating: 4.6,
    jobs: 110,
    seId: 5,
    priceFrom: 250,
    priceTo: 450,
    lat: 31.1322,
    lng: 30.1297,
    city: 'Kafr El Dawwar',
    area: 'Beheira',
  },
  {
    fName: 'Kareem',
    lName: 'Sayed',
    phone: '01055555555',
    email: 'kareem.ac@san3a.app',
    password: 'Provider123',
    bio: 'AC diagnostics, freon refill, deep coil wash, and split-unit installation specialist.',
    years: 6,
    rating: 4.8,
    jobs: 85,
    seId: 6,
    priceFrom: 300,
    priceTo: 500,
    lat: 31.1812,
    lng: 30.5284,
    city: 'El-Mahmoudeya',
    area: 'Beheira',
  },
  {
    fName: 'Hassan',
    lName: 'Nabil',
    phone: '01066666666',
    email: 'hassan.clean@san3a.app',
    password: 'Provider123',
    bio: 'Deep apartment cleaning, kitchen sanitization, and post-renovation cleanup specialist.',
    years: 5,
    rating: 4.7,
    jobs: 72,
    seId: 7,
    priceFrom: 350,
    priceTo: 600,
    lat: 30.8856,
    lng: 30.6644,
    city: 'Itay Al Barud',
    area: 'Beheira',
  },
];

async function ensureCatalogSeeded(tx: DbClient): Promise<void> {
  for (const cat of DEFAULT_CATEGORIES) {
    await tx.query(
      `INSERT INTO service_categories (sc_id, sc_name, sc_description, sc_icon, sc_is_active)
       VALUES ($1, $2, $3, $4, TRUE)
       ON CONFLICT (sc_id) DO NOTHING`,
      [cat.scId, cat.name, cat.description, cat.icon]
    );
  }

  await tx.query(
    `SELECT setval(
       pg_get_serial_sequence('service_categories', 'sc_id'),
       GREATEST(COALESCE((SELECT MAX(sc_id) FROM service_categories), 1), 1)
     )`
  );

  for (const svc of DEFAULT_SERVICES) {
    await tx.query(
      `INSERT INTO services (se_id, sc_id, se_name, se_description, se_base_price, se_estimated_duration, se_pricing_type, se_is_active)
       VALUES ($1, $2, $3, $4, $5, $6, $7, TRUE)
       ON CONFLICT (se_id) DO NOTHING`,
      [svc.seId, svc.scId, svc.name, svc.description, svc.basePrice, svc.estimatedDuration, svc.pricingType]
    );
  }

  await tx.query(
    `SELECT setval(
       pg_get_serial_sequence('services', 'se_id'),
       GREATEST(COALESCE((SELECT MAX(se_id) FROM services), 1), 1)
     )`
  );
}

async function removeLegacyAdminSafely(tx: DbClient): Promise<void> {
  await tx.query(
    `DELETE FROM users
     WHERE u_email = 'admin@san3a.app'
       AND u_role = 'admin'
       AND u_id NOT IN (
         SELECT u_id FROM booking
         UNION
         SELECT u_id FROM payment
         UNION
         SELECT can_canceled_by FROM cancellations
       )`
  );
}

async function upsertDemoUser(
  tx: DbClient,
  params: {
    fName: string;
    lName: string;
    phone: string;
    email: string;
    passwordHash: string;
    role: 'customer' | 'provider' | 'admin';
    updatePassword?: boolean;
  }
): Promise<number> {
  const existingByEmail = await tx.query<{ u_id: number }>(
    `SELECT u_id FROM users WHERE u_email = $1 LIMIT 1`,
    [params.email]
  );

  if (existingByEmail.rows.length > 0) {
    const existingId = Number(existingByEmail.rows[0].u_id);
    if (params.updatePassword) {
      await tx.query(
        `UPDATE users
         SET u_password_hash = $1, u_role = $2, u_status = 'active'
         WHERE u_id = $3`,
        [params.passwordHash, params.role, existingId]
      );
    } else {
      await tx.query(`UPDATE users SET u_status = 'active' WHERE u_id = $1`, [existingId]);
    }
    return existingId;
  }

  const existingByPhone = await tx.query<{ u_id: number }>(
    `SELECT u_id FROM users WHERE u_phone = $1 LIMIT 1`,
    [params.phone]
  );
  const safePhone = existingByPhone.rows.length === 0 ? params.phone : null;

  const inserted = await tx.query<{ u_id: number }>(
    `INSERT INTO users (u_f_name, u_l_name, u_phone, u_email, u_password_hash, u_role, u_status)
     VALUES ($1, $2, $3, $4, $5, $6, 'active')
     ON CONFLICT (u_email) DO UPDATE SET u_status = 'active'
     RETURNING u_id`,
    [params.fName, params.lName, safePhone, params.email, params.passwordHash, params.role]
  );
  return Number(inserted.rows[0].u_id);
}

async function seedAppDemoData(
  tx: DbClient,
  options: { skipCatalogSeed?: boolean } = {}
): Promise<Array<{ srId: number; provider: SeedProviderDef }>> {
  const custPassHash = await bcrypt.hash('Customer123', 10);
  const provPassHash = await bcrypt.hash('Provider123', 10);
  const adminPassHash = await bcrypt.hash('admin123456789', 10);

  if (!options.skipCatalogSeed) {
    await ensureCatalogSeeded(tx);
  }

  // 1. Demo Customer (matches Flutter LoginScreen Demo Customer chip)
  const custUid = await upsertDemoUser(tx, {
    fName: 'Youssef',
    lName: 'Mahmoud',
    phone: '01064634660',
    email: 'customer@san3a.app',
    passwordHash: custPassHash,
    role: 'customer',
  });

  const existingAddr = await tx.query(`SELECT ad_id FROM addresses WHERE u_id = $1 LIMIT 1`, [custUid]);
  if (existingAddr.rows.length === 0) {
    await tx.query(
      `INSERT INTO addresses (u_id, ad_label, ad_address_line, ad_city, ad_area, ad_latitude, ad_longitude)
       VALUES ($1, 'Home', 'Station St, Itay Al Barud', 'El-Mahmoudeya', 'Beheira', 31.184512, 30.521044)`,
      [custUid]
    );
  }

  // 2. Admin Account (disable/remove legacy admin@san3a.app, ensure admin1@gmail.com)
  await removeLegacyAdminSafely(tx);
  await upsertDemoUser(tx, {
    fName: 'Admin',
    lName: 'San3a',
    phone: '01099990000',
    email: 'admin1@gmail.com',
    passwordHash: adminPassHash,
    role: 'admin',
    updatePassword: true,
  });

  // 3. Verified Providers across all 6 categories (first is provider@san3a.app)
  const seededProviders: Array<{ srId: number; provider: SeedProviderDef }> = [];

  for (const p of DEMO_PROVIDERS) {
    const hash = p.email === 'provider@san3a.app' ? provPassHash : await bcrypt.hash(p.password, 10);
    const uId = await upsertDemoUser(tx, {
      fName: p.fName,
      lName: p.lName,
      phone: p.phone,
      email: p.email,
      passwordHash: hash,
      role: 'provider',
    });

    const spRes = await tx.query<{ sr_id: number }>(
      `INSERT INTO service_provider (u_id, sr_bio, sr_years_of_ex, sr_availability_st, sr_avg_rating, sr_total_com_jobs, sr_is_online, sr_verification_status)
       VALUES ($1, $2, $3, 'available', $4, $5, TRUE, 'approved')
       ON CONFLICT (u_id) DO UPDATE SET sr_verification_status = 'approved', sr_is_online = TRUE
       RETURNING sr_id`,
      [uId, p.bio, p.years, p.rating, p.jobs]
    );
    const srId = Number(spRes.rows[0].sr_id);

    await tx.query(
      `INSERT INTO provider_services (sr_id, se_id, prs_ex_years, prs_price_from, prs_price_to, prs_is_active)
       VALUES ($1, $2, $3, $4, $5, TRUE)
       ON CONFLICT (sr_id, se_id) DO NOTHING`,
      [srId, p.seId, p.years, p.priceFrom, p.priceTo]
    );

    seededProviders.push({ srId, provider: p });
  }

  return seededProviders;
}

export async function ensureDatabaseReady(
  db: DbClient,
  options: { force?: boolean } = {}
): Promise<void> {
  await db.query('SELECT 1');

  let seededProviders: Array<{ srId: number; provider: SeedProviderDef }> = [];

  await runInBootstrapTransaction(db, async (tx) => {
    const checkRes = await tx.query<{ tbl: string | null }>(
      `SELECT to_regclass('public.service_categories')::text AS tbl`
    );
    const schemaMissing = !checkRes.rows[0]?.tbl;

    if (schemaMissing || options.force) {
      logger.info('Applying database/schema.sql...');
      const schemaSql = stripTransactionWrapper(
        fs.readFileSync(resolveDatabaseFile('schema.sql'), 'utf8')
      );
      await tx.query(schemaSql);

      const seedFilePath = tryResolveDatabaseFile('seed.sql');
      if (seedFilePath) {
        logger.info('Applying database/seed.sql...');
        const seedSql = stripTransactionWrapper(fs.readFileSync(seedFilePath, 'utf8'));
        await tx.query(seedSql);
      }
    }

    // Ensure AI recommendation_logs table exists even on databases initialized before AI integration
    await tx.query(`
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
      CREATE INDEX IF NOT EXISTS idx_recommendation_logs_u_created ON recommendation_logs(u_id, created_at DESC);
      CREATE INDEX IF NOT EXISTS idx_recommendation_logs_service ON recommendation_logs(service_type, created_at DESC);
    `);

    // Always ensure service_categories and services exist before any provider_services seeding
    await ensureCatalogSeeded(tx);

    // Always ensure demo accounts & sample providers exist idempotently
    const demoCustomerCheck = await tx.query<{ u_id: number }>(
      `SELECT u_id FROM users WHERE u_email = 'customer@san3a.app' LIMIT 1`
    );
    const demoProviderServiceCheck = await tx.query<{ prs_id: number }>(
      `SELECT ps.prs_id
       FROM users u
       JOIN service_provider sp ON sp.u_id = u.u_id
       JOIN provider_services ps ON ps.sr_id = sp.sr_id
       WHERE u.u_email = 'provider@san3a.app'
       LIMIT 1`
    );

    if (
      demoCustomerCheck.rows.length === 0 ||
      demoProviderServiceCheck.rows.length === 0 ||
      options.force
    ) {
      logger.info('Seeding demo customer, admin, and verified providers...');
      seededProviders = await seedAppDemoData(tx, { skipCatalogSeed: true });
    } else {
      // Remove legacy admin@san3a.app and keep admin1@gmail.com synced on existing databases
      await removeLegacyAdminSafely(tx);
      const adminPassHash = await bcrypt.hash('admin123456789', 10);
      await upsertDemoUser(tx, {
        fName: 'Admin',
        lName: 'San3a',
        phone: '01099990000',
        email: 'admin1@gmail.com',
        passwordHash: adminPassHash,
        role: 'admin',
        updatePassword: true,
      });
    }
  });

  // Register geo coordinates in Redis after DB transaction commits
  for (const { srId, provider: p } of seededProviders) {
    try {
      await redisStore.geoAdd('providers:geo', p.lng, p.lat, String(srId));
      await redisStore.hSet(`provider:work_area:${srId}`, {
        city: p.city,
        area: p.area,
        lat: String(p.lat),
        lng: String(p.lng),
        radius_km: '15',
      });
    } catch {
      // Non-fatal if Redis is unavailable during DB-only init.
    }
  }

  logger.info('PostgreSQL database schema & seed data verified');
}
