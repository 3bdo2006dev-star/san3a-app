import { Router } from 'express';
import { z } from 'zod';
import { DbClient, pool } from '../../config/database';
import { authenticate } from '../../middleware/auth.middleware';
import { validateBody } from '../../middleware/validate.middleware';
import { buildPaginationMeta, parsePagination } from '../../utils/pagination';
import { sendSuccess } from '../../utils/response';

const ticketSchema = z
  .object({
    com_category: z.string().trim().min(2).max(100),
    subject: z.string().trim().max(150).optional(),
    com_description: z.string().trim().min(5).max(4000),
    bo_id: z.number().int().positive().optional().nullable(),
    com_against_user_id: z.number().int().positive().optional().nullable(),
    attachment_url: z.string().trim().max(1000).optional().nullable(),
  })
  .strict();

export function createSupportRouter(db: DbClient = pool): Router {
  const router = Router();
  router.use(authenticate);

  router.post('/support/tickets', validateBody(ticketSchema), async (req, res, next) => {
    try {
      const d = req.body as z.infer<typeof ticketSchema>;
      const formattedDescription = [
        d.subject ? `[Subject: ${d.subject}]` : null,
        d.com_description,
        d.attachment_url ? `[Attachment: ${d.attachment_url}]` : null,
      ]
        .filter(Boolean)
        .join('\n');

      const { rows } = await db.query(
        `INSERT INTO complaints (bo_id, com_created_by, com_against_user_id, com_category, com_description)
         VALUES ($1, $2, $3, $4, $5)
         RETURNING *`,
        [d.bo_id ?? null, req.user!.sub, d.com_against_user_id ?? null, d.com_category, formattedDescription]
      );
      sendSuccess(res, rows[0], 'Support ticket submitted', 201);
    } catch (err) {
      next(err);
    }
  });

  router.get('/support/tickets', async (req, res, next) => {
    try {
      const { page, limit, offset } = parsePagination(req.query as Record<string, unknown>);
      const { rows } = await db.query(
        `SELECT * FROM complaints WHERE com_created_by = $1 ORDER BY com_created_at DESC LIMIT $2 OFFSET $3`,
        [req.user!.sub, limit, offset]
      );
      sendSuccess(res, rows, 'Tickets retrieved', 200, buildPaginationMeta(page, limit, rows.length));
    } catch (err) {
      next(err);
    }
  });

  return router;
}
