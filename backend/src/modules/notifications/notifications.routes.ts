import { Router } from 'express';
import { DbClient, pool } from '../../config/database';
import { authenticate } from '../../middleware/auth.middleware';
import { Errors } from '../../utils/errors';
import { buildPaginationMeta, parsePagination } from '../../utils/pagination';
import { sendSuccess } from '../../utils/response';

export function createNotificationsRouter(db: DbClient = pool): Router {
  const router = Router();
  router.use(authenticate);

  router.get('/notifications', async (req, res, next) => {
    try {
      const { page, limit, offset } = parsePagination(req.query as Record<string, unknown>);
      const unreadOnly = req.query.unread_only === 'true';

      const { rows } = await db.query(
        `SELECT * FROM notification
         WHERE u_id = $1 AND ($2::boolean = FALSE OR not_is_read = FALSE)
         ORDER BY not_created_at DESC
         LIMIT $3 OFFSET $4`,
        [req.user!.sub, unreadOnly, limit, offset]
      );
      const countRes = await db.query<{ total: string; unread: string }>(
        `SELECT COUNT(*)::text AS total,
                COUNT(*) FILTER (WHERE not_is_read = FALSE)::text AS unread
         FROM notification WHERE u_id = $1`,
        [req.user!.sub]
      );
      sendSuccess(
        res,
        { unread_count: Number(countRes.rows[0]?.unread ?? 0), notifications: rows },
        'Notifications retrieved',
        200,
        buildPaginationMeta(page, limit, Number(countRes.rows[0]?.total ?? 0))
      );
    } catch (err) {
      next(err);
    }
  });

  router.patch('/notifications/read-all', async (req, res, next) => {
    try {
      await db.query(`UPDATE notification SET not_is_read = TRUE WHERE u_id = $1 AND not_is_read = FALSE`, [
        req.user!.sub,
      ]);
      sendSuccess(res, { read_all: true }, 'All notifications marked as read');
    } catch (err) {
      next(err);
    }
  });

  router.patch('/notifications/:notId/read', async (req, res, next) => {
    try {
      const notId = Number(req.params.notId);
      const { rows } = await db.query(
        `UPDATE notification SET not_is_read = TRUE WHERE not_id = $1 AND u_id = $2 RETURNING *`,
        [notId, req.user!.sub]
      );
      if (rows.length === 0) return next(Errors.notFound('NOTIFICATION_NOT_FOUND', 'Notification not found'));
      sendSuccess(res, rows[0], 'Notification marked as read');
    } catch (err) {
      next(err);
    }
  });

  return router;
}
