import { NextFunction, Request, Response } from 'express';
import jwt from 'jsonwebtoken';
import { env } from '../config/env';
import { Errors } from '../utils/errors';

export type UserRole = 'customer' | 'provider' | 'admin';

export interface AuthPayload {
  sub: number;
  role: UserRole;
  sr_id: number | null;
  jti: string;
}

declare global {
  namespace Express {
    interface Request {
      user?: AuthPayload;
      locale?: 'en' | 'ar';
    }
  }
}

export function verifyAccessToken(token: string): AuthPayload {
  const decoded = jwt.verify(token, env.JWT_ACCESS_SECRET) as unknown as {
    sub: number | string;
    role: UserRole;
    sr_id: number | null;
    jti: string;
  };
  return {
    sub: Number(decoded.sub),
    role: decoded.role,
    sr_id: decoded.sr_id !== null && decoded.sr_id !== undefined ? Number(decoded.sr_id) : null,
    jti: decoded.jti,
  };
}

export function authenticate(req: Request, _res: Response, next: NextFunction): void {
  const header = req.headers.authorization;
  if (!header || !header.startsWith('Bearer ')) {
    return next(Errors.unauthorized('UNAUTHORIZED', 'Missing or invalid Authorization header'));
  }
  const token = header.slice(7).trim();
  try {
    req.user = verifyAccessToken(token);
    next();
  } catch {
    next(Errors.unauthorized('TOKEN_INVALID', 'Invalid or expired access token'));
  }
}

export function requireRole(...roles: UserRole[]) {
  return (req: Request, _res: Response, next: NextFunction): void => {
    if (!req.user) {
      return next(Errors.unauthorized());
    }
    if (!roles.includes(req.user.role)) {
      return next(Errors.forbidden());
    }
    next();
  };
}
