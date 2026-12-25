import cors from 'cors';
import express, { Express } from 'express';
import helmet from 'helmet';
import pinoHttp from 'pino-http';
import swaggerUi from 'swagger-ui-express';
import { DbClient, pool, withTransaction } from './config/database';
import { env } from './config/env';
import { logger } from './config/logger';
import { RedisStore, redisStore } from './config/redis';
import { openApiSpec } from './docs/openapi';
import { errorMiddleware } from './middleware/error.middleware';
import { localeMiddleware } from './middleware/locale.middleware';
import { globalRateLimiter } from './middleware/rateLimit.middleware';
import { createAdminRouter } from './modules/admin/admin.routes';
import { createAiRouter } from './modules/ai/ai.routes';
import { createAuthRouter } from './modules/auth/auth.routes';
import { AuthService } from './modules/auth/auth.service';
import { createBookingsRouter } from './modules/bookings/bookings.routes';
import { createCatalogRouter } from './modules/catalog/catalog.routes';
import { createChatRouter } from './modules/chat/chat.routes';
import { ChatService } from './modules/chat/chat.service';
import { createNotificationsRouter } from './modules/notifications/notifications.routes';
import { createProvidersRouter } from './modules/providers/providers.routes';
import { createRequestsRouter } from './modules/requests/requests.routes';
import { createSupportRouter } from './modules/support/support.routes';
import { createUploadsRouter } from './modules/uploads/uploads.routes';
import { createUsersRouter } from './modules/users/users.routes';

export interface AppDeps {
  db?: DbClient;
  redis?: RedisStore;
  txRunner?: typeof withTransaction;
}

export function createApp(deps: AppDeps = {}): { app: Express; chatService: ChatService } {
  const db = deps.db ?? pool;
  const redis = deps.redis ?? redisStore;
  const txRunner = deps.txRunner ?? withTransaction;

  const app = express();
  app.use(
    helmet({
      crossOriginResourcePolicy: { policy: 'cross-origin' },
    })
  );
  app.use(cors({ origin: env.CORS_ORIGIN }));
  app.use(express.json({ limit: '2mb' }));
  app.use(pinoHttp({ logger }));
  app.use(globalRateLimiter);
  app.use(localeMiddleware);

  app.get('/health', async (_req, res) => {
    let pgStatus: 'up' | 'down' = 'down';
    let redisStatus: 'up' | 'down' = 'down';

    try {
      await db.query('SELECT 1');
      pgStatus = 'up';
    } catch {
      pgStatus = 'down';
    }

    try {
      await redis.get('health:ping');
      redisStatus = 'up';
    } catch {
      redisStatus = 'down';
    }

    const healthy = pgStatus === 'up' && redisStatus === 'up';
    res.status(healthy ? 200 : 503).json({
      success: healthy,
      status: healthy ? 'ok' : 'degraded',
      dependencies: {
        postgres: pgStatus,
        redis: redisStatus,
      },
      timestamp: new Date().toISOString(),
    });
  });

  app.get('/', (_req, res) =>
    res.json({
      success: true,
      service: 'San3a (صنعة) Backend & AI',
      docs: '/api/docs',
      api_base: '/api/v1',
    })
  );
  app.get('/api/docs.json', (_req, res) => res.json(openApiSpec));
  app.use('/api/docs', swaggerUi.serve, swaggerUi.setup(openApiSpec));

  const authService = new AuthService(db, redis, txRunner);
  const chatService = new ChatService(db, redis);

  app.use('/api/v1/auth', createAuthRouter(authService));
  app.use('/api/v1', createAiRouter(db, redis));
  app.use('/api/v1', createUsersRouter(db));
  app.use('/api/v1', createCatalogRouter(db, redis));
  app.use('/api/v1/provider', createProvidersRouter(db, redis, txRunner));
  app.use('/api/v1', createRequestsRouter(db, redis, txRunner));
  app.use('/api/v1', createBookingsRouter(db, redis, txRunner));
  app.use('/api/v1', createChatRouter(chatService, db, txRunner));
  app.use('/api/v1', createNotificationsRouter(db));
  app.use('/api/v1', createSupportRouter(db));
  app.use('/api/v1', createUploadsRouter(db));
  app.use('/api/v1/admin', createAdminRouter(db, txRunner));

  app.use((_req, res) => {
    res.status(404).json({
      success: false,
      error: { code: 'NOT_FOUND', message: 'Endpoint not found' },
    });
  });

  app.use(errorMiddleware);

  return { app, chatService };
}
