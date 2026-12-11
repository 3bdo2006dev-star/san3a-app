import { z } from 'zod';

export const registerSchema = z
  .object({
    role: z.enum(['customer', 'provider']),
    full_name: z.string().trim().min(2).max(200),
    phone: z.string().trim().min(7).max(20).optional().nullable(),
    email: z.string().trim().email().max(255).optional().nullable(),
    password: z.string().min(8).max(128),
  })
  .strict()
  .refine((d) => Boolean(d.phone || d.email), {
    message: 'Phone number or email is required',
    path: ['phone'],
  });

export const otpVerifySchema = z
  .object({
    target: z.string().trim().min(4).max(255),
    code: z.string().trim().regex(/^\d{4}$/, 'OTP must be a 4-digit code'),
    purpose: z.enum(['verify_account', 'reset_password']).default('verify_account'),
  })
  .strict();

export const otpResendSchema = z
  .object({
    target: z.string().trim().min(4).max(255),
    purpose: z.enum(['verify_account', 'reset_password']).default('verify_account'),
  })
  .strict();

export const loginSchema = z
  .object({
    identifier: z.string().trim().min(4).max(255),
    password: z.string().min(1).max(128),
  })
  .strict();

export const refreshSchema = z
  .object({
    refresh_token: z.string().min(10),
  })
  .strict();

export const forgotPasswordSchema = z
  .object({
    identifier: z.string().trim().min(4).max(255),
  })
  .strict();

export const resetPasswordSchema = z
  .object({
    identifier: z.string().trim().min(4).max(255),
    code: z.string().trim().regex(/^\d{4}$/, 'OTP must be a 4-digit code'),
    new_password: z.string().min(8).max(128),
  })
  .strict();
