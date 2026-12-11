import { Router } from 'express';
import { authenticate } from '../../middleware/auth.middleware';
import { authRateLimiter } from '../../middleware/rateLimit.middleware';
import { validateBody } from '../../middleware/validate.middleware';
import { t } from '../../utils/i18n';
import { sendSuccess } from '../../utils/response';
import {
  forgotPasswordSchema,
  loginSchema,
  otpResendSchema,
  otpVerifySchema,
  refreshSchema,
  registerSchema,
  resetPasswordSchema,
} from './auth.schemas';
import { AuthService } from './auth.service';

export function createAuthRouter(authService: AuthService): Router {
  const router = Router();

  router.post('/register', authRateLimiter, validateBody(registerSchema), async (req, res, next) => {
    try {
      const data = await authService.register(req.body);
      sendSuccess(res, data, t(req.locale ?? 'en', 'REGISTERED_OTP'), 201);
    } catch (err) {
      next(err);
    }
  });

  router.post('/otp/verify', authRateLimiter, validateBody(otpVerifySchema), async (req, res, next) => {
    try {
      const data = await authService.verifyOtp(req.body);
      sendSuccess(res, data, t(req.locale ?? 'en', 'OTP_VERIFIED'));
    } catch (err) {
      next(err);
    }
  });

  router.post('/otp/resend', authRateLimiter, validateBody(otpResendSchema), async (req, res, next) => {
    try {
      const data = await authService.resendOtp(req.body);
      sendSuccess(res, data, 'OTP sent');
    } catch (err) {
      next(err);
    }
  });

  router.post('/login', authRateLimiter, validateBody(loginSchema), async (req, res, next) => {
    try {
      const data = await authService.login(req.body);
      sendSuccess(res, data, t(req.locale ?? 'en', 'LOGIN_SUCCESS'));
    } catch (err) {
      next(err);
    }
  });

  router.post('/refresh', authRateLimiter, validateBody(refreshSchema), async (req, res, next) => {
    try {
      const data = await authService.refresh(req.body.refresh_token);
      sendSuccess(res, data, 'Token refreshed');
    } catch (err) {
      next(err);
    }
  });

  router.post('/logout', authenticate, validateBody(refreshSchema), async (req, res, next) => {
    try {
      await authService.logout(req.user!.sub, req.body.refresh_token);
      sendSuccess(res, null, t(req.locale ?? 'en', 'LOGOUT_SUCCESS'));
    } catch (err) {
      next(err);
    }
  });

  router.post('/password/forgot', authRateLimiter, validateBody(forgotPasswordSchema), async (req, res, next) => {
    try {
      const data = await authService.forgotPassword(req.body.identifier);
      sendSuccess(res, data, 'If the account exists, an OTP has been sent');
    } catch (err) {
      next(err);
    }
  });

  router.post('/password/reset', authRateLimiter, validateBody(resetPasswordSchema), async (req, res, next) => {
    try {
      const data = await authService.resetPassword(req.body);
      sendSuccess(res, data, t(req.locale ?? 'en', 'PASSWORD_RESET_SUCCESS'));
    } catch (err) {
      next(err);
    }
  });

  return router;
}
