import { Router } from 'express';
import { z } from 'zod';
import { DbClient, pool, withTransaction } from '../../config/database';
import { authenticate, requireRole } from '../../middleware/auth.middleware';
import { validateBody } from '../../middleware/validate.middleware';
import { realtimeEmitter } from '../../realtime/socket';
import { Errors } from '../../utils/errors';
import { buildPaginationMeta, parsePagination } from '../../utils/pagination';
import { sendSuccess } from '../../utils/response';
import { pushNotificationService } from '../notifications/push.service';

const verifyProviderSchema = z
  .object({
    status: z.enum(['approved', 'rejected']),
    reason: z.string().trim().max(500).optional(),
  })
  .strict();

const resolveComplaintSchema = z
  .object({
    com_status: z.enum(['resolved', 'closed']),
    com_resolution: z.string().trim().min(2).max(2000),
  })
  .strict();

const categorySchema = z
  .object({
    sc_name: z.string().trim().min(2).max(150),
    sc_description: z.string().trim().max(1000).optional().nullable(),
    sc_icon: z.string().trim().max(500).optional().nullable(),
    sc_image: z.string().trim().max(500).optional().nullable(),
    sc_is_active: z.boolean().default(true),
  })
  .strict();

const serviceSchema = z
  .object({
    sc_id: z.number().int().positive(),
    se_name: z.string().trim().min(2).max(150),
    se_description: z.string().trim().max(1000).optional().nullable(),
    se_base_price: z.number().min(0).default(0),
    se_estimated_duration: z.number().int().positive().optional().nullable(),
    se_pricing_type: z.enum(['fixed', 'hourly']).default('fixed'),
    se_is_active: z.boolean().default(true),
  })
  .strict();

export function createAdminRouter(db: DbClient = pool, txRunner: typeof withTransaction = withTransaction): Router {
  const router = Router();
  router.use(authenticate, requireRole('admin'));

  router.get('/providers/pending', async (req, res, next) => {
    try {
      const { page, limit, offset } = parsePagination(req.query as Record<string, unknown>);
      const { rows } = await db.query(
        `SELECT sp.*, u.u_f_name, u.u_l_name, u.u_phone, u.u_email
         FROM service_provider sp
         JOIN users u ON u.u_id = sp.u_id
         WHERE sp.sr_verification_status = 'pending'
         ORDER BY sp.sr_created_at ASC
         LIMIT $1 OFFSET $2`,
        [limit, offset]
      );
      sendSuccess(res, rows, 'Pending providers retrieved', 200, buildPaginationMeta(page, limit, rows.length));
    } catch (err) {
      next(err);
    }
  });

  router.patch('/providers/:srId/verify', validateBody(verifyProviderSchema), async (req, res, next) => {
    try {
      const srId = Number(req.params.srId);
      const { status, reason } = req.body as z.infer<typeof verifyProviderSchema>;

      const updated = await txRunner(async (tx) => {
        const spRes = await tx.query(
          `UPDATE service_provider SET sr_verification_status = $1, sr_updated_at = NOW() WHERE sr_id = $2 RETURNING *`,
          [status, srId]
        );
        if (spRes.rows.length === 0) throw Errors.notFound('PROVIDER_NOT_FOUND', 'Provider not found');
        await tx.query(
          `UPDATE provider_documents
           SET pd_status = $1, pd_verified_by = $2, pd_verified_at = NOW()
           WHERE sr_id = $3 AND pd_status = 'pending'`,
          [status, req.user!.sub, srId]
        );
        const providerUserId = Number(spRes.rows[0].u_id);
        const notifRes = await tx.query(
          `INSERT INTO notification (u_id, not_type, not_title, not_body, not_data)
           VALUES ($1, 'verification_result', 'Verification Update', $2, $3::jsonb) RETURNING *`,
          [
            providerUserId,
            status === 'approved' ? 'Your account is verified!' : `Verification rejected: ${reason ?? 'Check documents'}`,
            JSON.stringify({ sr_id: srId, status }),
          ]
        );
        return { provider: spRes.rows[0], providerUserId, notification: notifRes.rows[0] };
      });

      realtimeEmitter.emitToUser(updated.providerUserId, 'notification:new', updated.notification);
      await pushNotificationService.sendToUser({
        userId: updated.providerUserId,
        title: 'Verification Update',
        body: updated.notification.not_body,
      });

      sendSuccess(res, updated.provider, `Provider ${status}`);
    } catch (err) {
      next(err);
    }
  });

  router.get('/complaints', async (req, res, next) => {
    try {
      const { page, limit, offset } = parsePagination(req.query as Record<string, unknown>);
      const status = req.query.status ? String(req.query.status) : null;
      const { rows } = await db.query(
        `SELECT * FROM complaints
         WHERE ($1::varchar IS NULL OR com_status = $1)
         ORDER BY com_created_at DESC LIMIT $2 OFFSET $3`,
        [status, limit, offset]
      );
      sendSuccess(res, rows, 'Complaints retrieved', 200, buildPaginationMeta(page, limit, rows.length));
    } catch (err) {
      next(err);
    }
  });

  router.patch('/complaints/:comId/resolve', validateBody(resolveComplaintSchema), async (req, res, next) => {
    try {
      const comId = Number(req.params.comId);
      const { com_status, com_resolution } = req.body as z.infer<typeof resolveComplaintSchema>;
      const { rows } = await db.query(
        `UPDATE complaints
         SET com_status = $1, com_resolution = $2, com_resolved_by = $3, com_resolved_at = NOW()
         WHERE com_id = $4
         RETURNING *`,
        [com_status, com_resolution, req.user!.sub, comId]
      );
      if (rows.length === 0) return next(Errors.notFound('COMPLAINT_NOT_FOUND', 'Complaint not found'));
      sendSuccess(res, rows[0], 'Complaint resolved');
    } catch (err) {
      next(err);
    }
  });

  router.post('/categories', validateBody(categorySchema), async (req, res, next) => {
    try {
      const d = req.body as z.infer<typeof categorySchema>;
      const { rows } = await db.query(
        `INSERT INTO service_categories (sc_name, sc_description, sc_icon, sc_image, sc_is_active)
         VALUES ($1, $2, $3, $4, $5) RETURNING *`,
        [d.sc_name, d.sc_description ?? null, d.sc_icon ?? null, d.sc_image ?? null, d.sc_is_active]
      );
      sendSuccess(res, rows[0], 'Category created', 201);
    } catch (err) {
      next(err);
    }
  });

  router.patch('/categories/:scId', validateBody(categorySchema.partial()), async (req, res, next) => {
    try {
      const scId = Number(req.params.scId);
      const d = req.body as Partial<z.infer<typeof categorySchema>>;
      const { rows } = await db.query(
        `UPDATE service_categories
         SET sc_name = COALESCE($1, sc_name),
             sc_description = COALESCE($2, sc_description),
             sc_icon = COALESCE($3, sc_icon),
             sc_image = COALESCE($4, sc_image),
             sc_is_active = COALESCE($5, sc_is_active)
         WHERE sc_id = $6 RETURNING *`,
        [d.sc_name ?? null, d.sc_description ?? null, d.sc_icon ?? null, d.sc_image ?? null, d.sc_is_active ?? null, scId]
      );
      if (rows.length === 0) return next(Errors.notFound('CATEGORY_NOT_FOUND', 'Category not found'));
      sendSuccess(res, rows[0], 'Category updated');
    } catch (err) {
      next(err);
    }
  });

  router.post('/services', validateBody(serviceSchema), async (req, res, next) => {
    try {
      const d = req.body as z.infer<typeof serviceSchema>;
      const { rows } = await db.query(
        `INSERT INTO services (sc_id, se_name, se_description, se_base_price, se_estimated_duration, se_pricing_type, se_is_active)
         VALUES ($1, $2, $3, $4, $5, $6, $7) RETURNING *`,
        [
          d.sc_id,
          d.se_name,
          d.se_description ?? null,
          d.se_base_price,
          d.se_estimated_duration ?? null,
          d.se_pricing_type,
          d.se_is_active,
        ]
      );
      sendSuccess(res, rows[0], 'Service created', 201);
    } catch (err) {
      next(err);
    }
  });

  router.patch('/services/:seId', validateBody(serviceSchema.partial()), async (req, res, next) => {
    try {
      const seId = Number(req.params.seId);
      const d = req.body as Partial<z.infer<typeof serviceSchema>>;
      const { rows } = await db.query(
        `UPDATE services
         SET sc_id = COALESCE($1, sc_id),
             se_name = COALESCE($2, se_name),
             se_description = COALESCE($3, se_description),
             se_base_price = COALESCE($4, se_base_price),
             se_estimated_duration = COALESCE($5, se_estimated_duration),
             se_pricing_type = COALESCE($6, se_pricing_type),
             se_is_active = COALESCE($7, se_is_active)
         WHERE se_id = $8 RETURNING *`,
        [
          d.sc_id ?? null,
          d.se_name ?? null,
          d.se_description ?? null,
          d.se_base_price ?? null,
          d.se_estimated_duration ?? null,
          d.se_pricing_type ?? null,
          d.se_is_active ?? null,
          seId,
        ]
      );
      if (rows.length === 0) return next(Errors.notFound('SERVICE_NOT_FOUND', 'Service not found'));
      sendSuccess(res, rows[0], 'Service updated');
    } catch (err) {
      next(err);
    }
  });

  return router;
}
