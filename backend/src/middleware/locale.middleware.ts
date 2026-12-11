import { NextFunction, Request, Response } from 'express';
import { resolveLocale } from '../utils/i18n';

export function localeMiddleware(req: Request, _res: Response, next: NextFunction): void {
  req.locale = resolveLocale(req.headers['accept-language']);
  next();
}
