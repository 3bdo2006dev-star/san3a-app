import { NextFunction, Request, Response } from 'express';
import { MulterError } from 'multer';
import { logger } from '../config/logger';
import { AppError } from '../utils/errors';

export function errorMiddleware(err: unknown, req: Request, res: Response, _next: NextFunction): void {
  if (err instanceof AppError) {
    res.status(err.statusCode).json({
      success: false,
      error: {
        code: err.code,
        message: err.message,
        ...(err.details ? { details: err.details } : {}),
      },
    });
    return;
  }

  if (err instanceof MulterError) {
    const status = err.code === 'LIMIT_FILE_SIZE' ? 413 : 400;
    res.status(status).json({
      success: false,
      error: {
        code: err.code === 'LIMIT_FILE_SIZE' ? 'FILE_TOO_LARGE' : 'UPLOAD_ERROR',
        message: err.message,
      },
    });
    return;
  }

  const pgErr = err as { code?: string; detail?: string; constraint?: string };
  if (pgErr?.code === '23505') {
    res.status(409).json({
      success: false,
      error: {
        code: 'DUPLICATE_RESOURCE',
        message: 'A record with this unique value already exists',
      },
    });
    return;
  }
  if (pgErr?.code === '23503') {
    res.status(409).json({
      success: false,
      error: {
        code: 'REFERENTIAL_INTEGRITY_ERROR',
        message: 'Operation violates a related record reference',
      },
    });
    return;
  }
  if (pgErr?.code === '23514') {
    res.status(422).json({
      success: false,
      error: {
        code: 'CONSTRAINT_VIOLATION',
        message: 'Input violates a database validation rule',
      },
    });
    return;
  }
  if (pgErr?.code === '23502') {
    res.status(422).json({
      success: false,
      error: {
        code: 'MISSING_REQUIRED_FIELD',
        message: 'A required database field is missing',
      },
    });
    return;
  }
  if (pgErr?.code === '22P02') {
    res.status(400).json({
      success: false,
      error: {
        code: 'INVALID_INPUT_SYNTAX',
        message: 'Invalid identifier or value format',
      },
    });
    return;
  }

  logger.error({ err, path: req.path, method: req.method }, 'Unhandled server error');
  res.status(500).json({
    success: false,
    error: {
      code: 'INTERNAL_SERVER_ERROR',
      message: 'An unexpected error occurred',
    },
  });
}
