import http from 'http';
import { createApp } from './app';
import { ensureDatabaseReady } from './config/bootstrap';
import { pool } from './config/database';
import { env } from './config/env';
import { logger } from './config/logger';
import { initSocketServer } from './realtime/socket';

async function bootstrap() {
  if (env.AUTO_MIGRATE_DB) {
    try {
      await ensureDatabaseReady(pool);
    } catch (err) {
      logger.error(
        { err },
        'Failed to initialize PostgreSQL database on startup. Verify DATABASE_URL in backend/.env and that PostgreSQL is running.'
      );
      process.exit(1);
    }
  }

  const { app, chatService } = createApp();
  const server = http.createServer(app);

  initSocketServer(server, pool, chatService);

  server.listen(env.PORT, () => {
    logger.info({ port: env.PORT, env: env.NODE_ENV }, 'HIRAFY backend server listening');
  });
}

bootstrap();
