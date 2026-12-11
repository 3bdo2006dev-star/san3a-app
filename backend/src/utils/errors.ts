export class AppError extends Error {
  constructor(
    public readonly statusCode: number,
    public readonly code: string,
    message: string,
    public readonly details?: Array<{ field?: string; message: string }>
  ) {
    super(message);
    this.name = 'AppError';
  }
}

export const Errors = {
  badRequest: (code: string, message: string, details?: Array<{ field?: string; message: string }>) =>
    new AppError(400, code, message, details),
  unauthorized: (code = 'UNAUTHORIZED', message = 'Authentication required') =>
    new AppError(401, code, message),
  forbidden: (code = 'FORBIDDEN', message = 'You do not have permission to perform this action') =>
    new AppError(403, code, message),
  notFound: (code = 'NOT_FOUND', message = 'Resource not found') => new AppError(404, code, message),
  conflict: (code: string, message: string) => new AppError(409, code, message),
  unprocessable: (code: string, message: string, details?: Array<{ field?: string; message: string }>) =>
    new AppError(422, code, message, details),
  tooManyRequests: (code = 'RATE_LIMITED', message = 'Too many requests, please try again later') =>
    new AppError(429, code, message),
};
