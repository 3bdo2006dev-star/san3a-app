import { NextFunction, Request, Response, Router } from 'express';
import { z } from 'zod';
import { DbClient, pool } from '../../config/database';
import { RedisStore, redisStore } from '../../config/redis';
import { verifyAccessToken } from '../../middleware/auth.middleware';
import { validateBody } from '../../middleware/validate.middleware';
import { sendSuccess } from '../../utils/response';
import { AI_SERVICE_CATALOG, AiService } from './ai.service';

const quoteSchema = z
  .object({
    service_type: z.string().trim().min(2).max(80).optional().nullable(),
    se_id: z.coerce.number().int().positive().optional().nullable(),
    sc_id: z.coerce.number().int().positive().optional().nullable(),
    service_name: z.string().trim().min(2).max(120).optional().nullable(),
    day_of_week: z.string().trim().max(20).optional(),
    time_of_day: z.string().trim().max(20).optional(),
    weather_condition: z.string().trim().max(20).optional(),
    pricing_type: z.enum(['fixed', 'hourly']).optional(),
    complexity_factor: z.coerce.number().min(0.5).max(3.0).optional(),
  })
  .strict();

const recommendSchema = z
  .object({
    service_type: z.string().trim().min(2).max(80).optional().nullable(),
    se_id: z.coerce.number().int().positive().optional().nullable(),
    sc_id: z.coerce.number().int().positive().optional().nullable(),
    service_name: z.string().trim().min(2).max(120).optional().nullable(),
    governorate: z.string().trim().max(100).optional().nullable(),
    city: z.string().trim().max(100).optional().nullable(),
    area: z.string().trim().max(100).optional().nullable(),
    predicted_price: z.coerce.number().positive().optional().nullable(),
    top_k: z.coerce.number().int().min(1).max(20).optional(),
  })
  .strict();

const diagnoseSchema = z
  .object({
    problem_text: z.string().trim().min(3).max(2000),
    governorate: z.string().trim().max(100).optional().nullable(),
    city: z.string().trim().max(100).optional().nullable(),
    area: z.string().trim().max(100).optional().nullable(),
    day_of_week: z.string().trim().max(20).optional(),
    time_of_day: z.string().trim().max(20).optional(),
    weather_condition: z.string().trim().max(20).optional(),
    top_k: z.coerce.number().int().min(1).max(10).optional(),
  })
  .strict();

function attachOptionalUser(req: Request, _res: Response, next: NextFunction): void {
  const header = req.headers.authorization;
  if (header && header.startsWith('Bearer ')) {
    try {
      req.user = verifyAccessToken(header.slice(7).trim());
    } catch {
      // Ignore expired/invalid tokens on optional AI discovery endpoints
    }
  }
  next();
}

export function createAiRouter(db: DbClient = pool, redis: RedisStore = redisStore): Router {
  const router = Router();
  const aiService = new AiService(db, redis);

  router.get('/ai/health', async (_req, res, next) => {
    try {
      const data = await aiService.health();
      sendSuccess(res, data);
    } catch (err) {
      next(err);
    }
  });

  router.get('/ai/services', (_req, res) => {
    sendSuccess(
      res,
      AI_SERVICE_CATALOG.map((s) => ({
        service_type: s.serviceType,
        sc_id: s.scId,
        se_id: s.seId,
        name_en: s.nameEn,
        name_ar: s.nameAr,
        hourly_rate_egp: s.hourlyRateEgp,
        provisional: s.provisional,
      }))
    );
  });

  const handleQuote = async (req: Request, res: Response, next: NextFunction) => {
    try {
      const quote = await aiService.getQuote(req.body);
      sendSuccess(res, quote);
    } catch (err) {
      next(err);
    }
  };

  const handleRecommend = async (req: Request, res: Response, next: NextFunction) => {
    try {
      const data = await aiService.recommend({
        uId: req.user?.sub ?? null,
        ...req.body,
      });
      sendSuccess(res, data);
    } catch (err) {
      next(err);
    }
  };

  router.post('/ai/quote', attachOptionalUser, validateBody(quoteSchema), handleQuote);
  router.post('/quotes', attachOptionalUser, validateBody(quoteSchema), handleQuote);

  router.post('/ai/recommend', attachOptionalUser, validateBody(recommendSchema), handleRecommend);
  router.post('/recommendations', attachOptionalUser, validateBody(recommendSchema), handleRecommend);

  router.post('/ai/diagnose', attachOptionalUser, validateBody(diagnoseSchema), async (req, res, next) => {
    try {
      const result = await aiService.diagnose({
        uId: req.user?.sub ?? null,
        ...req.body,
      });
      sendSuccess(res, result);
    } catch (err) {
      next(err);
    }
  });

  return router;
}
