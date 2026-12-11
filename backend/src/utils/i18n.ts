export type Locale = 'en' | 'ar';

const messages: Record<Locale, Record<string, string>> = {
  en: {
    REGISTERED_OTP: 'Registration successful. Please verify your OTP.',
    OTP_VERIFIED: 'Account verified successfully.',
    LOGIN_SUCCESS: 'Logged in successfully.',
    LOGOUT_SUCCESS: 'Logged out successfully.',
    PASSWORD_RESET_SUCCESS: 'Password reset successfully.',
    INVALID_CREDENTIALS: 'Invalid phone/email or password.',
    ACCOUNT_NOT_VERIFIED: 'Account is not verified. Please verify OTP first.',
    ACCOUNT_SUSPENDED: 'Your account has been suspended.',
    FORBIDDEN: 'You do not have permission to perform this action.',
    NOT_FOUND: 'Resource not found.',
  },
  ar: {
    REGISTERED_OTP: 'تم التسجيل بنجاح. يرجى التحقق من رمز OTP.',
    OTP_VERIFIED: 'تم تفعيل الحساب بنجاح.',
    LOGIN_SUCCESS: 'تم تسجيل الدخول بنجاح.',
    LOGOUT_SUCCESS: 'تم تسجيل الخروج بنجاح.',
    PASSWORD_RESET_SUCCESS: 'تم إعادة تعيين كلمة المرور بنجاح.',
    INVALID_CREDENTIALS: 'بيانات الدخول غير صحيحة.',
    ACCOUNT_NOT_VERIFIED: 'الحساب غير مفعل. يرجى إدخال رمز التحقق أولاً.',
    ACCOUNT_SUSPENDED: 'تم إيقاف حسابك.',
    FORBIDDEN: 'ليس لديك صلاحية تنفيذ هذا الإجراء.',
    NOT_FOUND: 'العنصر غير موجود.',
  },
};

export function resolveLocale(headerValue?: string): Locale {
  if (!headerValue) return 'en';
  return headerValue.toLowerCase().startsWith('ar') ? 'ar' : 'en';
}

export function t(locale: Locale, key: string, fallback?: string): string {
  return messages[locale]?.[key] ?? messages.en[key] ?? fallback ?? key;
}
