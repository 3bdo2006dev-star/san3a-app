import { createApp } from '../src/app';
import { ensureDatabaseReady } from '../src/config/bootstrap';
import { pool } from '../src/config/database';
import { env } from '../src/config/env';
import { logger } from '../src/config/logger';

const { app } = createApp();
let initPromise: Promise<void> | null = null;

export default async function handler(req: any, res: any) {
  if (env.AUTO_MIGRATE_DB && !initPromise) {
    initPromise = ensureDatabaseReady(pool).catch((err) => {
      initPromise = null;
      throw err;
    });
  }
  if (initPromise) {
    try {
      await initPromise;
    } catch (err) {
      logger.error({ err }, 'Database initialization failed on serverless cold start');
      return res.status(503).json({
        success: false,
        error: {
          code: 'DB_UNAVAILABLE',
          message: 'Database connection or initialization failed',
          detail: err instanceof Error ? err.message : String(err),
          pg_code: (err as { code?: string })?.code ?? null,
        },
      });
    }
  }
  return app(req, res);
}
