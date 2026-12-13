import crypto from 'crypto';
import bcrypt from 'bcryptjs';
import jwt, { SignOptions } from 'jsonwebtoken';
import { v4 as uuidv4 } from 'uuid';
import { DbClient, pool, withTransaction } from '../../config/database';
import { env } from '../../config/env';
import { logger } from '../../config/logger';
import { RedisStore, redisStore } from '../../config/redis';
import { AuthPayload, UserRole } from '../../middleware/auth.middleware';
import { AppError, Errors } from '../../utils/errors';
import { isEmailOtpConfigured, sendOtpEmail } from './mailer.service';

export type OtpPurpose = 'verify_account' | 'reset_password';

interface UserRow {
  u_id: number;
  u_f_name: string;
  u_l_name: string;
  u_phone: string | null;
  u_email: string | null;
  u_password_hash: string;
  u_profile_image: string | null;
  u_role: UserRole;
  u_status: string;
  sr_id?: number | null;
}

export class AuthService {
  constructor(
    private db: DbClient = pool,
    private redis: RedisStore = redisStore,
    private txRunner: typeof withTransaction = withTransaction
  ) {}

  private hashOtp(purpose: OtpPurpose, target: string, code: string): string {
    return crypto
      .createHmac('sha256', env.OTP_HMAC_SECRET)
      .update(`${purpose}:${target}:${code}`)
      .digest('hex');
  }

  private generateOtpCode(): string {
    if (isEmailOtpConfigured()) {
      return String(crypto.randomInt(1000, 10000));
    }
    if (env.NODE_ENV !== 'production' && env.OTP_DEV_FIXED_CODE) {
      return env.OTP_DEV_FIXED_CODE;
    }
    return String(crypto.randomInt(1000, 10000));
  }

  private async resolveEmailForTarget(target: string, emailHint?: string | null): Promise<string | null> {
    if (emailHint && emailHint.trim()) return emailHint.trim();
    if (target.includes('@')) return target.trim();
    try {
      const { rows } = await this.db.query<{ u_email: string | null }>(
        `SELECT u_email FROM users WHERE u_phone = $1 LIMIT 1`,
        [target]
      );
      return rows[0]?.u_email ?? null;
    } catch {
      return null;
    }
  }

  private async issueOtp(
    purpose: OtpPurpose,
    target: string,
    emailHint?: string | null
  ): Promise<void> {
    const cooldownKey = `otp:cooldown:${purpose}:${target}`;
    const canSend = await this.redis.setNX(cooldownKey, '1', env.OTP_RESEND_COOLDOWN_SECONDS);
    if (!canSend) {
      throw Errors.tooManyRequests('OTP_COOLDOWN_ACTIVE', 'Please wait before requesting another OTP');
    }
    const code = this.generateOtpCode();
    const otpKey = `otp:${purpose}:${target}`;
    const attemptsKey = `otp:attempts:${purpose}:${target}`;
    await this.redis.set(otpKey, this.hashOtp(purpose, target, code), env.OTP_TTL_SECONDS);
    await this.redis.del(attemptsKey);

    const emailTo = await this.resolveEmailForTarget(target, emailHint);
    if (isEmailOtpConfigured()) {
      if (!emailTo) {
        await this.redis.del(otpKey, attemptsKey, cooldownKey);
        throw Errors.unprocessable(
          'EMAIL_REQUIRED',
          'A valid email address is required to receive the OTP code'
        );
      }
      const sent = await sendOtpEmail(emailTo, code, purpose);
      if (!sent) {
        await this.redis.del(otpKey, attemptsKey, cooldownKey);
        throw new AppError(
          502,
          'EMAIL_SEND_FAILED',
          'Failed to send OTP code to your email. Please check the email address and try again.'
        );
      }
    }
    logger.debug({ purpose, target, emailed: Boolean(emailTo && isEmailOtpConfigured()) }, 'OTP issued');
  }

  private async verifyAndConsumeOtp(purpose: OtpPurpose, target: string, code: string): Promise<void> {
    const otpKey = `otp:${purpose}:${target}`;
    const attemptsKey = `otp:attempts:${purpose}:${target}`;
    const storedHash = await this.redis.get(otpKey);
    if (!storedHash) {
      throw Errors.badRequest('INVALID_OTP', 'OTP is invalid or expired');
    }
    const expectedHash = this.hashOtp(purpose, target, code);
    const valid = crypto.timingSafeEqual(Buffer.from(storedHash), Buffer.from(expectedHash));
    if (!valid) {
      const attempts = await this.redis.incr(attemptsKey);
      await this.redis.expire(attemptsKey, env.OTP_TTL_SECONDS);
      if (attempts >= env.OTP_MAX_ATTEMPTS) {
        await this.redis.del(otpKey, attemptsKey);
        throw Errors.tooManyRequests('TOO_MANY_ATTEMPTS', 'Too many invalid OTP attempts. Request a new code.');
      }
      throw Errors.badRequest('INVALID_OTP', 'Invalid OTP code');
    }
    // Atomic consume to prevent replay under concurrency
    const consumed = await this.redis.getDel(otpKey);
    await this.redis.del(attemptsKey);
    if (!consumed) {
      throw Errors.badRequest('INVALID_OTP', 'OTP already used');
    }
  }

  private async issueTokens(user: Omit<UserRow, 'u_password_hash'>) {
    const jti = uuidv4();
    const payload: AuthPayload = {
      sub: Number(user.u_id),
      role: user.u_role,
      sr_id: user.sr_id ? Number(user.sr_id) : null,
      jti,
    };
    const accessToken = jwt.sign(payload, env.JWT_ACCESS_SECRET, {
      expiresIn: env.JWT_ACCESS_EXPIRES_IN as SignOptions['expiresIn'],
    });
    const refreshToken = jwt.sign({ sub: user.u_id, jti }, env.JWT_REFRESH_SECRET, {
      expiresIn: env.JWT_REFRESH_EXPIRES_IN as SignOptions['expiresIn'],
    });

    await this.redis.set(`refresh:${user.u_id}:${jti}`, '1', 30 * 24 * 3600);
    await this.redis.sAdd(`user_sessions:${user.u_id}`, jti);

    return {
      access_token: accessToken,
      refresh_token: refreshToken,
      expires_in: 900,
      user: {
        u_id: Number(user.u_id),
        u_f_name: user.u_f_name,
        u_l_name: user.u_l_name,
        u_phone: user.u_phone,
        u_email: user.u_email,
        u_profile_image: user.u_profile_image,
        u_role: user.u_role,
        u_status: user.u_status,
        sr_id: user.sr_id ? Number(user.sr_id) : null,
      },
    };
  }

  private async revokeAllSessions(userId: number): Promise<void> {
    const jtis = await this.redis.sMembers(`user_sessions:${userId}`);
    if (jtis.length > 0) {
      await this.redis.del(...jtis.map((j) => `refresh:${userId}:${j}`));
    }
    await this.redis.del(`user_sessions:${userId}`);
  }

  async register(input: {
    role: 'customer' | 'provider';
    full_name: string;
    phone?: string | null;
    email?: string | null;
    password: string;
  }) {
    const parts = input.full_name.trim().split(/\s+/);
    const firstName = parts[0];
    const lastName = parts.slice(1).join(' ') || '-';
    const passwordHash = await bcrypt.hash(input.password, 10);
    const target = (input.phone || input.email)!;

    const existing = await this.db.query<{ u_id: number }>(
      `SELECT u_id FROM users WHERE ($1::varchar IS NOT NULL AND u_phone = $1) OR ($2::varchar IS NOT NULL AND u_email = $2)`,
      [input.phone ?? null, input.email ?? null]
    );
    if (existing.rows.length > 0) {
      throw Errors.conflict('DUPLICATE_CONTACT', 'Phone number or email is already registered');
    }

    if (env.AUTO_VERIFY_ON_REGISTER && !isEmailOtpConfigured() && env.NODE_ENV !== 'test') {
      const created = await this.txRunner(async (tx) => {
        const { rows } = await tx.query<UserRow>(
          `INSERT INTO users (u_f_name, u_l_name, u_phone, u_email, u_password_hash, u_role, u_status)
           VALUES ($1, $2, $3, $4, $5, $6, 'active')
           RETURNING u_id, u_f_name, u_l_name, u_phone, u_email, u_profile_image, u_role, u_status`,
          [firstName, lastName, input.phone ?? null, input.email ?? null, passwordHash, input.role]
        );
        const user = rows[0];
        if (input.role === 'provider') {
          const sp = await tx.query<{ sr_id: number }>(
            `INSERT INTO service_provider (u_id) VALUES ($1) RETURNING sr_id`,
            [user.u_id]
          );
          user.sr_id = sp.rows[0]?.sr_id ?? null;
        }
        return user;
      });
      const tokens = await this.issueTokens(created);
      return {
        u_id: Number(created.u_id),
        u_role: created.u_role,
        otp_target: target,
        resend_after_seconds: 0,
        auto_verified: true,
        ...tokens,
      };
    }

    // Send OTP to email BEFORE persisting anything in PostgreSQL.
    // Neither the user nor their email is saved in `users` until OTP is verified.
    await this.issueOtp('verify_account', target, input.email ?? null);

    const pendingKey = `pending:reg:${target}`;
    await this.redis.set(
      pendingKey,
      JSON.stringify({
        role: input.role,
        firstName,
        lastName,
        phone: input.phone ?? null,
        email: input.email ?? null,
        passwordHash,
      }),
      env.OTP_TTL_SECONDS + 300
    );

    return {
      u_id: 0,
      u_role: input.role,
      otp_target: target,
      resend_after_seconds: env.OTP_RESEND_COOLDOWN_SECONDS,
    };
  }

  async verifyOtp(input: { target: string; code: string; purpose: OtpPurpose }) {
    await this.verifyAndConsumeOtp(input.purpose, input.target, input.code);

    if (input.purpose === 'reset_password') {
      return { verified: true };
    }

    const pendingKey = `pending:reg:${input.target}`;
    const pendingRaw = await this.redis.get(pendingKey);
    if (pendingRaw) {
      const pending = JSON.parse(pendingRaw) as {
        role: 'customer' | 'provider';
        firstName: string;
        lastName: string;
        phone: string | null;
        email: string | null;
        passwordHash: string;
      };

      const existing = await this.db.query<{ u_id: number }>(
        `SELECT u_id FROM users WHERE ($1::varchar IS NOT NULL AND u_phone = $1) OR ($2::varchar IS NOT NULL AND u_email = $2)`,
        [pending.phone, pending.email]
      );
      if (existing.rows.length > 0) {
        await this.redis.del(pendingKey);
        throw Errors.conflict('DUPLICATE_CONTACT', 'Phone number or email is already registered');
      }

      const user = await this.txRunner(async (tx) => {
        const { rows } = await tx.query<UserRow>(
          `INSERT INTO users (u_f_name, u_l_name, u_phone, u_email, u_password_hash, u_role, u_status)
           VALUES ($1, $2, $3, $4, $5, $6, 'active')
           RETURNING u_id, u_f_name, u_l_name, u_phone, u_email, u_profile_image, u_role, u_status`,
          [
            pending.firstName,
            pending.lastName,
            pending.phone,
            pending.email,
            pending.passwordHash,
            pending.role,
          ]
        );
        const inserted = rows[0];
        if (pending.role === 'provider') {
          const sp = await tx.query<{ sr_id: number }>(
            `INSERT INTO service_provider (u_id) VALUES ($1) RETURNING sr_id`,
            [inserted.u_id]
          );
          inserted.sr_id = sp.rows[0]?.sr_id ?? null;
        }
        return inserted;
      });

      await this.redis.del(pendingKey);
      return this.issueTokens(user);
    }

    const { rows } = await this.db.query<UserRow>(
      `UPDATE users SET u_status = 'active', u_updated_at = NOW()
       WHERE u_phone = $1 OR u_email = $1
       RETURNING u_id, u_f_name, u_l_name, u_phone, u_email, u_profile_image, u_role, u_status`,
      [input.target]
    );
    if (rows.length === 0) {
      throw Errors.notFound('USER_NOT_FOUND', 'User not found');
    }
    const user = rows[0];
    if (user.u_role === 'provider') {
      const sp = await this.db.query<{ sr_id: number }>(`SELECT sr_id FROM service_provider WHERE u_id = $1`, [user.u_id]);
      user.sr_id = sp.rows[0]?.sr_id ?? null;
    }
    return this.issueTokens(user);
  }

  async resendOtp(input: { target: string; purpose: OtpPurpose }) {
    if (input.purpose === 'verify_account') {
      const pendingRaw = await this.redis.get(`pending:reg:${input.target}`);
      if (pendingRaw) {
        const pending = JSON.parse(pendingRaw) as { email?: string | null };
        await this.issueOtp(input.purpose, input.target, pending.email ?? null);
        return { resend_after_seconds: env.OTP_RESEND_COOLDOWN_SECONDS };
      }
    }

    const { rows } = await this.db.query<{ u_id: number; u_email: string | null }>(
      `SELECT u_id, u_email FROM users WHERE u_phone = $1 OR u_email = $1`,
      [input.target]
    );
    if (rows.length === 0) {
      throw Errors.notFound('USER_NOT_FOUND', 'No account matches this phone or email');
    }
    await this.issueOtp(input.purpose, input.target, rows[0].u_email ?? null);
    return { resend_after_seconds: env.OTP_RESEND_COOLDOWN_SECONDS };
  }

  async login(input: { identifier: string; password: string }) {
    const { rows } = await this.db.query<UserRow>(
      `SELECT u.u_id, u.u_f_name, u.u_l_name, u.u_phone, u.u_email, u.u_password_hash,
              u.u_profile_image, u.u_role, u.u_status, sp.sr_id
       FROM users u
       LEFT JOIN service_provider sp ON sp.u_id = u.u_id
       WHERE u.u_phone = $1 OR u.u_email = $1`,
      [input.identifier]
    );
    if (rows.length === 0) {
      throw Errors.unauthorized('INVALID_CREDENTIALS', 'Invalid phone/email or password');
    }
    const user = rows[0];
    const ok = await bcrypt.compare(input.password, user.u_password_hash);
    if (!ok) {
      throw Errors.unauthorized('INVALID_CREDENTIALS', 'Invalid phone/email or password');
    }
    if (user.u_status === 'pending_verification') {
      throw Errors.forbidden('ACCOUNT_NOT_VERIFIED', 'Account is not verified. Please verify OTP first.');
    }
    if (user.u_status !== 'active') {
      throw Errors.forbidden('ACCOUNT_SUSPENDED', 'Your account is not active');
    }
    return this.issueTokens(user);
  }

  async refresh(refreshToken: string) {
    let decoded: { sub: number; jti: string };
    try {
      decoded = jwt.verify(refreshToken, env.JWT_REFRESH_SECRET) as unknown as { sub: number; jti: string };
    } catch {
      throw Errors.unauthorized('INVALID_REFRESH_TOKEN', 'Invalid or expired refresh token');
    }
    const userId = Number(decoded.sub);
    const key = `refresh:${userId}:${decoded.jti}`;
    const consumed = await this.redis.getDel(key);
    if (!consumed) {
      // Reuse detected: revoke all sessions for this user
      await this.revokeAllSessions(userId);
      throw Errors.unauthorized('TOKEN_REUSE_DETECTED', 'Refresh token reuse detected. All sessions revoked.');
    }
    await this.redis.sRem(`user_sessions:${userId}`, decoded.jti);

    const { rows } = await this.db.query<UserRow>(
      `SELECT u.u_id, u.u_f_name, u.u_l_name, u.u_phone, u.u_email, u.u_profile_image, u.u_role, u.u_status, sp.sr_id
       FROM users u LEFT JOIN service_provider sp ON sp.u_id = u.u_id
       WHERE u.u_id = $1 AND u.u_status = 'active'`,
      [userId]
    );
    if (rows.length === 0) {
      throw Errors.unauthorized('INVALID_REFRESH_TOKEN', 'User account is unavailable');
    }
    return this.issueTokens(rows[0]);
  }

  async logout(userId: number, refreshToken: string): Promise<void> {
    try {
      const decoded = jwt.verify(refreshToken, env.JWT_REFRESH_SECRET) as unknown as { sub: number; jti: string };
      if (Number(decoded.sub) === userId) {
        await this.redis.del(`refresh:${userId}:${decoded.jti}`);
        await this.redis.sRem(`user_sessions:${userId}`, decoded.jti);
      }
    } catch {
      // Idempotent logout
    }
  }

  async forgotPassword(identifier: string) {
    const { rows } = await this.db.query<{ u_id: number; u_email: string | null }>(
      `SELECT u_id, u_email FROM users WHERE u_phone = $1 OR u_email = $1`,
      [identifier]
    );
    if (rows.length > 0) {
      await this.issueOtp('reset_password', identifier, rows[0].u_email ?? null);
    }
    return { resend_after_seconds: env.OTP_RESEND_COOLDOWN_SECONDS };
  }

  async resetPassword(input: { identifier: string; code: string; new_password: string }) {
    await this.verifyAndConsumeOtp('reset_password', input.identifier, input.code);
    const passwordHash = await bcrypt.hash(input.new_password, 10);
    const { rows } = await this.db.query<{ u_id: number }>(
      `UPDATE users SET u_password_hash = $1, u_updated_at = NOW()
       WHERE u_phone = $2 OR u_email = $2
       RETURNING u_id`,
      [passwordHash, input.identifier]
    );
    if (rows.length === 0) {
      throw Errors.notFound('USER_NOT_FOUND', 'User not found');
    }
    await this.revokeAllSessions(Number(rows[0].u_id));
    return { reset: true };
  }
}
