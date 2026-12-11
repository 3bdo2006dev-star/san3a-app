import { Response } from 'express';
import { PaginationMeta } from './pagination';

export function sendSuccess<T>(
  res: Response,
  data: T,
  message = 'Operation completed successfully',
  statusCode = 200,
  meta?: PaginationMeta
): Response {
  const payload: Record<string, unknown> = {
    success: true,
    message,
    data,
  };
  if (meta) payload.meta = meta;
  return res.status(statusCode).json(payload);
}
