import { Router } from 'express';
import { z } from 'zod';
import { DbClient, pool, withTransaction } from '../../config/database';
import { authenticate } from '../../middleware/auth.middleware';
import { validateBody } from '../../middleware/validate.middleware';
import { Errors } from '../../utils/errors';
import { buildPaginationMeta, parsePagination } from '../../utils/pagination';
import { sendSuccess } from '../../utils/response';
import { ChatService } from './chat.service';

const createConvSchema = z
  .object({
    bo_id: z.number().int().positive(),
  })
  .strict();

const sendMessageSchema = z
  .object({
    mes_message: z.string().trim().max(4000).optional().nullable(),
    mes_message_type: z.enum(['text', 'image', 'file']).default('text'),
    mes_media_url: z.string().trim().max(1000).optional().nullable(),
    client_temp_id: z.string().trim().max(100).optional(),
  })
  .strict();

const markReadSchema = z
  .object({
    up_to_mes_id: z.number().int().positive(),
  })
  .strict();

export function createChatRouter(
  chatService: ChatService,
  db: DbClient = pool,
  txRunner: typeof withTransaction = withTransaction
): Router {
  const router = Router();
  router.use(authenticate);

  router.get('/conversations', async (req, res, next) => {
    try {
      const { page, limit, offset } = parsePagination(req.query as Record<string, unknown>);
      const { rows } = await db.query(
        `SELECT c.conv_id, c.bo_id, c.conv_created_at,
                u.u_id AS peer_u_id, u.u_f_name AS peer_f_name, u.u_l_name AS peer_l_name, u.u_profile_image AS peer_image,
                (SELECT m.mes_message FROM message m WHERE m.conv_id = c.conv_id ORDER BY m.mes_created_at DESC LIMIT 1) AS last_message,
                (SELECT m.mes_created_at FROM message m WHERE m.conv_id = c.conv_id ORDER BY m.mes_created_at DESC LIMIT 1) AS last_message_at,
                (SELECT COUNT(*)::int FROM message m WHERE m.conv_id = c.conv_id AND m.u_id <> $1 AND m.mes_read_at IS NULL) AS unread_count
         FROM conversations c
         JOIN conversation_participants cp ON cp.conv_id = c.conv_id AND cp.u_id = $1
         LEFT JOIN conversation_participants cp2 ON cp2.conv_id = c.conv_id AND cp2.u_id <> $1
         LEFT JOIN users u ON u.u_id = cp2.u_id
         ORDER BY last_message_at DESC NULLS LAST, c.conv_created_at DESC
         LIMIT $2 OFFSET $3`,
        [req.user!.sub, limit, offset]
      );
      sendSuccess(res, rows, 'Inbox retrieved', 200, buildPaginationMeta(page, limit, rows.length));
    } catch (err) {
      next(err);
    }
  });

  router.post('/conversations', validateBody(createConvSchema), async (req, res, next) => {
    try {
      const { bo_id } = req.body as z.infer<typeof createConvSchema>;
      const boRes = await db.query(
        `SELECT b.u_id AS customer_u_id, sp.u_id AS provider_u_id
         FROM booking b
         JOIN service_provider sp ON sp.sr_id = b.sr_id
         WHERE b.bo_id = $1`,
        [bo_id]
      );
      if (boRes.rows.length === 0) return next(Errors.notFound('BOOKING_NOT_FOUND', 'Booking not found'));
      const b = boRes.rows[0];
      if (Number(b.customer_u_id) !== req.user!.sub && Number(b.provider_u_id) !== req.user!.sub) {
        return next(Errors.forbidden());
      }

      const existing = await db.query(`SELECT * FROM conversations WHERE bo_id = $1`, [bo_id]);
      if (existing.rows.length > 0) {
        sendSuccess(res, existing.rows[0], 'Conversation retrieved');
        return;
      }

      const conv = await txRunner(async (tx) => {
        const c = await tx.query(`INSERT INTO conversations (bo_id) VALUES ($1) RETURNING *`, [bo_id]);
        await tx.query(`INSERT INTO conversation_participants (conv_id, u_id) VALUES ($1, $2), ($1, $3)`, [
          c.rows[0].conv_id,
          b.customer_u_id,
          b.provider_u_id,
        ]);
        return c.rows[0];
      });
      sendSuccess(res, conv, 'Conversation created', 201);
    } catch (err) {
      next(err);
    }
  });

  router.get('/conversations/:convId/messages', async (req, res, next) => {
    try {
      const convId = Number(req.params.convId);
      await chatService.verifyParticipant(convId, req.user!.sub);
      const { page, limit, offset } = parsePagination(req.query as Record<string, unknown>, 30, 100);
      const afterId = req.query.after_mes_id ? Number(req.query.after_mes_id) : 0;

      const { rows } = await db.query(
        `SELECT * FROM message
         WHERE conv_id = $1 AND mes_id > $2
         ORDER BY mes_created_at DESC
         LIMIT $3 OFFSET $4`,
        [convId, afterId, limit, offset]
      );
      sendSuccess(res, rows, 'Messages retrieved', 200, buildPaginationMeta(page, limit, rows.length));
    } catch (err) {
      next(err);
    }
  });

  router.post('/conversations/:convId/messages', validateBody(sendMessageSchema), async (req, res, next) => {
    try {
      const convId = Number(req.params.convId);
      const saved = await chatService.sendMessage(req.user!.sub, {
        conv_id: convId,
        ...req.body,
      });
      sendSuccess(res, saved, 'Message sent', 201);
    } catch (err) {
      next(err);
    }
  });

  router.patch('/conversations/:convId/read', validateBody(markReadSchema), async (req, res, next) => {
    try {
      const convId = Number(req.params.convId);
      await chatService.markRead(req.user!.sub, convId, req.body.up_to_mes_id);
      sendSuccess(res, { read: true }, 'Messages marked as read');
    } catch (err) {
      next(err);
    }
  });

  return router;
}
