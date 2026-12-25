import { Router } from 'express';
import { DbClient, pool } from '../../config/database';
import { RedisStore, redisStore } from '../../config/redis';
import { Errors } from '../../utils/errors';
import { buildPaginationMeta, parsePagination } from '../../utils/pagination';
import { sendSuccess } from '../../utils/response';

export function createCatalogRouter(db: DbClient = pool, redis: RedisStore = redisStore): Router {
  const router = Router();

  router.get('/categories', async (_req, res, next) => {
    try {
      const { rows } = await db.query(
        `SELECT sc_id, sc_name, sc_description, sc_icon, sc_image, sc_is_active, sc_created_at
         FROM service_categories
         WHERE sc_is_active = TRUE
         ORDER BY sc_id ASC`
      );
      sendSuccess(res, rows);
    } catch (err) {
      next(err);
    }
  });

  router.get('/services', async (req, res, next) => {
    try {
      const scId = req.query.sc_id ? Number(req.query.sc_id) : null;
      const rawSearch = req.query.search ? String(req.query.search).trim() : '';
      const search = rawSearch ? `%${rawSearch}%` : null;
      const exactSearch = rawSearch ? rawSearch.toLowerCase() : null;
      const prefixSearch = rawSearch ? `${rawSearch.toLowerCase()}%` : null;
      const { rows } = await db.query(
        `SELECT se_id, sc_id, se_name, se_description, se_base_price, se_estimated_duration, se_pricing_type, se_is_active
         FROM services
         WHERE se_is_active = TRUE
           AND ($1::bigint IS NULL OR sc_id = $1)
           AND ($2::text IS NULL OR se_name ILIKE $2 OR se_description ILIKE $2)
         ORDER BY se_id ASC`,
        [scId, search]
      );
      sendSuccess(res, rows);
    } catch (err) {
      next(err);
    }
  });

  router.get('/providers', async (req, res, next) => {
    try {
      const { page, limit, offset } = parsePagination(req.query as Record<string, unknown>);
      const scId = req.query.sc_id ? Number(req.query.sc_id) : null;
      const seId = req.query.se_id ? Number(req.query.se_id) : null;
      const rawSearch = req.query.search ? String(req.query.search).trim() : '';
      const search = rawSearch ? `%${rawSearch}%` : null;
      const exactSearch = rawSearch ? rawSearch.toLowerCase() : null;
      const prefixSearch = rawSearch ? `${rawSearch.toLowerCase()}%` : null;
      const lat = req.query.lat ? Number(req.query.lat) : null;
      const lng = req.query.lng ? Number(req.query.lng) : null;

      let distanceMap = new Map<string, number>();
      if (lat !== null && lng !== null && Number.isFinite(lat) && Number.isFinite(lng)) {
        const nearby = await redis.geoSearchRadius('providers:geo', lng, lat, 100);
        distanceMap = new Map(nearby.map((n) => [n.member, n.distanceKm]));
      }

      const { rows } = await db.query(
        `SELECT sp.sr_id, sp.u_id, sp.sr_bio, u.u_f_name, u.u_l_name, u.u_profile_image,
                sp.sr_years_of_ex, sp.sr_avg_rating, sp.sr_total_com_jobs, sp.sr_is_online, sp.sr_verification_status,
                COUNT(DISTINCT r.rev_id)::int AS total_reviews,
                ps_primary.prs_id AS primary_prs_id,
                ps_primary.se_id AS primary_se_id,
                ps_primary.se_name AS primary_se_name,
                ps_primary.sc_id AS primary_sc_id,
                ps_primary.prs_price_from AS primary_price_from,
                ps_primary.prs_price_to AS primary_price_to,
                ps_primary.se_pricing_type AS primary_pricing_type
         FROM service_provider sp
         JOIN users u ON u.u_id = sp.u_id
         LEFT JOIN provider_services ps ON ps.sr_id = sp.sr_id AND ps.prs_is_active = TRUE
         LEFT JOIN services s ON s.se_id = ps.se_id
         LEFT JOIN reviews r ON r.sr_id = sp.sr_id
         LEFT JOIN LATERAL (
           SELECT ps2.prs_id, ps2.se_id, s2.se_name, s2.sc_id, ps2.prs_price_from, ps2.prs_price_to, s2.se_pricing_type
           FROM provider_services ps2
           JOIN services s2 ON s2.se_id = ps2.se_id
           WHERE ps2.sr_id = sp.sr_id AND ps2.prs_is_active = TRUE
             AND ($1::bigint IS NULL OR s2.sc_id = $1)
             AND ($2::bigint IS NULL OR ps2.se_id = $2)
           ORDER BY ps2.prs_id ASC
           LIMIT 1
         ) ps_primary ON TRUE
         WHERE u.u_status = 'active'
           AND sp.sr_verification_status = 'approved'
           AND ($1::bigint IS NULL OR s.sc_id = $1)
           AND ($2::bigint IS NULL OR ps.se_id = $2)
           AND ($3::text IS NULL OR (u.u_f_name || ' ' || u.u_l_name) ILIKE $3 OR s.se_name ILIKE $3 OR u.u_phone ILIKE $3)
         GROUP BY sp.sr_id, u.u_id, ps_primary.prs_id, ps_primary.se_id, ps_primary.se_name, ps_primary.sc_id,
                  ps_primary.prs_price_from, ps_primary.prs_price_to, ps_primary.se_pricing_type
         ORDER BY
           ($6::text IS NOT NULL AND LOWER(TRIM(u.u_f_name || ' ' || CASE WHEN u.u_l_name = '-' THEN '' ELSE u.u_l_name END)) = $6) DESC,
           ($6::text IS NOT NULL AND LOWER(u.u_f_name) = $6) DESC,
           ($7::text IS NOT NULL AND LOWER(u.u_f_name || ' ' || u.u_l_name) LIKE $7) DESC,
           sp.sr_avg_rating DESC, sp.sr_total_com_jobs DESC, sp.sr_id DESC
         LIMIT $4 OFFSET $5`,
        [scId, seId, search, limit, offset, exactSearch, prefixSearch]
      );

      const countRes = await db.query<{ total: string }>(
        `SELECT COUNT(DISTINCT sp.sr_id)::text AS total
         FROM service_provider sp
         JOIN users u ON u.u_id = sp.u_id
         LEFT JOIN provider_services ps ON ps.sr_id = sp.sr_id AND ps.prs_is_active = TRUE
         LEFT JOIN services s ON s.se_id = ps.se_id
         WHERE u.u_status = 'active'
           AND sp.sr_verification_status = 'approved'
           AND ($1::bigint IS NULL OR s.sc_id = $1)
           AND ($2::bigint IS NULL OR ps.se_id = $2)
           AND ($3::text IS NULL OR (u.u_f_name || ' ' || u.u_l_name) ILIKE $3 OR s.se_name ILIKE $3 OR u.u_phone ILIKE $3)`,
        [scId, seId, search]
      );

      const enriched = rows.map((row) => ({
        sr_id: Number(row.sr_id),
        u_id: Number(row.u_id),
        full_name: `${row.u_f_name} ${row.u_l_name}`.trim(),
        u_profile_image: row.u_profile_image,
        sr_bio: row.sr_bio,
        sr_years_of_ex: Number(row.sr_years_of_ex),
        sr_avg_rating: Number(row.sr_avg_rating),
        sr_total_com_jobs: Number(row.sr_total_com_jobs ?? 0),
        total_reviews: Number(row.total_reviews ?? 0),
        sr_is_online: Boolean(row.sr_is_online),
        sr_verification_status: row.sr_verification_status,
        primary_service: row.primary_prs_id
          ? {
              prs_id: Number(row.primary_prs_id),
              se_id: Number(row.primary_se_id),
              sc_id: Number(row.primary_sc_id),
              se_name: row.primary_se_name,
              prs_price_from: Number(row.primary_price_from),
              prs_price_to: row.primary_price_to != null ? Number(row.primary_price_to) : null,
              se_pricing_type: row.primary_pricing_type,
            }
          : null,
        distance_km: distanceMap.get(String(row.sr_id)) ?? null,
      }));

      if (req.query.sort === 'nearest' && distanceMap.size > 0) {
        enriched.sort((a, b) => (a.distance_km ?? 9999) - (b.distance_km ?? 9999));
      }

      sendSuccess(res, enriched, 'Providers retrieved', 200, buildPaginationMeta(page, limit, Number(countRes.rows[0]?.total ?? 0)));
    } catch (err) {
      next(err);
    }
  });

  router.get('/providers/:srId', async (req, res, next) => {
    try {
      const srId = Number(req.params.srId);
      const { rows } = await db.query(
        `SELECT sp.*, u.u_f_name, u.u_l_name, u.u_profile_image
         FROM service_provider sp
         JOIN users u ON u.u_id = sp.u_id
         WHERE sp.sr_id = $1 AND u.u_status = 'active'`,
        [srId]
      );
      if (rows.length === 0) return next(Errors.notFound('PROVIDER_NOT_FOUND', 'Provider not found'));

      const servicesRes = await db.query(
        `SELECT ps.prs_id, ps.se_id, ps.prs_ex_years, ps.prs_price_from, ps.prs_price_to, s.se_name, s.se_pricing_type, s.sc_id
         FROM provider_services ps
         JOIN services s ON s.se_id = ps.se_id
         WHERE ps.sr_id = $1 AND ps.prs_is_active = TRUE`,
        [srId]
      );
      const reviewsRes = await db.query(
        `SELECT r.rev_id, r.rev_rating, r.rev_comment, r.rev_created_at, u.u_f_name, u.u_l_name
         FROM reviews r
         JOIN users u ON u.u_id = r.u_id
         WHERE r.sr_id = $1
         ORDER BY r.rev_created_at DESC
         LIMIT 3`,
        [srId]
      );
      const portfolioRaw = await redis.get(`provider:portfolio:${srId}`);
      const portfolio = portfolioRaw ? (JSON.parse(portfolioRaw) as string[]) : [];
      const workArea = await redis.hGetAll(`provider:work_area:${srId}`);
      const revCountRes = await db.query<{ total: string }>(
        `SELECT COUNT(*)::text AS total FROM reviews WHERE sr_id = $1`,
        [srId]
      );

      const p = rows[0];
      sendSuccess(res, {
        ...p,
        full_name: `${p.u_f_name} ${p.u_l_name}`.trim(),
        total_reviews: Number(revCountRes.rows[0]?.total ?? 0),
        area: workArea.city ? `${workArea.city}${workArea.area ? `, ${workArea.area}` : ''}` : undefined,
        services: servicesRes.rows,
        portfolio: portfolio.map((k) => `/api/v1/files/${k}`),
        recent_reviews: reviewsRes.rows,
      });
    } catch (err) {
      next(err);
    }
  });

  router.get('/providers/:srId/reviews', async (req, res, next) => {
    try {
      const srId = Number(req.params.srId);
      const rating = req.query.rating ? Number(req.query.rating) : null;
      const { page, limit, offset } = parsePagination(req.query as Record<string, unknown>);

      const { rows } = await db.query(
        `SELECT r.rev_id, r.bo_id, r.rev_rating, r.rev_comment, r.rev_created_at,
                u.u_f_name, u.u_l_name
         FROM reviews r
         JOIN users u ON u.u_id = r.u_id
         WHERE r.sr_id = $1 AND ($2::smallint IS NULL OR r.rev_rating = $2)
         ORDER BY r.rev_created_at DESC
         LIMIT $3 OFFSET $4`,
        [srId, rating, limit, offset]
      );

      const summaryRes = await db.query(
        `SELECT COUNT(*)::int AS total_reviews,
                COALESCE(ROUND(AVG(rev_rating)::numeric, 2), 0.00) AS avg_rating
         FROM reviews WHERE sr_id = $1`,
        [srId]
      );

      sendSuccess(
        res,
        {
          summary: summaryRes.rows[0],
          reviews: rows,
        },
        'Reviews retrieved',
        200,
        buildPaginationMeta(page, limit, Number(summaryRes.rows[0]?.total_reviews ?? 0))
      );
    } catch (err) {
      next(err);
    }
  });

  return router;
}
