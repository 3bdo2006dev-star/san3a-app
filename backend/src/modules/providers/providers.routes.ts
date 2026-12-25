import { Router } from 'express';
import { z } from 'zod';
import { DbClient, pool, withTransaction } from '../../config/database';
import { RedisStore, redisStore } from '../../config/redis';
import { authenticate, requireRole } from '../../middleware/auth.middleware';
import { validateBody } from '../../middleware/validate.middleware';
import { Errors } from '../../utils/errors';
import { buildPaginationMeta, parsePagination } from '../../utils/pagination';
import { sendSuccess } from '../../utils/response';
import { storageProvider, uploadMiddleware } from '../uploads/storage.service';

const workAreaSchema = z
  .object({
    city: z.string().trim().min(2).max(100),
    area: z.string().trim().max(100).optional().default(''),
    lat: z.number().min(-90).max(90),
    lng: z.number().min(-180).max(180),
    radius_km: z.number().min(1).max(100).default(10),
  })
  .strict();

const providerServicesSchema = z
  .object({
    services: z
      .array(
        z.object({
          se_id: z.number().int().positive(),
          prs_ex_years: z.number().int().min(0).default(0),
          prs_price_from: z.number().min(0),
          prs_price_to: z.number().min(0).nullable().optional(),
          prs_is_active: z.boolean().default(true),
        })
      )
      .min(1),
  })
  .strict();

const availabilitySchema = z
  .object({
    slots: z.array(
      z.object({
        pra_day_of_week: z.number().int().min(0).max(6),
        pra_start_time: z.string().regex(/^\d{2}:\d{2}(:\d{2})?$/),
        pra_end_time: z.string().regex(/^\d{2}:\d{2}(:\d{2})?$/),
        pra_is_available: z.boolean().default(true),
      })
    ),
  })
  .strict();

const unavailabilitySchema = z
  .object({
    prau_start_datetime: z.string().datetime(),
    prau_end_datetime: z.string().datetime(),
    prau_reason: z.string().trim().max(500).optional().nullable(),
  })
  .strict();

const portfolioSchema = z
  .object({
    photo_keys: z.array(z.string().min(5)).max(20),
  })
  .strict();

export function createProvidersRouter(
  db: DbClient = pool,
  redis: RedisStore = redisStore,
  txRunner: typeof withTransaction = withTransaction
): Router {
  const router = Router();

  router.use(authenticate, requireRole('provider'));

  router.get('/dashboard', async (req, res, next) => {
    try {
      const srId = req.user!.sr_id!;
      const spRes = await db.query(`SELECT * FROM service_provider WHERE sr_id = $1`, [srId]);
      if (spRes.rows.length === 0) return next(Errors.notFound('PROVIDER_NOT_FOUND', 'Provider profile not found'));

      const earningsRes = await db.query<{ today_earnings: string; completed_jobs_today: string }>(
        `SELECT COALESCE(SUM(COALESCE(p.pay_amount, sr.seq_budget_max, sr.seq_budget_min, s.se_base_price, 0)), 0)::text AS today_earnings,
                COUNT(DISTINCT b.bo_id)::text AS completed_jobs_today
         FROM booking b
         LEFT JOIN payment p ON p.bo_id = b.bo_id AND p.pay_payment_status = 'paid'
         LEFT JOIN service_requests sr ON sr.seq_id = b.seq_id
         LEFT JOIN services s ON s.se_id = b.se_id
         WHERE b.sr_id = $1 AND b.bo_status = 'completed'
           AND b.bo_updated_at >= DATE_TRUNC('day', NOW())`,
        [srId]
      );

      const scheduleRes = await db.query(
        `SELECT b.bo_id, b.seq_id, b.bo_scheduled_at, b.bo_status,
                COALESCE(sr.seq_budget_max, sr.seq_budget_min, s.se_base_price) AS bo_total_amount,
                s.se_name, u.u_f_name, u.u_l_name,
                a.ad_city, a.ad_area, a.ad_address_line, sr.seq_description
         FROM booking b
         JOIN services s ON s.se_id = b.se_id
         JOIN users u ON u.u_id = b.u_id
         LEFT JOIN addresses a ON a.ad_id = b.ad_id
         LEFT JOIN service_requests sr ON sr.seq_id = b.seq_id
         WHERE b.sr_id = $1 AND b.bo_status IN ('accepted', 'en_route', 'arrived', 'in_progress')
         ORDER BY b.bo_scheduled_at ASC NULLS LAST
         LIMIT 5`,
        [srId]
      );

      const workArea = await redis.hGetAll(`provider:work_area:${srId}`);
      sendSuccess(res, {
        ...spRes.rows[0],
        is_verified: spRes.rows[0].sr_verification_status === 'approved',
        today_earnings: Number(earningsRes.rows[0]?.today_earnings ?? 0),
        completed_jobs_today: Number(earningsRes.rows[0]?.completed_jobs_today ?? 0),
        work_area: Object.keys(workArea).length > 0 ? workArea : null,
        today_schedule: scheduleRes.rows,
      });
    } catch (err) {
      next(err);
    }
  });

  router.patch('/online-status', async (req, res, next) => {
    try {
      const srId = req.user!.sr_id!;
      const isOnline = Boolean(req.body?.sr_is_online);
      const { rows } = await db.query(
        `SELECT sr_verification_status FROM service_provider WHERE sr_id = $1`,
        [srId]
      );
      if (rows.length === 0) return next(Errors.notFound('PROVIDER_NOT_FOUND', 'Provider not found'));
      if (isOnline && rows[0].sr_verification_status !== 'approved') {
        return next(Errors.forbidden('PROVIDER_NOT_VERIFIED', 'Identity verification must be approved before going online'));
      }
      await db.query(`UPDATE service_provider SET sr_is_online = $1, sr_updated_at = NOW() WHERE sr_id = $2`, [
        isOnline,
        srId,
      ]);
      sendSuccess(res, { sr_is_online: isOnline }, 'Online status updated');
    } catch (err) {
      next(err);
    }
  });

  router.put('/work-area', validateBody(workAreaSchema), async (req, res, next) => {
    try {
      const srId = req.user!.sr_id!;
      const d = req.body as z.infer<typeof workAreaSchema>;
      await redis.geoAdd('providers:geo', d.lng, d.lat, String(srId));
      await redis.hSet(`provider:work_area:${srId}`, {
        city: d.city,
        area: d.area,
        lat: String(d.lat),
        lng: String(d.lng),
        radius_km: String(d.radius_km),
      });
      sendSuccess(res, d, 'Work area saved');
    } catch (err) {
      next(err);
    }
  });

  router.post('/services', validateBody(providerServicesSchema), async (req, res, next) => {
    try {
      const srId = req.user!.sr_id!;
      const { services } = req.body as z.infer<typeof providerServicesSchema>;
      const saved = await txRunner(async (tx) => {
        const out = [];
        for (const item of services) {
          if (item.prs_price_to != null && item.prs_price_to < item.prs_price_from) {
            throw Errors.unprocessable('INVALID_PRICE_RANGE', 'prs_price_to must be >= prs_price_from');
          }
          const { rows } = await tx.query(
            `INSERT INTO provider_services (sr_id, se_id, prs_ex_years, prs_price_from, prs_price_to, prs_is_active)
             VALUES ($1, $2, $3, $4, $5, $6)
             ON CONFLICT (sr_id, se_id) DO UPDATE
               SET prs_ex_years = EXCLUDED.prs_ex_years,
                   prs_price_from = EXCLUDED.prs_price_from,
                   prs_price_to = EXCLUDED.prs_price_to,
                   prs_is_active = EXCLUDED.prs_is_active
             RETURNING *`,
            [srId, item.se_id, item.prs_ex_years, item.prs_price_from, item.prs_price_to ?? null, item.prs_is_active]
          );
          out.push(rows[0]);
        }
        return out;
      });
      sendSuccess(res, saved, 'Provider services updated');
    } catch (err) {
      next(err);
    }
  });

  router.get('/availability', async (req, res, next) => {
    try {
      const { rows } = await db.query(
        `SELECT * FROM provider_availability WHERE sr_id = $1 ORDER BY pra_day_of_week ASC, pra_start_time ASC`,
        [req.user!.sr_id!]
      );
      sendSuccess(res, rows);
    } catch (err) {
      next(err);
    }
  });

  router.put('/availability', validateBody(availabilitySchema), async (req, res, next) => {
    try {
      const srId = req.user!.sr_id!;
      const { slots } = req.body as z.infer<typeof availabilitySchema>;
      const inserted = await txRunner(async (tx) => {
        await tx.query(`DELETE FROM provider_availability WHERE sr_id = $1`, [srId]);
        const out = [];
        for (const s of slots) {
          const { rows } = await tx.query(
            `INSERT INTO provider_availability (sr_id, pra_day_of_week, pra_start_time, pra_end_time, pra_is_available)
             VALUES ($1, $2, $3, $4, $5) RETURNING *`,
            [srId, s.pra_day_of_week, s.pra_start_time, s.pra_end_time, s.pra_is_available]
          );
          out.push(rows[0]);
        }
        return out;
      });
      sendSuccess(res, inserted, 'Availability updated');
    } catch (err) {
      next(err);
    }
  });

  router.post('/unavailability', validateBody(unavailabilitySchema), async (req, res, next) => {
    try {
      const d = req.body as z.infer<typeof unavailabilitySchema>;
      if (new Date(d.prau_end_datetime) <= new Date(d.prau_start_datetime)) {
        return next(Errors.unprocessable('INVALID_RANGE', 'End datetime must be after start datetime'));
      }
      const { rows } = await db.query(
        `INSERT INTO provider_unavailability (sr_id, prau_start_datetime, prau_end_datetime, prau_reason)
         VALUES ($1, $2, $3, $4) RETURNING *`,
        [req.user!.sr_id!, d.prau_start_datetime, d.prau_end_datetime, d.prau_reason ?? null]
      );
      sendSuccess(res, rows[0], 'Unavailability added', 201);
    } catch (err) {
      next(err);
    }
  });

  router.delete('/unavailability/:prauId', async (req, res, next) => {
    try {
      const prauId = Number(req.params.prauId);
      const { rows } = await db.query(`SELECT sr_id FROM provider_unavailability WHERE prau_id = $1`, [prauId]);
      if (rows.length === 0) return next(Errors.notFound());
      if (Number(rows[0].sr_id) !== req.user!.sr_id) return next(Errors.forbidden());
      await db.query(`DELETE FROM provider_unavailability WHERE prau_id = $1`, [prauId]);
      sendSuccess(res, null, 'Unavailability removed');
    } catch (err) {
      next(err);
    }
  });

  router.get('/documents', async (req, res, next) => {
    try {
      const srId = req.user!.sr_id!;
      const sp = await db.query(`SELECT sr_verification_status FROM service_provider WHERE sr_id = $1`, [srId]);
      const docs = await db.query(`SELECT * FROM provider_documents WHERE sr_id = $1 ORDER BY pd_created_at DESC`, [srId]);
      sendSuccess(res, {
        sr_verification_status: sp.rows[0]?.sr_verification_status ?? 'pending',
        documents: docs.rows,
      });
    } catch (err) {
      next(err);
    }
  });

  const handleDocUpload = async (srId: number, docType: string, docNum: string | null, file: Express.Multer.File, isUpdate: boolean) => {
    const saved = await storageProvider.save('provider_documents', srId, file.buffer, file.mimetype);
    return txRunner(async (tx) => {
      const { rows } = await tx.query(
        `INSERT INTO provider_documents (sr_id, pd_doc_type, pd_doc_url, pd_doc_num, pd_status)
         VALUES ($1, $2, $3, $4, 'pending') RETURNING *`,
        [srId, docType, saved.url, docNum]
      );
      if (isUpdate) {
        await tx.query(
          `UPDATE service_provider SET sr_verification_status = 'pending', sr_is_online = FALSE, sr_updated_at = NOW() WHERE sr_id = $1`,
          [srId]
        );
      }
      return rows[0];
    });
  };

  router.post('/documents', uploadMiddleware.single('file'), async (req, res, next) => {
    try {
      if (!req.file) return next(Errors.badRequest('FILE_REQUIRED', 'Document file is required'));
      const docType = String(req.body?.pd_doc_type || req.body?.doc_type || '');
      if (!['national_id_front', 'national_id_back', 'selfie'].includes(docType)) {
        return next(Errors.unprocessable('INVALID_DOC_TYPE', 'doc_type must be national_id_front, national_id_back, or selfie'));
      }
      const doc = await handleDocUpload(req.user!.sr_id!, docType, req.body?.pd_doc_num ?? null, req.file, false);
      sendSuccess(res, doc, 'Document uploaded for verification', 201);
    } catch (err) {
      next(err);
    }
  });

  router.post('/documents/update', uploadMiddleware.single('file'), async (req, res, next) => {
    try {
      if (!req.file) return next(Errors.badRequest('FILE_REQUIRED', 'Document file is required'));
      const docType = String(req.body?.pd_doc_type || req.body?.doc_type || '');
      if (!['national_id_front', 'national_id_back', 'selfie'].includes(docType)) {
        return next(Errors.unprocessable('INVALID_DOC_TYPE', 'Invalid document type'));
      }
      const doc = await handleDocUpload(req.user!.sr_id!, docType, req.body?.pd_doc_num ?? null, req.file, true);
      sendSuccess(res, doc, 'Document update submitted; new job requests paused until re-verified', 201);
    } catch (err) {
      next(err);
    }
  });

  router.get('/wallet', async (req, res, next) => {
    try {
      const srId = req.user!.sr_id!;
      const { page, limit, offset } = parsePagination(req.query as Record<string, unknown>);
      const totalsRes = await db.query<{ total_balance: string; today_earnings: string }>(
        `SELECT COALESCE(SUM(p.pay_amount), 0)::text AS total_balance,
                COALESCE(SUM(CASE WHEN p.pay_paid_at >= DATE_TRUNC('day', NOW()) THEN p.pay_amount ELSE 0 END), 0)::text AS today_earnings
         FROM payment p
         JOIN booking b ON b.bo_id = p.bo_id
         WHERE b.sr_id = $1 AND p.pay_payment_status = 'paid'`,
        [srId]
      );
      const txRes = await db.query(
        `SELECT p.pay_id, p.bo_id, p.pay_amount, p.pay_currency, p.pay_payment_method, p.pay_payment_status, p.pay_paid_at,
                u.u_f_name, u.u_l_name
         FROM payment p
         JOIN booking b ON b.bo_id = p.bo_id
         JOIN users u ON u.u_id = b.u_id
         WHERE b.sr_id = $1 AND p.pay_payment_status = 'paid'
         ORDER BY p.pay_paid_at DESC NULLS LAST, p.pay_created_at DESC
         LIMIT $2 OFFSET $3`,
        [srId, limit, offset]
      );
      const countRes = await db.query<{ total: string }>(
        `SELECT COUNT(*)::text AS total FROM payment p JOIN booking b ON b.bo_id = p.bo_id WHERE b.sr_id = $1 AND p.pay_payment_status = 'paid'`,
        [srId]
      );
      sendSuccess(
        res,
        {
          total_balance: Number(totalsRes.rows[0]?.total_balance ?? 0),
          today_earnings: Number(totalsRes.rows[0]?.today_earnings ?? 0),
          currency: 'EGP',
          transactions: txRes.rows,
        },
        'Wallet retrieved',
        200,
        buildPaginationMeta(page, limit, Number(countRes.rows[0]?.total ?? 0))
      );
    } catch (err) {
      next(err);
    }
  });

  router.get('/verified-jobs', async (req, res, next) => {
    try {
      const srId = req.user!.sr_id!;
      const { rows } = await db.query(
        `SELECT b.bo_id, b.bo_updated_at, s.se_name, u.u_f_name, u.u_l_name
         FROM booking b
         JOIN services s ON s.se_id = b.se_id
         JOIN users u ON u.u_id = b.u_id
         WHERE b.sr_id = $1 AND b.bo_status = 'completed'
         ORDER BY b.bo_updated_at DESC
         LIMIT 30`,
        [srId]
      );
      const withProofs = await Promise.all(
        rows.map(async (r) => {
          const proofKey = await redis.get(`booking:proof:${r.bo_id}`);
          return { ...r, proof_key: proofKey, proof_url: proofKey ? `/api/v1/files/${proofKey}` : null };
        })
      );
      sendSuccess(res, withProofs);
    } catch (err) {
      next(err);
    }
  });

  router.get('/portfolio', async (req, res, next) => {
    try {
      const srId = req.user!.sr_id!;
      const raw = await redis.get(`provider:portfolio:${srId}`);
      const photoKeys = raw ? (JSON.parse(raw) as string[]) : [];
      sendSuccess(res, {
        photo_keys: photoKeys,
        urls: photoKeys.map((k) => `/api/v1/files/${k}`),
      });
    } catch (err) {
      next(err);
    }
  });

  router.put('/portfolio', validateBody(portfolioSchema), async (req, res, next) => {
    try {
      const srId = req.user!.sr_id!;
      const { photo_keys } = req.body as z.infer<typeof portfolioSchema>;
      await redis.set(`provider:portfolio:${srId}`, JSON.stringify(photo_keys));
      sendSuccess(res, { photo_keys }, 'Portfolio updated');
    } catch (err) {
      next(err);
    }
  });

  return router;
}
