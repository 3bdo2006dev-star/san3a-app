import '../constants/app_strings.dart';

/// Pure UI-side form validators (no backend involved).
abstract final class Validators {
  static final RegExp _emailRegex = RegExp(r'^[\w.+-]+@[\w-]+\.[\w.-]+$');

  /// Egyptian mobile: 010 / 011 / 012 / 015 + 8 digits.
  static final RegExp _phoneRegex = RegExp(r'^01[0125][0-9]{8}$');

  /// Egyptian National ID: 14 digits starting with 2 or 3.
  static final RegExp _nationalIdRegex = RegExp(r'^[23][0-9]{13}$');

  static bool isEmail(String value) => _emailRegex.hasMatch(value.trim());

  static bool isPhone(String value) =>
      _phoneRegex.hasMatch(normalizePhone(value));

  static String normalizePhone(String raw) {
    final String digits = raw.replaceAll(RegExp(r'[\s\-\+]'), '');
    if (digits.startsWith('20') && digits.length == 12) {
      return digits.substring(1);
    }
    return digits;
  }

  static String? requiredField(String? value) {
    if (value == null || value.trim().isEmpty) return AppStrings.requiredField;
    return null;
  }

  static String? fullName(String? value) {
    final String? empty = requiredField(value);
    if (empty != null) return empty;
    if (value!.trim().length < 3) return AppStrings.shortName;
    return null;
  }

  static String? email(String? value) {
    final String? empty = requiredField(value);
    if (empty != null) return empty;
    if (!isEmail(value!)) return AppStrings.invalidEmail;
    return null;
  }

  static String? phone(String? value) {
    final String? empty = requiredField(value);
    if (empty != null) return empty;
    if (!isPhone(value!)) return AppStrings.invalidPhone;
    return null;
  }

  static String? emailOrPhone(String? value) {
    final String? empty = requiredField(value);
    if (empty != null) return empty;
    if (!isEmail(value!) && !isPhone(value)) {
      return AppStrings.invalidEmailOrPhone;
    }
    return null;
  }

  static String? nationalId(String? value) {
    final String? empty = requiredField(value);
    if (empty != null) return empty;
    if (!_nationalIdRegex.hasMatch(value!.trim())) {
      return AppStrings.invalidNationalId;
    }
    return null;
  }

  static String? password(String? value) {
    final String? empty = requiredField(value);
    if (empty != null) return empty;
    if (value!.length < 8) return AppStrings.shortPassword;
    final bool hasLetter = value.contains(RegExp(r'[A-Za-z]'));
    final bool hasDigit = value.contains(RegExp(r'[0-9]'));
    if (!hasLetter || !hasDigit) return AppStrings.weakPassword;
    return null;
  }

  static String? confirmPassword(String? value, String original) {
    final String? empty = requiredField(value);
    if (empty != null) return empty;
    if (value != original) return AppStrings.passwordsDontMatch;
    return null;
  }
}
