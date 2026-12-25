import { NextFunction, Request, Response, Router } from 'express';
import { DbClient, pool } from '../../config/database';
import { authenticate } from '../../middleware/auth.middleware';
import { Errors } from '../../utils/errors';
import { sendSuccess } from '../../utils/response';
import { storageProvider, uploadMiddleware } from './storage.service';

const ALLOWED_FOLDERS = new Set(['avatars', 'portfolio', 'requests', 'chat', 'complaints']);
const PUBLIC_MEDIA_FOLDERS = new Set(['avatars', 'portfolio']);

function optionalAuthForPublicMedia(req: Request, res: Response, next: NextFunction) {
  const raw = (req.params as unknown as Record<string, string>)[0] ?? '';
  const folder = raw.split('/').filter(Boolean)[0] ?? '';
  if (PUBLIC_MEDIA_FOLDERS.has(folder)) {
    return next();
  }
  return authenticate(req, res, next);
}

export function createUploadsRouter(db: DbClient = pool): Router {
  const router = Router();

  router.post('/uploads', authenticate, uploadMiddleware.single('file'), async (req, res, next) => {
    try {
      if (!req.file) {
        return next(Errors.badRequest('FILE_REQUIRED', 'No file uploaded'));
      }
      const folder = String(req.body?.folder ?? 'requests');
      if (!ALLOWED_FOLDERS.has(folder)) {
        return next(Errors.unprocessable('INVALID_FOLDER', 'Folder must be avatars, portfolio, requests, chat, or complaints'));
      }
      const saved = await storageProvider.save(folder, req.user!.sub, req.file.buffer, req.file.mimetype);
      sendSuccess(res, { file_key: saved.fileKey, url: saved.url, size: saved.size }, 'File uploaded', 201);
    } catch (err) {
      next(err);
    }
  });

  router.get('/files/*', optionalAuthForPublicMedia, async (req, res, next) => {
    try {
      const raw = (req.params as unknown as Record<string, string>)[0] ?? '';
      const fileKey = raw;
      const parts = fileKey.split('/').filter(Boolean);
      if (parts.length < 3) {
        return next(Errors.badRequest('INVALID_FILE_KEY', 'Invalid file key'));
      }
      const [folder, ownerSegment] = parts;
      const user = req.user;

      if (folder === 'provider_documents') {
        if (!user || (user.role !== 'admin' && String(user.sr_id) !== ownerSegment)) {
          return next(Errors.forbidden('FORBIDDEN', 'You are not authorized to access this private document'));
        }
      } else if (folder === 'bookings') {
        if (!user) return next(Errors.unauthorized());
        if (user.role !== 'admin') {
          const bookingId = Number(ownerSegment);
          const { rows } = await db.query(
            `SELECT u_id, sr_id FROM booking WHERE bo_id = $1`,
            [bookingId]
          );
          if (rows.length === 0) return next(Errors.notFound('BOOKING_NOT_FOUND', 'Booking not found'));
          const b = rows[0];
          if (Number(b.u_id) !== user.sub && Number(b.sr_id) !== user.sr_id) {
            return next(Errors.forbidden('FORBIDDEN', 'You are not authorized to access this booking file'));
          }
        }
      } else if (folder === 'complaints') {
        if (!user || (user.role !== 'admin' && String(user.sub) !== ownerSegment)) {
          return next(Errors.forbidden('FORBIDDEN', 'You are not authorized to access this attachment'));
        }
      }

      const file = await storageProvider.read(fileKey);
      res.setHeader('Content-Type', file.mimeType);
      res.setHeader('Cache-Control', 'private, max-age=3600');
      res.send(file.buffer);
    } catch (err) {
      next(err);
    }
  });

  return router;
}
