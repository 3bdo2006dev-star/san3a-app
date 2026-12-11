import { Router } from 'express';
import { z } from 'zod';
import { DbClient, pool } from '../../config/database';
import { authenticate, requireRole } from '../../middleware/auth.middleware';
import { validateBody } from '../../middleware/validate.middleware';
import { Errors } from '../../utils/errors';
import { sendSuccess } from '../../utils/response';
import { storageProvider, uploadMiddleware } from '../uploads/storage.service';

const updateProfileSchema = z
  .object({
    full_name: z.string().trim().min(2).max(200).optional(),
    phone: z.string().trim().min(7).max(20).nullable().optional(),
    email: z.string().trim().email().max(255).nullable().optional(),
  })
  .strict();

const addressSchema = z
  .object({
    ad_label: z.string().trim().max(100).optional().nullable(),
    ad_address_line: z.string().trim().min(2),
    ad_city: z.string().trim().min(2).max(100),
    ad_area: z.string().trim().max(100).optional().nullable(),
    ad_latitude: z.number().min(-90).max(90).optional().nullable(),
    ad_longitude: z.number().min(-180).max(180).optional().nullable(),
    ad_building_num: z.string().trim().max(50).optional().nullable(),
    ad_floor: z.string().trim().max(50).optional().nullable(),
    ad_apartment: z.string().trim().max(50).optional().nullable(),
    ad_additional_notes: z.string().trim().optional().nullable(),
  })
  .strict();

export function createUsersRouter(db: DbClient = pool): Router {
  const router = Router();

  router.get('/users/me', authenticate, async (req, res, next) => {
    try {
      const { rows } = await db.query(
        `SELECT u.u_id, u.u_f_name, u.u_l_name, u.u_phone, u.u_email, u.u_profile_image,
                u.u_role, u.u_status, u.u_created_at, u.u_updated_at,
                sp.sr_id, sp.sr_bio, sp.sr_years_of_ex, sp.sr_avg_rating, sp.sr_total_com_jobs,
                sp.sr_is_online, sp.sr_verification_status
         FROM users u
         LEFT JOIN service_provider sp ON sp.u_id = u.u_id
         WHERE u.u_id = $1`,
        [req.user!.sub]
      );
      if (rows.length === 0) return next(Errors.notFound('USER_NOT_FOUND', 'User not found'));
      sendSuccess(res, rows[0]);
    } catch (err) {
      next(err);
    }
  });

  router.patch('/users/me', authenticate, validateBody(updateProfileSchema), async (req, res, next) => {
    try {
      const { full_name, phone, email } = req.body as z.infer<typeof updateProfileSchema>;
      let fName: string | null = null;
      let lName: string | null = null;
      if (full_name) {
        const parts = full_name.trim().split(/\s+/);
        fName = parts[0];
        lName = parts.slice(1).join(' ') || '-';
      }

      const { rows } = await db.query(
        `UPDATE users
         SET u_f_name = COALESCE($1, u_f_name),
             u_l_name = COALESCE($2, u_l_name),
             u_phone = CASE WHEN $3::boolean THEN $4 ELSE u_phone END,
             u_email = CASE WHEN $5::boolean THEN $6 ELSE u_email END,
             u_updated_at = NOW()
         WHERE u_id = $7
         RETURNING u_id, u_f_name, u_l_name, u_phone, u_email, u_profile_image, u_role, u_status, u_updated_at`,
        [fName, lName, phone !== undefined, phone ?? null, email !== undefined, email ?? null, req.user!.sub]
      );
      sendSuccess(res, rows[0], 'Profile updated');
    } catch (err) {
      next(err);
    }
  });

  router.post('/users/me/avatar', authenticate, uploadMiddleware.single('avatar'), async (req, res, next) => {
    try {
      if (!req.file) return next(Errors.badRequest('FILE_REQUIRED', 'Avatar image is required'));
      const saved = await storageProvider.save('avatars', req.user!.sub, req.file.buffer, req.file.mimetype);
      await db.query(`UPDATE users SET u_profile_image = $1, u_updated_at = NOW() WHERE u_id = $2`, [
        saved.url,
        req.user!.sub,
      ]);
      sendSuccess(res, { u_profile_image: saved.url }, 'Avatar updated');
    } catch (err) {
      next(err);
    }
  });

  router.get('/addresses', authenticate, async (req, res, next) => {
    try {
      const { rows } = await db.query(`SELECT * FROM addresses WHERE u_id = $1 ORDER BY ad_id DESC`, [req.user!.sub]);
      sendSuccess(res, rows);
    } catch (err) {
      next(err);
    }
  });

  router.post('/addresses', authenticate, validateBody(addressSchema), async (req, res, next) => {
    try {
      const d = req.body as z.infer<typeof addressSchema>;
      const { rows } = await db.query(
        `INSERT INTO addresses (u_id, ad_label, ad_address_line, ad_city, ad_area, ad_latitude, ad_longitude,
                                ad_building_num, ad_floor, ad_apartment, ad_additional_notes)
         VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11)
         RETURNING *`,
        [
          req.user!.sub,
          d.ad_label ?? null,
          d.ad_address_line,
          d.ad_city,
          d.ad_area ?? null,
          d.ad_latitude ?? null,
          d.ad_longitude ?? null,
          d.ad_building_num ?? null,
          d.ad_floor ?? null,
          d.ad_apartment ?? null,
          d.ad_additional_notes ?? null,
        ]
      );
      sendSuccess(res, rows[0], 'Address saved', 201);
    } catch (err) {
      next(err);
    }
  });

  router.patch('/addresses/:adId', authenticate, validateBody(addressSchema.partial()), async (req, res, next) => {
    try {
      const adId = Number(req.params.adId);
      const existing = await db.query(`SELECT u_id FROM addresses WHERE ad_id = $1`, [adId]);
      if (existing.rows.length === 0) return next(Errors.notFound('ADDRESS_NOT_FOUND', 'Address not found'));
      if (Number(existing.rows[0].u_id) !== req.user!.sub) return next(Errors.forbidden());

      const d = req.body as Partial<z.infer<typeof addressSchema>>;
      const { rows } = await db.query(
        `UPDATE addresses
         SET ad_label = COALESCE($1, ad_label),
             ad_address_line = COALESCE($2, ad_address_line),
             ad_city = COALESCE($3, ad_city),
             ad_area = COALESCE($4, ad_area),
             ad_latitude = COALESCE($5, ad_latitude),
             ad_longitude = COALESCE($6, ad_longitude),
             ad_building_num = COALESCE($7, ad_building_num),
             ad_floor = COALESCE($8, ad_floor),
             ad_apartment = COALESCE($9, ad_apartment),
             ad_additional_notes = COALESCE($10, ad_additional_notes)
         WHERE ad_id = $11
         RETURNING *`,
        [
          d.ad_label ?? null,
          d.ad_address_line ?? null,
          d.ad_city ?? null,
          d.ad_area ?? null,
          d.ad_latitude ?? null,
          d.ad_longitude ?? null,
          d.ad_building_num ?? null,
          d.ad_floor ?? null,
          d.ad_apartment ?? null,
          d.ad_additional_notes ?? null,
          adId,
        ]
      );
      sendSuccess(res, rows[0], 'Address updated');
    } catch (err) {
      next(err);
    }
  });

  router.delete('/addresses/:adId', authenticate, async (req, res, next) => {
    try {
      const adId = Number(req.params.adId);
      const existing = await db.query(`SELECT u_id FROM addresses WHERE ad_id = $1`, [adId]);
      if (existing.rows.length === 0) return next(Errors.notFound('ADDRESS_NOT_FOUND', 'Address not found'));
      if (Number(existing.rows[0].u_id) !== req.user!.sub) return next(Errors.forbidden());

      await db.query(`DELETE FROM addresses WHERE ad_id = $1`, [adId]);
      sendSuccess(res, null, 'Address deleted');
    } catch (err) {
      next(err);
    }
  });

  router.get('/favorites', authenticate, requireRole('customer'), async (req, res, next) => {
    try {
      const { rows } = await db.query(
        `SELECT fp.u_id, fp.prs_id, fp.fav_created_at,
                ps.sr_id, ps.se_id, ps.prs_price_from, ps.prs_price_to,
                s.se_name, s.se_pricing_type,
                sp.sr_avg_rating, u.u_f_name, u.u_l_name, u.u_profile_image
         FROM favorite_provider fp
         JOIN provider_services ps ON ps.prs_id = fp.prs_id
         JOIN services s ON s.se_id = ps.se_id
         JOIN service_provider sp ON sp.sr_id = ps.sr_id
         JOIN users u ON u.u_id = sp.u_id
         WHERE fp.u_id = $1
         ORDER BY fp.fav_created_at DESC`,
        [req.user!.sub]
      );
      sendSuccess(res, rows);
    } catch (err) {
      next(err);
    }
  });

  router.post('/favorites/:prsId', authenticate, requireRole('customer'), async (req, res, next) => {
    try {
      const prsId = Number(req.params.prsId);
      const { rows } = await db.query(
        `INSERT INTO favorite_provider (u_id, prs_id)
         VALUES ($1, $2)
         ON CONFLICT (u_id, prs_id) DO UPDATE SET u_id = EXCLUDED.u_id
         RETURNING *`,
        [req.user!.sub, prsId]
      );
      sendSuccess(res, rows[0], 'Added to favorites', 201);
    } catch (err) {
      next(err);
    }
  });

  router.delete('/favorites/:prsId', authenticate, requireRole('customer'), async (req, res, next) => {
    try {
      const prsId = Number(req.params.prsId);
      await db.query(`DELETE FROM favorite_provider WHERE u_id = $1 AND prs_id = $2`, [req.user!.sub, prsId]);
      sendSuccess(res, null, 'Removed from favorites');
    } catch (err) {
      next(err);
    }
  });

  return router;
}
