import { Router } from 'express';
import { v4 as uuidv4 } from 'uuid';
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
import { paymentGateway } from './payment.gateway';

const ALLOWED_TRANSITIONS: Record<string, string[]> = {
  pending: ['accepted', 'cancelled'],
  accepted: ['en_route', 'arrived', 'completed', 'cancelled'],
  en_route: ['arrived', 'completed'],
  arrived: ['in_progress', 'completed'],
  in_progress: ['completed'],
};

const statusSchema = z
  .object({
    status: z.enum(['accepted', 'en_route', 'arrived', 'in_progress', 'completed', 'cancelled']),
    reason: z.string().trim().max(500).optional().nullable(),
  })
  .strict();

const cancelSchema = z
  .object({
    can_reason: z.string().trim().min(2).max(150),
    can_description: z.string().trim().max(1000).optional().nullable(),
  })
  .strict();

const paySchema = z
  .object({
    pay_payment_method: z.enum(['cash', 'card']),
  })
  .strict();

const reviewSchema = z
  .object({
    rev_rating: z.number().int().min(1).max(5),
    rev_comment: z.string().trim().max(2000).optional().nullable(),
  })
  .strict();

export function createBookingsRouter(
  db: DbClient = pool,
  redis: RedisStore = redisStore,
  txRunner: typeof withTransaction = withTransaction
): Router {
  const router = Router();

  router.get('/bookings', authenticate, async (req, res, next) => {
    try {
      const { page, limit, offset } = parsePagination(req.query as Record<string, unknown>);
      const statusGroup = req.query.status_group ? String(req.query.status_group) : null;
      const isProvider = req.user!.role === 'provider';
      const ownerCol = isProvider ? 'b.sr_id' : 'b.u_id';
      const ownerVal = isProvider ? req.user!.sr_id! : req.user!.sub;

      let statusList: string[] | null = null;
      if (statusGroup === 'upcoming') statusList = ['pending', 'accepted', 'en_route', 'arrived', 'in_progress'];
      if (statusGroup === 'completed') statusList = ['completed', 'cancelled'];

      const { rows } = await db.query(
        `SELECT b.*, s.se_name,
                a.ad_address_line, a.ad_area, a.ad_city,
                sr.seq_description,
                rev.rev_rating,
                p.pay_amount, p.pay_payment_method, p.pay_payment_status,
                u.u_f_name AS customer_f_name, u.u_l_name AS customer_l_name,
                spu.u_f_name AS provider_f_name, spu.u_l_name AS provider_l_name
         FROM booking b
         JOIN services s ON s.se_id = b.se_id
         JOIN users u ON u.u_id = b.u_id
         JOIN service_provider sp ON sp.sr_id = b.sr_id
         JOIN users spu ON spu.u_id = sp.u_id
         LEFT JOIN addresses a ON a.ad_id = b.ad_id
         LEFT JOIN service_requests sr ON sr.seq_id = b.seq_id
         LEFT JOIN reviews rev ON rev.bo_id = b.bo_id
         LEFT JOIN LATERAL (
           SELECT pay_amount, pay_payment_method, pay_payment_status
           FROM payment
           WHERE bo_id = b.bo_id
           ORDER BY pay_created_at DESC
           LIMIT 1
         ) p ON TRUE
         WHERE ${ownerCol} = $1
           AND ($2::varchar[] IS NULL OR b.bo_status = ANY($2::varchar[]))
         ORDER BY b.bo_created_at DESC
         LIMIT $3 OFFSET $4`,
        [ownerVal, statusList, limit, offset]
      );
      sendSuccess(res, rows, 'Bookings retrieved', 200, buildPaginationMeta(page, limit, rows.length));
    } catch (err) {
      next(err);
    }
  });

  router.get('/bookings/:boId', authenticate, async (req, res, next) => {
    try {
      const boId = Number(req.params.boId);
      const { rows } = await db.query(`SELECT * FROM booking WHERE bo_id = $1`, [boId]);
      if (rows.length === 0) return next(Errors.notFound('BOOKING_NOT_FOUND', 'Booking not found'));
      const b = rows[0];
      if (req.user!.role !== 'admin' && Number(b.u_id) !== req.user!.sub && Number(b.sr_id) !== req.user!.sr_id) {
        return next(Errors.forbidden());
      }
      const history = await db.query(`SELECT * FROM booking_status_history WHERE bo_id = $1 ORDER BY bosh_created_at ASC`, [boId]);
      const payment = await db.query(`SELECT * FROM payment WHERE bo_id = $1 ORDER BY pay_created_at DESC`, [boId]);
      sendSuccess(res, { ...b, history: history.rows, payments: payment.rows });
    } catch (err) {
      next(err);
    }
  });

  router.patch('/bookings/:boId/status', authenticate, requireRole('provider'), validateBody(statusSchema), async (req, res, next) => {
    try {
      const boId = Number(req.params.boId);
      const { status, reason } = req.body as z.infer<typeof statusSchema>;

      const updated = await txRunner(async (tx) => {
        const boRes = await tx.query(`SELECT * FROM booking WHERE bo_id = $1 FOR UPDATE`, [boId]);
        if (boRes.rows.length === 0) throw Errors.notFound('BOOKING_NOT_FOUND', 'Booking not found');
        const b = boRes.rows[0];
        if (Number(b.sr_id) !== req.user!.sr_id) throw Errors.forbidden();

        const allowed = ALLOWED_TRANSITIONS[b.bo_status] ?? [];
        if (!allowed.includes(status)) {
          throw Errors.unprocessable('INVALID_STATUS_TRANSITION', `Cannot transition from ${b.bo_status} to ${status}`);
        }

        const upRes = await tx.query(
          `UPDATE booking
           SET bo_status = $1::varchar,
               bo_agreed_at = CASE WHEN $1::text = 'accepted' AND bo_agreed_at IS NULL THEN NOW() ELSE bo_agreed_at END,
               bo_updated_at = NOW()
           WHERE bo_id = $2
           RETURNING *`,
          [status, boId]
        );
        if (status === 'accepted') {
          await tx.query(`UPDATE service_requests SET seq_status = 'accepted', seq_updated_at = NOW() WHERE seq_id = $1`, [
            b.seq_id,
          ]);
        }
        if (status === 'completed') {
          await tx.query(`UPDATE service_requests SET seq_status = 'completed', seq_updated_at = NOW() WHERE seq_id = $1`, [
            b.seq_id,
          ]);
          await tx.query(
            `UPDATE service_provider SET sr_total_com_jobs = sr_total_com_jobs + 1, sr_updated_at = NOW() WHERE sr_id = $1`,
            [b.sr_id]
          );
        }
        await tx.query(
          `INSERT INTO booking_status_history (bo_id, bosh_status, bosh_changed_by, bosh_reason)
           VALUES ($1, $2, $3, $4)`,
          [boId, status, req.user!.sub, reason ?? null]
        );

        const notifRes = await tx.query(
          `INSERT INTO notification (u_id, not_type, not_title, not_body, not_data)
           VALUES ($1, $2, 'Booking Status Updated', $3, $4::jsonb)
           RETURNING *`,
          [b.u_id, `booking_${status}`, `Your booking is now ${status}.`, JSON.stringify({ bo_id: boId, bo_status: status })]
        );
        return { booking: upRes.rows[0], customer_u_id: Number(b.u_id), notification: notifRes.rows[0] };
      });

      realtimeEmitter.emitToUser(updated.customer_u_id, 'booking:status_changed', {
        bo_id: boId,
        bo_status: status,
        changed_by: req.user!.sub,
        timestamp: new Date().toISOString(),
      });
      realtimeEmitter.emitToUser(updated.customer_u_id, 'notification:new', updated.notification);
      await pushNotificationService.sendToUser({
        userId: updated.customer_u_id,
        title: 'Booking Status Updated',
        body: `Your booking is now ${status}.`,
        data: { bo_id: boId, bo_status: status },
      });

      sendSuccess(res, updated.booking, 'Booking status updated');
    } catch (err) {
      next(err);
    }
  });

  router.post(
    '/bookings/:boId/complete',
    authenticate,
    requireRole('provider'),
    uploadMiddleware.fields([
      { name: 'proof_photo', maxCount: 1 },
      { name: 'receipt_photo', maxCount: 1 },
    ]),
    async (req, res, next) => {
      try {
        const boId = Number(req.params.boId);
        const files = req.files as Record<string, Express.Multer.File[]> | undefined;
        const proofFile = files?.proof_photo?.[0];
        if (!proofFile) {
          return next(Errors.unprocessable('PROOF_REQUIRED', 'proof_photo is required to complete the job'));
        }

        const extraAmount = Math.max(0, Number(req.body?.extra_amount ?? 0) || 0);
        const paymentMethod = req.body?.payment_method === 'card' ? 'card' : 'cash';

        const savedProof = await storageProvider.save(`bookings/${boId}`, 'proof', proofFile.buffer, proofFile.mimetype);
        const receiptFile = files?.receipt_photo?.[0];
        if (receiptFile) {
          await storageProvider.save(`bookings/${boId}`, 'receipts', receiptFile.buffer, receiptFile.mimetype);
        }

        const result = await txRunner(async (tx) => {
          const boRes = await tx.query(`SELECT * FROM booking WHERE bo_id = $1 FOR UPDATE`, [boId]);
          if (boRes.rows.length === 0) throw Errors.notFound('BOOKING_NOT_FOUND', 'Booking not found');
          const b = boRes.rows[0];
          if (Number(b.sr_id) !== req.user!.sr_id) throw Errors.forbidden();
          if (b.bo_status !== 'in_progress') {
            throw Errors.unprocessable('INVALID_STATUS_TRANSITION', `Booking must be in_progress to complete (current: ${b.bo_status})`);
          }

          const paidCheck = await tx.query(
            `SELECT pay_id FROM payment WHERE bo_id = $1 AND pay_payment_status = 'paid'`,
            [boId]
          );
          if (paidCheck.rows.length > 0) {
            throw Errors.conflict('ALREADY_PAID', 'A completed payment already exists for this booking');
          }

          const priceRes = await tx.query<{ base_price: string }>(
            `SELECT COALESCE(po.pr_price, sr.seq_budget_min, s.se_base_price, 0)::text AS base_price
             FROM booking b
             JOIN services s ON s.se_id = b.se_id
             JOIN service_requests sr ON sr.seq_id = b.seq_id
             LEFT JOIN provider_offers po ON po.pr_id = b.pr_id
             WHERE b.bo_id = $1`,
            [boId]
          );
          const basePrice = Number(priceRes.rows[0]?.base_price ?? 0);
          const totalAmount = Number((basePrice + extraAmount).toFixed(2));

          const upBooking = await tx.query(
            `UPDATE booking SET bo_status = 'completed', bo_updated_at = NOW() WHERE bo_id = $1 RETURNING *`,
            [boId]
          );
          await tx.query(`UPDATE service_requests SET seq_status = 'completed', seq_updated_at = NOW() WHERE seq_id = $1`, [
            b.seq_id,
          ]);
          await tx.query(
            `INSERT INTO booking_status_history (bo_id, bosh_status, bosh_changed_by, bosh_reason)
             VALUES ($1, 'completed', $2, 'Job completed with proof of work')`,
            [boId, req.user!.sub]
          );
          await tx.query(
            `UPDATE service_provider SET sr_total_com_jobs = sr_total_com_jobs + 1, sr_updated_at = NOW() WHERE sr_id = $1`,
            [b.sr_id]
          );

          const payStatus = paymentMethod === 'cash' ? 'paid' : 'pending';
          const payRes = await tx.query(
            `INSERT INTO payment (bo_id, u_id, pay_amount, pay_currency, pay_payment_method, pay_payment_status, pay_transaction_reference, pay_paid_at)
             VALUES ($1, $2, $3, 'EGP', $4, $5, $6, CASE WHEN $5 = 'paid' THEN NOW() ELSE NULL END)
             RETURNING *`,
            [boId, b.u_id, totalAmount, paymentMethod, payStatus, `HIRAFY-${boId}-${uuidv4()}`]
          );

          return {
            booking: upBooking.rows[0],
            payment: payRes.rows[0],
            basePrice,
            extraAmount,
            totalAmount,
            customer_u_id: Number(b.u_id),
          };
        });

        await redis.set(`booking:proof:${boId}`, savedProof.fileKey);
        realtimeEmitter.emitToUser(result.customer_u_id, 'booking:status_changed', {
          bo_id: boId,
          bo_status: 'completed',
          changed_by: req.user!.sub,
          timestamp: new Date().toISOString(),
        });

        sendSuccess(res, {
          booking: result.booking,
          invoice: {
            bo_id: boId,
            base_price: result.basePrice,
            extra_amount: result.extraAmount,
            total_amount: result.totalAmount,
            currency: 'EGP',
            payment_method: result.payment.pay_payment_method,
            payment_status: result.payment.pay_payment_status,
            proof_url: savedProof.url,
          },
        });
      } catch (err) {
        next(err);
      }
    }
  );

  router.get('/bookings/:boId/invoice', authenticate, async (req, res, next) => {
    try {
      const boId = Number(req.params.boId);
      const { rows } = await db.query(
        `SELECT b.*, s.se_name, p.pay_amount, p.pay_currency, p.pay_payment_method, p.pay_payment_status, p.pay_paid_at
         FROM booking b
         JOIN services s ON s.se_id = b.se_id
         LEFT JOIN payment p ON p.bo_id = b.bo_id
         WHERE b.bo_id = $1
         ORDER BY p.pay_created_at DESC
         LIMIT 1`,
        [boId]
      );
      if (rows.length === 0) return next(Errors.notFound('BOOKING_NOT_FOUND', 'Booking not found'));
      const r = rows[0];
      if (req.user!.role !== 'admin' && Number(r.u_id) !== req.user!.sub && Number(r.sr_id) !== req.user!.sr_id) {
        return next(Errors.forbidden());
      }
      const proofKey = await redis.get(`booking:proof:${boId}`);
      sendSuccess(res, { ...r, proof_url: proofKey ? `/api/v1/files/${proofKey}` : null });
    } catch (err) {
      next(err);
    }
  });

  router.post('/bookings/:boId/cancel', authenticate, validateBody(cancelSchema), async (req, res, next) => {
    try {
      const boId = Number(req.params.boId);
      const d = req.body as z.infer<typeof cancelSchema>;
      const result = await txRunner(async (tx) => {
        const boRes = await tx.query(`SELECT * FROM booking WHERE bo_id = $1 FOR UPDATE`, [boId]);
        if (boRes.rows.length === 0) throw Errors.notFound('BOOKING_NOT_FOUND', 'Booking not found');
        const b = boRes.rows[0];
        if (Number(b.u_id) !== req.user!.sub && Number(b.sr_id) !== req.user!.sr_id) throw Errors.forbidden();
        if (['completed', 'cancelled', 'in_progress'].includes(b.bo_status)) {
          throw Errors.unprocessable('CANNOT_CANCEL', `Cannot cancel booking in ${b.bo_status} state`);
        }

        const up = await tx.query(`UPDATE booking SET bo_status = 'cancelled', bo_updated_at = NOW() WHERE bo_id = $1 RETURNING *`, [
          boId,
        ]);
        await tx.query(`UPDATE service_requests SET seq_status = 'cancelled', seq_updated_at = NOW() WHERE seq_id = $1`, [
          b.seq_id,
        ]);
        await tx.query(
          `INSERT INTO cancellations (bo_id, can_canceled_by, can_reason, can_description) VALUES ($1, $2, $3, $4)`,
          [boId, req.user!.sub, d.can_reason, d.can_description ?? null]
        );
        await tx.query(
          `INSERT INTO booking_status_history (bo_id, bosh_status, bosh_changed_by, bosh_reason) VALUES ($1, 'cancelled', $2, $3)`,
          [boId, req.user!.sub, d.can_reason]
        );
        return up.rows[0];
      });
      sendSuccess(res, result, 'Booking cancelled');
    } catch (err) {
      next(err);
    }
  });

  router.post('/bookings/:boId/pay', authenticate, requireRole('customer'), validateBody(paySchema), async (req, res, next) => {
    try {
      const boId = Number(req.params.boId);
      const { pay_payment_method } = req.body as z.infer<typeof paySchema>;
      const idempKey = req.headers['idempotency-key'] as string | undefined;

      if (idempKey) {
        const cached = await redis.get(`payment:idempotency:${idempKey}`);
        if (cached) {
          sendSuccess(res, JSON.parse(cached), 'Payment retrieved (idempotent)');
          return;
        }
      }

      const boRes = await db.query(`SELECT * FROM booking WHERE bo_id = $1`, [boId]);
      if (boRes.rows.length === 0) return next(Errors.notFound('BOOKING_NOT_FOUND', 'Booking not found'));
      const b = boRes.rows[0];
      if (Number(b.u_id) !== req.user!.sub) return next(Errors.forbidden());

      const paidCheck = await db.query(`SELECT pay_id FROM payment WHERE bo_id = $1 AND pay_payment_status = 'paid'`, [boId]);
      if (paidCheck.rows.length > 0) {
        return next(Errors.conflict('ALREADY_PAID', 'This booking is already paid'));
      }

      const priceRes = await db.query<{ amount: string }>(
        `SELECT COALESCE(po.pr_price, sr.seq_budget_min, s.se_base_price, 0)::text AS amount
         FROM booking b
         JOIN services s ON s.se_id = b.se_id
         JOIN service_requests sr ON sr.seq_id = b.seq_id
         LEFT JOIN provider_offers po ON po.pr_id = b.pr_id
         WHERE b.bo_id = $1`,
        [boId]
      );
      const amount = Number(priceRes.rows[0]?.amount ?? 0);

      const txRef = `HIRAFY-${boId}-${uuidv4()}`;
      const payRes = await db.query(
        `INSERT INTO payment (bo_id, u_id, pay_amount, pay_currency, pay_payment_method, pay_payment_status, pay_transaction_reference)
         VALUES ($1, $2, $3, 'EGP', $4, $5, $6)
         RETURNING *`,
        [boId, req.user!.sub, amount, pay_payment_method, pay_payment_method === 'cash' ? 'paid' : 'pending', txRef]
      );

      let checkoutUrl: string | null = null;
      if (pay_payment_method === 'card') {
        const gw = await paymentGateway.initiateCardPayment({
          bookingId: boId,
          amount: Number(payRes.rows[0].pay_amount),
          currency: 'EGP',
          transactionReference: txRef,
        });
        checkoutUrl = gw.checkoutUrl;
      }

      const payload = { ...payRes.rows[0], checkout_url: checkoutUrl };
      if (idempKey) {
        await redis.set(`payment:idempotency:${idempKey}`, JSON.stringify(payload), 24 * 3600);
      }
      sendSuccess(res, payload, 'Payment initiated');
    } catch (err) {
      next(err);
    }
  });

  router.post('/payments/webhook', async (req, res, next) => {
    try {
      const signature = req.headers['x-hirafy-signature'] as string | undefined;
      const rawBody = JSON.stringify(req.body ?? {});
      if (!paymentGateway.verifyWebhookSignature(rawBody, signature)) {
        return next(Errors.unauthorized('INVALID_WEBHOOK_SIGNATURE', 'Invalid payment webhook signature'));
      }
      const { transaction_reference, status } = req.body as { transaction_reference?: string; status?: 'paid' | 'failed' };
      if (!transaction_reference || !status || !['paid', 'failed'].includes(status)) {
        return next(Errors.badRequest('INVALID_WEBHOOK_PAYLOAD', 'Missing transaction_reference or status'));
      }

      await txRunner(async (tx) => {
        const { rows } = await tx.query(`SELECT * FROM payment WHERE pay_transaction_reference = $1 FOR UPDATE`, [
          transaction_reference,
        ]);
        if (rows.length === 0) throw Errors.notFound('PAYMENT_NOT_FOUND', 'Payment not found');
        if (rows[0].pay_payment_status === 'paid') return; // idempotent
        await tx.query(
          `UPDATE payment
           SET pay_payment_status = $1,
               pay_paid_at = CASE WHEN $1 = 'paid' THEN NOW() ELSE pay_paid_at END
           WHERE pay_id = $2`,
          [status, rows[0].pay_id]
        );
      });

      sendSuccess(res, { received: true }, 'Webhook processed');
    } catch (err) {
      next(err);
    }
  });

  router.post('/bookings/:boId/review', authenticate, requireRole('customer'), validateBody(reviewSchema), async (req, res, next) => {
    try {
      const boId = Number(req.params.boId);
      const { rev_rating, rev_comment } = req.body as z.infer<typeof reviewSchema>;

      const review = await txRunner(async (tx) => {
        const boRes = await tx.query(`SELECT * FROM booking WHERE bo_id = $1`, [boId]);
        if (boRes.rows.length === 0) throw Errors.notFound('BOOKING_NOT_FOUND', 'Booking not found');
        const b = boRes.rows[0];
        if (Number(b.u_id) !== req.user!.sub) throw Errors.forbidden();
        if (b.bo_status !== 'completed') {
          throw Errors.unprocessable('BOOKING_NOT_COMPLETED', 'Only completed bookings can be reviewed');
        }

        const existing = await tx.query(`SELECT rev_id FROM reviews WHERE bo_id = $1`, [boId]);
        if (existing.rows.length > 0) throw Errors.conflict('ALREADY_REVIEWED', 'Booking already reviewed');

        const revRes = await tx.query(
          `INSERT INTO reviews (bo_id, u_id, sr_id, rev_rating, rev_comment)
           VALUES ($1, $2, $3, $4, $5) RETURNING *`,
          [boId, req.user!.sub, b.sr_id, rev_rating, rev_comment ?? null]
        );
        await tx.query(
          `UPDATE service_provider
           SET sr_avg_rating = COALESCE((SELECT ROUND(AVG(rev_rating)::numeric, 2) FROM reviews WHERE sr_id = $1), 0.00),
               sr_updated_at = NOW()
           WHERE sr_id = $1`,
          [b.sr_id]
        );
        return revRes.rows[0];
      });

      sendSuccess(res, review, 'Review submitted', 201);
    } catch (err) {
      next(err);
    }
  });

  router.post('/bookings/:boId/call-session', authenticate, async (req, res, next) => {
    try {
      const boId = Number(req.params.boId);
      const { rows } = await db.query(`SELECT u_id, sr_id, bo_status FROM booking WHERE bo_id = $1`, [boId]);
      if (rows.length === 0) return next(Errors.notFound('BOOKING_NOT_FOUND', 'Booking not found'));
      const b = rows[0];
      if (Number(b.u_id) !== req.user!.sub && Number(b.sr_id) !== req.user!.sr_id) {
        return next(Errors.forbidden());
      }
      sendSuccess(res, {
        bo_id: boId,
        signaling_channel: `booking:${boId}`,
        ice_servers: [{ urls: 'stun:stun.l.google.com:19302' }],
      });
    } catch (err) {
      next(err);
    }
  });

  return router;
}
