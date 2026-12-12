import { Router } from 'express';
import { z } from 'zod';
import { DbClient, pool, withTransaction } from '../../config/database';
import { RedisStore, redisStore } from '../../config/redis';
import { authenticate, requireRole } from '../../middleware/auth.middleware';
import { validateBody } from '../../middleware/validate.middleware';
import { realtimeEmitter } from '../../realtime/socket';
import { Errors } from '../../utils/errors';
import { buildPaginationMeta, parsePagination } from '../../utils/pagination';
import { sendSuccess } from '../../utils/response';
import { pushNotificationService } from '../notifications/push.service';
import { storageProvider, uploadMiddleware } from '../uploads/storage.service';

const createRequestSchema = z
  .object({
    se_id: z.number().int().positive(),
    ad_id: z.number().int().positive(),
    sr_id: z.number().int().positive().optional().nullable(),
    seq_description: z.string().trim().max(2000).optional().nullable(),
    seq_scheduled_date: z.string().regex(/^\d{4}-\d{2}-\d{2}$/).optional().nullable(),
    seq_time_from: z.string().regex(/^\d{2}:\d{2}(:\d{2})?$/).optional().nullable(),
    seq_time_to: z.string().regex(/^\d{2}:\d{2}(:\d{2})?$/).optional().nullable(),
    seq_budget_min: z.number().min(0).optional().nullable(),
    seq_budget_max: z.number().min(0).optional().nullable(),
  })
  .strict();

const createOfferSchema = z
  .object({
    seq_id: z.number().int().positive(),
    pr_price: z.number().min(0),
    pr_estimated: z.number().int().positive().optional().nullable(),
    pr_message: z.string().trim().max(1000).optional().nullable(),
    pr_expires_at: z.string().datetime().optional().nullable(),
  })
  .strict();

export function createRequestsRouter(
  db: DbClient = pool,
  redis: RedisStore = redisStore,
  txRunner: typeof withTransaction = withTransaction
): Router {
  const router = Router();

  // Customer creates service request (Flow A if sr_id provided, Flow B if open)
  router.post('/requests', authenticate, requireRole('customer'), validateBody(createRequestSchema), async (req, res, next) => {
    try {
      const d = req.body as z.infer<typeof createRequestSchema>;
      if (d.seq_budget_min != null && d.seq_budget_max != null && d.seq_budget_max < d.seq_budget_min) {
        return next(Errors.unprocessable('INVALID_BUDGET', 'seq_budget_max must be >= seq_budget_min'));
      }
      if (d.seq_time_from && d.seq_time_to && d.seq_time_to <= d.seq_time_from) {
        return next(Errors.unprocessable('INVALID_TIME_RANGE', 'seq_time_to must be after seq_time_from'));
      }

      const addrRes = await db.query(`SELECT u_id FROM addresses WHERE ad_id = $1`, [d.ad_id]);
      if (addrRes.rows.length === 0) return next(Errors.notFound('ADDRESS_NOT_FOUND', 'Address not found'));
      if (Number(addrRes.rows[0].u_id) !== req.user!.sub) return next(Errors.forbidden());

      const result = await txRunner(async (tx) => {
        const seqStatus = d.sr_id ? 'direct_pending' : 'open';
        const reqInsert = await tx.query(
          `INSERT INTO service_requests
             (u_id, se_id, ad_id, seq_description, seq_scheduled_date, seq_time_from, seq_time_to, seq_budget_min, seq_budget_max, seq_status)
           VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10)
           RETURNING *`,
          [
            req.user!.sub,
            d.se_id,
            d.ad_id,
            d.seq_description ?? null,
            d.seq_scheduled_date ?? null,
            d.seq_time_from ?? null,
            d.seq_time_to ?? null,
            d.seq_budget_min ?? null,
            d.seq_budget_max ?? null,
            seqStatus,
          ]
        );
        const createdReq = reqInsert.rows[0];
        let createdBooking: any = null;
        let providerUserId: number | null = null;

        if (d.sr_id) {
          const spRes = await tx.query<{ u_id: number; sr_verification_status: string }>(
            `SELECT u_id, sr_verification_status FROM service_provider WHERE sr_id = $1`,
            [d.sr_id]
          );
          if (spRes.rows.length === 0 || spRes.rows[0].sr_verification_status !== 'approved') {
            throw Errors.unprocessable('INVALID_PROVIDER', 'Selected provider is not verified');
          }
          providerUserId = Number(spRes.rows[0].u_id);

          const scheduledAt =
            d.seq_scheduled_date && d.seq_time_from ? `${d.seq_scheduled_date}T${d.seq_time_from}` : null;

          const boInsert = await tx.query(
            `INSERT INTO booking (seq_id, se_id, u_id, sr_id, ad_id, bo_scheduled_at, bo_status)
             VALUES ($1, $2, $3, $4, $5, $6, 'pending')
             RETURNING *`,
            [
              createdReq.seq_id,
              d.se_id,
              req.user!.sub,
              d.sr_id,
              d.ad_id,
              scheduledAt,
            ]
          );
          createdBooking = boInsert.rows[0];

          await tx.query(
            `INSERT INTO booking_status_history (bo_id, bosh_status, bosh_changed_by, bosh_reason)
             VALUES ($1, 'pending', $2, 'Direct booking created')`,
            [createdBooking.bo_id, req.user!.sub]
          );

          await tx.query(
            `INSERT INTO notification (u_id, not_type, not_title, not_body, not_data)
             VALUES ($1, 'new_booking_request', 'New Booking Request', 'You have a new direct booking request.', $2::jsonb)`,
            [providerUserId, JSON.stringify({ bo_id: createdBooking.bo_id, seq_id: createdReq.seq_id })]
          );
        }

        return { request: createdReq, booking: createdBooking, providerUserId };
      });

      // Emit realtime events only after commit
      if (d.sr_id && result.providerUserId) {
        realtimeEmitter.emitToProvider(d.sr_id, 'request:new', {
          seq_id: result.request.seq_id,
          bo_id: result.booking?.bo_id,
          se_id: d.se_id,
          seq_description: d.seq_description ?? null,
          seq_budget_min: d.seq_budget_min ?? null,
        });
        await pushNotificationService.sendToUser({
          userId: result.providerUserId,
          title: 'New Booking Request',
          body: 'You have a new direct booking request.',
          data: { bo_id: result.booking?.bo_id },
        });
      }

      sendSuccess(res, { request: result.request, booking: result.booking }, 'Request created', 201);
    } catch (err) {
      next(err);
    }
  });

  router.get('/requests', authenticate, requireRole('customer'), async (req, res, next) => {
    try {
      const { page, limit, offset } = parsePagination(req.query as Record<string, unknown>);
      const status = req.query.status ? String(req.query.status) : null;
      const { rows } = await db.query(
        `SELECT sr.*, s.se_name, a.ad_address_line, a.ad_area, a.ad_city
         FROM service_requests sr
         JOIN services s ON s.se_id = sr.se_id
         LEFT JOIN addresses a ON a.ad_id = sr.ad_id
         WHERE sr.u_id = $1 AND ($2::varchar IS NULL OR sr.seq_status = $2)
         ORDER BY sr.seq_created_at DESC
         LIMIT $3 OFFSET $4`,
        [req.user!.sub, status, limit, offset]
      );
      const countRes = await db.query<{ total: string }>(
        `SELECT COUNT(*)::text AS total FROM service_requests WHERE u_id = $1 AND ($2::varchar IS NULL OR seq_status = $2)`,
        [req.user!.sub, status]
      );
      sendSuccess(res, rows, 'Requests retrieved', 200, buildPaginationMeta(page, limit, Number(countRes.rows[0]?.total ?? 0)));
    } catch (err) {
      next(err);
    }
  });

  router.get('/requests/:seqId', authenticate, requireRole('customer'), async (req, res, next) => {
    try {
      const seqId = Number(req.params.seqId);
      const reqRes = await db.query(`SELECT * FROM service_requests WHERE seq_id = $1`, [seqId]);
      if (reqRes.rows.length === 0) return next(Errors.notFound('REQUEST_NOT_FOUND', 'Service request not found'));
      if (Number(reqRes.rows[0].u_id) !== req.user!.sub) return next(Errors.forbidden());

      const mediaRes = await db.query(`SELECT * FROM service_request_media WHERE seq_id = $1`, [seqId]);
      const offersRes = await db.query(
        `SELECT po.*, sp.sr_avg_rating, u.u_f_name, u.u_l_name
         FROM provider_offers po
         JOIN service_provider sp ON sp.sr_id = po.sr_id
         JOIN users u ON u.u_id = sp.u_id
         WHERE po.seq_id = $1
         ORDER BY po.pr_created_at DESC`,
        [seqId]
      );
      sendSuccess(res, { ...reqRes.rows[0], media: mediaRes.rows, offers: offersRes.rows });
    } catch (err) {
      next(err);
    }
  });

  router.post(
    '/requests/:seqId/media',
    authenticate,
    requireRole('customer'),
    uploadMiddleware.single('file'),
    async (req, res, next) => {
      try {
        const seqId = Number(req.params.seqId);
        const reqRes = await db.query(`SELECT u_id FROM service_requests WHERE seq_id = $1`, [seqId]);
        if (reqRes.rows.length === 0) return next(Errors.notFound('REQUEST_NOT_FOUND', 'Service request not found'));
        if (Number(reqRes.rows[0].u_id) !== req.user!.sub) return next(Errors.forbidden());
        if (!req.file) return next(Errors.badRequest('FILE_REQUIRED', 'Media file is required'));

        const saved = await storageProvider.save('requests', req.user!.sub, req.file.buffer, req.file.mimetype);
        const mediaType = req.file.mimetype.startsWith('video/') ? 'video' : 'image';
        const { rows } = await db.query(
          `INSERT INTO service_request_media (seq_id, sqm_media_type, sqm_media_url) VALUES ($1, $2, $3) RETURNING *`,
          [seqId, mediaType, saved.url]
        );
        sendSuccess(res, rows[0], 'Media attached', 201);
      } catch (err) {
        next(err);
      }
    }
  );

  // Provider: List Requests (Pending / Accepted / Completed)
  router.get('/provider/requests', authenticate, requireRole('provider'), async (req, res, next) => {
    try {
      const srId = req.user!.sr_id!;
      const tab = String(req.query.tab ?? 'pending');
      const { page, limit, offset } = parsePagination(req.query as Record<string, unknown>);

      if (tab === 'pending') {
        const declined = await redis.sMembers(`provider:declined:${srId}`);
        const [directRes, openRes] = await Promise.all([
          db.query(
            `SELECT b.bo_id, b.seq_id, b.se_id, b.bo_status,
                    COALESCE(sr.seq_budget_max, sr.seq_budget_min, s.se_base_price) AS bo_total_amount,
                    b.bo_scheduled_at, b.bo_created_at AS sort_at,
                    COALESCE(sr.seq_description, s.se_name) AS seq_description,
                    sr.seq_scheduled_date, sr.seq_time_from,
                    COALESCE(sr.seq_budget_min, s.se_base_price) AS seq_budget_min,
                    COALESCE(sr.seq_budget_max, s.se_base_price) AS seq_budget_max,
                    'pending' AS seq_status,
                    s.se_name, a.ad_city, a.ad_area, a.ad_address_line, u.u_f_name, u.u_l_name
             FROM booking b
             JOIN services s ON s.se_id = b.se_id
             JOIN addresses a ON a.ad_id = b.ad_id
             JOIN users u ON u.u_id = b.u_id
             LEFT JOIN service_requests sr ON sr.seq_id = b.seq_id
             WHERE b.sr_id = $1 AND b.bo_status = 'pending'
             ORDER BY b.bo_created_at DESC
             LIMIT $2 OFFSET $3`,
            [srId, limit, offset]
          ),
          db.query(
            `SELECT NULL::bigint AS bo_id, sr.seq_id, sr.se_id, 'open' AS bo_status,
                    sr.seq_budget_max AS bo_total_amount,
                    NULL::timestamptz AS bo_scheduled_at, sr.seq_created_at AS sort_at,
                    sr.seq_description, sr.seq_scheduled_date, sr.seq_time_from,
                    sr.seq_budget_min, sr.seq_budget_max, sr.seq_status,
                    s.se_name, a.ad_city, a.ad_area, a.ad_address_line, u.u_f_name, u.u_l_name
             FROM service_requests sr
             JOIN services s ON s.se_id = sr.se_id
             JOIN addresses a ON a.ad_id = sr.ad_id
             JOIN users u ON u.u_id = sr.u_id
             WHERE sr.seq_status = 'open'
               AND NOT (sr.seq_id::text = ANY($1::text[]))
             ORDER BY sr.seq_created_at DESC
             LIMIT $2 OFFSET $3`,
            [declined, limit, offset]
          ),
        ]);
        const rows = [...directRes.rows, ...openRes.rows].sort(
          (a, b) => new Date(b.sort_at).getTime() - new Date(a.sort_at).getTime()
        );
        sendSuccess(res, rows, 'Pending requests retrieved', 200, buildPaginationMeta(page, limit, rows.length));
        return;
      }

      const statusFilter = tab === 'completed' ? ['completed'] : ['accepted', 'en_route', 'arrived', 'in_progress'];
      const { rows } = await db.query(
        `SELECT b.*, s.se_name, a.ad_city, a.ad_area, a.ad_address_line, u.u_f_name, u.u_l_name, u.u_phone
         FROM booking b
         JOIN services s ON s.se_id = b.se_id
         JOIN addresses a ON a.ad_id = b.ad_id
         JOIN users u ON u.u_id = b.u_id
         WHERE b.sr_id = $1 AND b.bo_status = ANY($2::varchar[])
         ORDER BY b.bo_created_at DESC
         LIMIT $3 OFFSET $4`,
        [srId, statusFilter, limit, offset]
      );
      sendSuccess(res, rows, 'Provider bookings retrieved', 200, buildPaginationMeta(page, limit, rows.length));
    } catch (err) {
      next(err);
    }
  });

  router.get('/provider/requests/:seqId', authenticate, requireRole('provider'), async (req, res, next) => {
    try {
      const seqId = Number(req.params.seqId);
      const { rows } = await db.query(
        `SELECT sr.seq_id, sr.se_id, sr.seq_description, sr.seq_scheduled_date, sr.seq_time_from, sr.seq_time_to,
                sr.seq_budget_min, sr.seq_budget_max, sr.seq_status, sr.seq_created_at,
                s.se_name, a.ad_city, a.ad_area, u.u_f_name, u.u_l_name
         FROM service_requests sr
         JOIN services s ON s.se_id = sr.se_id
         JOIN addresses a ON a.ad_id = sr.ad_id
         JOIN users u ON u.u_id = sr.u_id
         WHERE sr.seq_id = $1`,
        [seqId]
      );
      if (rows.length === 0) return next(Errors.notFound('REQUEST_NOT_FOUND', 'Service request not found'));
      const media = await db.query(`SELECT * FROM service_request_media WHERE seq_id = $1`, [seqId]);
      // Client phone & exact street address intentionally omitted while open
      sendSuccess(res, { ...rows[0], media: media.rows, contact_locked: rows[0].seq_status === 'open' });
    } catch (err) {
      next(err);
    }
  });

  // Flow C: Direct Provider Acceptance with row-level lock
  router.post('/provider/requests/:seqId/accept', authenticate, requireRole('provider'), async (req, res, next) => {
    try {
      const seqId = Number(req.params.seqId);
      const srId = req.user!.sr_id!;

      const result = await txRunner(async (tx) => {
        const spRes = await tx.query<{ sr_verification_status: string }>(
          `SELECT sr_verification_status FROM service_provider WHERE sr_id = $1`,
          [srId]
        );
        if (spRes.rows.length === 0 || spRes.rows[0].sr_verification_status !== 'approved') {
          throw Errors.forbidden('PROVIDER_NOT_VERIFIED', 'Identity verification must be approved to accept jobs');
        }

        const reqRes = await tx.query(
          `SELECT seq_id, u_id, se_id, ad_id, seq_status, seq_scheduled_date, seq_time_from
           FROM service_requests WHERE seq_id = $1 FOR UPDATE`,
          [seqId]
        );
        if (reqRes.rows.length === 0) {
          throw Errors.notFound('REQUEST_NOT_FOUND', 'Service request not found');
        }
        const sr = reqRes.rows[0];
        if (sr.seq_status !== 'open') {
          throw Errors.conflict('REQUEST_ALREADY_TAKEN', 'This service request has already been accepted or closed');
        }

        const existingBooking = await tx.query(`SELECT bo_id FROM booking WHERE seq_id = $1`, [seqId]);
        if (existingBooking.rows.length > 0) {
          throw Errors.conflict('REQUEST_ALREADY_TAKEN', 'A booking already exists for this request');
        }

        await tx.query(`UPDATE service_requests SET seq_status = 'accepted', seq_updated_at = NOW() WHERE seq_id = $1`, [seqId]);
        await tx.query(`UPDATE provider_offers SET pr_status = 'rejected' WHERE seq_id = $1 AND pr_status = 'pending'`, [seqId]);

        const scheduledAt =
          sr.seq_scheduled_date && sr.seq_time_from ? `${sr.seq_scheduled_date}T${sr.seq_time_from}` : null;

        const boRes = await tx.query(
          `INSERT INTO booking (seq_id, se_id, u_id, sr_id, ad_id, bo_scheduled_at, bo_agreed_at, bo_status)
           VALUES ($1, $2, $3, $4, $5, $6, NOW(), 'accepted')
           RETURNING *`,
          [seqId, sr.se_id, sr.u_id, srId, sr.ad_id, scheduledAt]
        );
        const booking = boRes.rows[0];

        await tx.query(
          `INSERT INTO booking_status_history (bo_id, bosh_status, bosh_changed_by, bosh_reason)
           VALUES ($1, 'accepted', $2, 'Provider accepted open request')`,
          [booking.bo_id, req.user!.sub]
        );

        const convRes = await tx.query<{ conv_id: number }>(
          `INSERT INTO conversations (bo_id) VALUES ($1) RETURNING conv_id`,
          [booking.bo_id]
        );
        const convId = Number(convRes.rows[0].conv_id);
        await tx.query(`INSERT INTO conversation_participants (conv_id, u_id) VALUES ($1, $2), ($1, $3)`, [
          convId,
          sr.u_id,
          req.user!.sub,
        ]);

        const notifRes = await tx.query(
          `INSERT INTO notification (u_id, not_type, not_title, not_body, not_data)
           VALUES ($1, 'booking_accepted', 'Booking Confirmed', 'A craftsman has accepted your request.', $2::jsonb)
           RETURNING *`,
          [sr.u_id, JSON.stringify({ bo_id: booking.bo_id, seq_id: seqId })]
        );

        return { booking, conv_id: convId, customer_u_id: Number(sr.u_id), notification: notifRes.rows[0] };
      });

      // Post-commit realtime & push
      realtimeEmitter.emitToUser(result.customer_u_id, 'booking:status_changed', {
        bo_id: result.booking.bo_id,
        bo_status: 'accepted',
        changed_by: req.user!.sub,
        timestamp: new Date().toISOString(),
      });
      realtimeEmitter.emitToUser(result.customer_u_id, 'notification:new', result.notification);
      await pushNotificationService.sendToUser({
        userId: result.customer_u_id,
        title: 'Booking Confirmed',
        body: 'A craftsman has accepted your request.',
        data: { bo_id: result.booking.bo_id },
      });

      sendSuccess(res, { booking: result.booking, conv_id: result.conv_id }, 'Request accepted', 201);
    } catch (err) {
      next(err);
    }
  });

  router.post('/provider/requests/:seqId/decline', authenticate, requireRole('provider'), async (req, res, next) => {
    try {
      const seqId = Number(req.params.seqId);
      const srId = req.user!.sr_id!;
      await redis.sAdd(`provider:declined:${srId}`, String(seqId));
      await redis.expire(`provider:declined:${srId}`, 7 * 24 * 3600);
      sendSuccess(res, { declined: true }, 'Request declined');
    } catch (err) {
      next(err);
    }
  });

  // Flow B: Provider submits offer; Customer accepts offer
  router.post('/provider/offers', authenticate, requireRole('provider'), validateBody(createOfferSchema), async (req, res, next) => {
    try {
      const srId = req.user!.sr_id!;
      const d = req.body as z.infer<typeof createOfferSchema>;

      const reqRes = await db.query(`SELECT seq_status FROM service_requests WHERE seq_id = $1`, [d.seq_id]);
      if (reqRes.rows.length === 0) return next(Errors.notFound('REQUEST_NOT_FOUND', 'Service request not found'));
      if (reqRes.rows[0].seq_status !== 'open') {
        return next(Errors.conflict('REQUEST_NOT_OPEN', 'Cannot submit offer for a closed request'));
      }

      const dup = await db.query(
        `SELECT pr_id FROM provider_offers WHERE seq_id = $1 AND sr_id = $2 AND pr_status = 'pending'`,
        [d.seq_id, srId]
      );
      if (dup.rows.length > 0) return next(Errors.conflict('OFFER_ALREADY_EXISTS', 'You already have a pending offer'));

      const { rows } = await db.query(
        `INSERT INTO provider_offers (seq_id, sr_id, pr_price, pr_estimated, pr_message, pr_expires_at)
         VALUES ($1, $2, $3, $4, $5, $6) RETURNING *`,
        [d.seq_id, srId, d.pr_price, d.pr_estimated ?? null, d.pr_message ?? null, d.pr_expires_at ?? null]
      );
      sendSuccess(res, rows[0], 'Offer submitted', 201);
    } catch (err) {
      next(err);
    }
  });

  router.post('/offers/:prId/accept', authenticate, requireRole('customer'), async (req, res, next) => {
    try {
      const prId = Number(req.params.prId);
      const result = await txRunner(async (tx) => {
        const offerRes = await tx.query(`SELECT * FROM provider_offers WHERE pr_id = $1 FOR UPDATE`, [prId]);
        if (offerRes.rows.length === 0) throw Errors.notFound('OFFER_NOT_FOUND', 'Offer not found');
        const offer = offerRes.rows[0];
        if (offer.pr_status !== 'pending') throw Errors.conflict('OFFER_NOT_PENDING', 'Offer is no longer pending');
        if (offer.pr_expires_at && new Date(offer.pr_expires_at) < new Date()) {
          throw Errors.conflict('OFFER_EXPIRED', 'Offer has expired');
        }

        const reqRes = await tx.query(`SELECT * FROM service_requests WHERE seq_id = $1 FOR UPDATE`, [offer.seq_id]);
        const sr = reqRes.rows[0];
        if (Number(sr.u_id) !== req.user!.sub) throw Errors.forbidden();
        if (sr.seq_status !== 'open') throw Errors.conflict('REQUEST_ALREADY_TAKEN', 'Request already accepted');

        await tx.query(`UPDATE service_requests SET seq_status = 'accepted', seq_updated_at = NOW() WHERE seq_id = $1`, [sr.seq_id]);
        await tx.query(`UPDATE provider_offers SET pr_status = 'accepted' WHERE pr_id = $1`, [prId]);
        await tx.query(`UPDATE provider_offers SET pr_status = 'rejected' WHERE seq_id = $1 AND pr_id <> $2 AND pr_status = 'pending'`, [
          sr.seq_id,
          prId,
        ]);

        const boRes = await tx.query(
          `INSERT INTO booking (seq_id, pr_id, se_id, u_id, sr_id, ad_id, bo_agreed_at, bo_status)
           VALUES ($1, $2, $3, $4, $5, $6, NOW(), 'accepted') RETURNING *`,
          [sr.seq_id, prId, sr.se_id, sr.u_id, offer.sr_id, sr.ad_id]
        );
        const booking = boRes.rows[0];

        await tx.query(
          `INSERT INTO booking_status_history (bo_id, bosh_status, bosh_changed_by, bosh_reason)
           VALUES ($1, 'accepted', $2, 'Customer accepted provider offer')`,
          [booking.bo_id, req.user!.sub]
        );

        const spUser = await tx.query<{ u_id: number }>(`SELECT u_id FROM service_provider WHERE sr_id = $1`, [offer.sr_id]);
        const providerUserId = Number(spUser.rows[0].u_id);

        const convRes = await tx.query<{ conv_id: number }>(`INSERT INTO conversations (bo_id) VALUES ($1) RETURNING conv_id`, [
          booking.bo_id,
        ]);
        const convId = Number(convRes.rows[0].conv_id);
        await tx.query(`INSERT INTO conversation_participants (conv_id, u_id) VALUES ($1, $2), ($1, $3)`, [
          convId,
          sr.u_id,
          providerUserId,
        ]);

        return { booking, conv_id: convId, provider_sr_id: Number(offer.sr_id) };
      });

      realtimeEmitter.emitToProvider(result.provider_sr_id, 'booking:status_changed', {
        bo_id: result.booking.bo_id,
        bo_status: 'accepted',
        changed_by: req.user!.sub,
        timestamp: new Date().toISOString(),
      });

      sendSuccess(res, { booking: result.booking, conv_id: result.conv_id }, 'Offer accepted', 201);
    } catch (err) {
      next(err);
    }
  });

  return router;
}
