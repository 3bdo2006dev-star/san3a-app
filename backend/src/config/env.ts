import dotenv from 'dotenv';
import { z } from 'zod';

dotenv.config();

const envSchema = z.object({
  NODE_ENV: z.enum(['development', 'test', 'production']).default('development'),
  PORT: z.coerce.number().int().positive().default(3000),
  CORS_ORIGIN: z.string().default('*'),
  DATABASE_URL: z.string().min(1).default('postgresql://hirafy:hirafy_dev_password@localhost:5432/hirafy_db'),
  REDIS_URL: z.string().min(1).default('redis://localhost:6379'),
  USE_IN_MEMORY_REDIS: z
    .string()
    .optional()
    .transform((v) => (v !== undefined ? v === 'true' : process.env.VERCEL === '1')),
  AUTO_MIGRATE_DB: z
    .string()
    .optional()
    .transform((v) => v !== 'false'),
  JWT_ACCESS_SECRET: z.string().min(16).default('dev_access_secret_minimum_32_characters_long'),
  JWT_REFRESH_SECRET: z.string().min(16).default('dev_refresh_secret_minimum_32_characters_long'),
  JWT_ACCESS_EXPIRES_IN: z.string().default('15m'),
  JWT_REFRESH_EXPIRES_IN: z.string().default('30d'),
  OTP_HMAC_SECRET: z.string().min(16).default('dev_otp_hmac_secret_minimum_32_characters'),
  OTP_TTL_SECONDS: z.coerce.number().int().positive().default(300),
  OTP_RESEND_COOLDOWN_SECONDS: z.coerce.number().int().positive().default(45),
  OTP_MAX_ATTEMPTS: z.coerce.number().int().positive().default(5),
  OTP_DEV_FIXED_CODE: z.string().optional().default(''),
  STORAGE_DRIVER: z.enum(['local']).default('local'),
  STORAGE_LOCAL_DIR: z
    .string()
    .default(process.env.VERCEL === '1' ? '/tmp/san3a-storage' : './storage'),
  MAX_UPLOAD_SIZE_BYTES: z.coerce.number().int().positive().default(10 * 1024 * 1024),
  PAYMENT_GATEWAY: z.enum(['sandbox']).default('sandbox'),
  PAYMENT_WEBHOOK_SECRET: z.string().min(8).default('dev_webhook_hmac_secret'),
  FCM_ENABLED: z
    .string()
    .optional()
    .transform((v) => v === 'true'),
  AI_SERVICE_URL: z
    .string()
    .default('http://localhost:8001')
    .transform((v) => (/^https?:\/\//i.test(v) ? v : `http://${v}`)),
  AI_INTERNAL_API_KEY: z.string().min(4).default('san3a_internal_ai_key'),
  SMTP_HOST: z.string().default('smtp.gmail.com'),
  SMTP_PORT: z.coerce.number().int().positive().default(465),
  SMTP_USER: z.string().optional().default(''),
  SMTP_PASS: z.string().optional().default(''),
  SMTP_FROM: z.string().optional().default('San3a App <no-reply@san3a.app>'),
  AUTO_VERIFY_ON_REGISTER: z
    .string()
    .optional()
    .transform((v) => (v !== undefined ? v === 'true' : process.env.VERCEL === '1')),
});

const parsed = envSchema.safeParse(process.env);
if (!parsed.success) {
  console.error('Invalid environment configuration:', parsed.error.flatten().fieldErrors);
  process.exit(1);
}

export const env = parsed.data;
