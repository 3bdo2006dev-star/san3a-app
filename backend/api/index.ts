import { createApp } from '../src/app';
import { ensureDatabaseReady } from '../src/config/bootstrap';
import { pool } from '../src/config/database';
import { env } from '../src/config/env';

const { app } = createApp();
let initPromise: Promise<void> | null = null;

export default async function handler(req: unknown, res: unknown) {
  if (env.AUTO_MIGRATE_DB && !initPromise) {
    initPromise = ensureDatabaseReady(pool).catch((err) => {
      initPromise = null;
      throw err;
    });
  }
  if (initPromise) {
    await initPromise;
  }
  return app(req as Parameters<typeof app>[0], res as Parameters<typeof app>[1]);
}
