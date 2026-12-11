import nodemailer, { Transporter } from 'nodemailer';
import { env } from '../../config/env';
import { logger } from '../../config/logger';

let cachedTransporter: Transporter | null = null;

export function isEmailOtpConfigured(): boolean {
  return Boolean(env.SMTP_USER.trim() && env.SMTP_PASS.trim() && env.NODE_ENV !== 'test');
}

function getTransporter(): Transporter {
  if (!cachedTransporter) {
    cachedTransporter = nodemailer.createTransport({
      host: env.SMTP_HOST,
      port: env.SMTP_PORT,
      secure: env.SMTP_PORT === 465,
      auth: {
        user: env.SMTP_USER.trim(),
        pass: env.SMTP_PASS.trim(),
      },
    });
  }
  return cachedTransporter;
}

export async function sendOtpEmail(
  toEmail: string,
  code: string,
  purpose: 'verify_account' | 'reset_password'
): Promise<boolean> {
  if (!isEmailOtpConfigured() || !toEmail.trim()) {
    return false;
  }

  const isReset = purpose === 'reset_password';
  const subject = isReset
    ? 'San3a (صنعة) — Password Reset Code'
    : 'San3a (صنعة) — Account Verification Code';
  const titleAr = isReset ? 'إعادة تعيين كلمة المرور' : 'تأكيد حسابك في تطبيق صنعة';
  const titleEn = isReset ? 'Password Reset Verification' : 'Verify Your San3a Account';

  const html = `
    <div style="font-family: Arial, sans-serif; max-width: 480px; margin: auto; padding: 24px; border: 1px solid #e2e8f0; border-radius: 12px; background: #ffffff;">
      <h2 style="color: #0b2921; margin: 0 0 8px;">${titleEn}</h2>
      <h3 style="color: #0f766e; margin: 0 0 16px; direction: rtl;">${titleAr}</h3>
      <p style="color: #334155; font-size: 14px; line-height: 1.6;">
        Use the following 4-digit code to complete your request (valid for 5 minutes):<br/>
        استخدم الكود التالي لتفعيل حسابك (صالح لمدة 5 دقائق):
      </p>
      <div style="margin: 20px 0; padding: 14px; text-align: center; font-size: 32px; font-weight: bold; letter-spacing: 8px; color: #052e20; background: #ecfdf5; border: 1px dashed #10b981; border-radius: 10px;">
        ${code}
      </div>
      <p style="color: #64748b; font-size: 12px;">
        If you didn't request this code, you can safely ignore this email.
      </p>
    </div>
  `;

  try {
    await getTransporter().sendMail({
      from: env.SMTP_FROM || env.SMTP_USER,
      to: toEmail.trim(),
      subject,
      text: `Your San3a verification code is: ${code} (valid for 5 minutes).`,
      html,
    });
    logger.info({ toEmail: toEmail.trim(), purpose }, 'OTP email sent');
    return true;
  } catch (err) {
    logger.error({ err, toEmail, purpose }, 'Failed to send OTP email');
    return false;
  }
}
