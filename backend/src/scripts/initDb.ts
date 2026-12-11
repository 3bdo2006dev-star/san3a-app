import { pool } from '../config/database';
import { ensureDatabaseReady } from '../config/bootstrap';
import { logger } from '../config/logger';

async function run() {
  try {
    await ensureDatabaseReady(pool, { force: true });
    logger.info('Database initialization and seeding completed successfully.');
    await pool.end();
    process.exit(0);
  } catch (err) {
    logger.error({ err }, 'Database initialization failed. Check DATABASE_URL in backend/.env and ensure PostgreSQL is running.');
    await pool.end().catch(() => {});
    process.exit(1);
  }
}

run();
