// Unit tests for lib/core/utils/validators.dart
// Run: flutter test testing/flutter/unit/validators_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:san3a/core/constants/app_strings.dart';
import 'package:san3a/core/utils/validators.dart';

void main() {
  group('Validators.requiredField', () {
    test('returns error for null', () {
      expect(Validators.requiredField(null), AppStrings.requiredField);
    });
    test('returns error for empty and whitespace-only strings', () {
      expect(Validators.requiredField(''), AppStrings.requiredField);
      expect(Validators.requiredField('   '), AppStrings.requiredField);
    });
    test('returns null for a non-empty value', () {
      expect(Validators.requiredField('Ahmed'), isNull);
    });
  });

  group('Validators.isEmail', () {
    test('accepts common valid emails', () {
      for (final String e in <String>[
        'user@example.com',
        'first.last+tag@sub.domain.org',
        'a_b-c@my-site.co',
      ]) {
        expect(Validators.isEmail(e), isTrue, reason: e);
      }
    });
    test('rejects invalid emails', () {
      for (final String e in <String>[
        '',
        'plainaddress',
        '@missing-local.com',
        'user@',
        'user@domain',
        'user @example.com',
      ]) {
        expect(Validators.isEmail(e), isFalse, reason: e);
      }
    });
    test('trims surrounding whitespace', () {
      expect(Validators.isEmail('  user@example.com  '), isTrue);
    });
  });

  group('Validators.phone / normalizePhone', () {
    test('accepts all four Egyptian prefixes', () {
      for (final String p in <String>[
        '01012345678',
        '01112345678',
        '01212345678',
        '01512345678',
      ]) {
        expect(Validators.isPhone(p), isTrue, reason: p);
      }
    });
    test('accepts international +20 format after normalization', () {
      expect(Validators.isPhone('+201064634660'), isTrue);
      expect(Validators.isPhone('201012345678'), isTrue);
    });
    test('normalizes spaces, dashes and plus signs', () {
      expect(Validators.normalizePhone('+20 106-463-4660'), '01064634660');
    });
    test('rejects wrong length, wrong prefix and non-digits', () {
      for (final String p in <String>[
        '0101234567', // 10 digits
        '010123456789', // 12 digits
        '01312345678', // invalid prefix 013
        'abcdefghijk',
      ]) {
        expect(Validators.isPhone(p), isFalse, reason: p);
      }
    });
    test('phone validator returns the localized error message', () {
      expect(Validators.phone('123'), AppStrings.invalidPhone);
      expect(Validators.phone(''), AppStrings.requiredField);
      expect(Validators.phone('01012345678'), isNull);
    });
  });

  group('Validators.nationalId', () {
    test('accepts 14 digits starting with 2 or 3', () {
      expect(Validators.nationalId('29801011234567'), isNull);
      expect(Validators.nationalId('30001011234567'), isNull);
    });
    test('rejects wrong start digit, length or letters', () {
      expect(Validators.nationalId('19801011234567'), AppStrings.invalidNationalId);
      expect(Validators.nationalId('2980101123456'), AppStrings.invalidNationalId);
      expect(Validators.nationalId('2980101123456a'), AppStrings.invalidNationalId);
    });
  });

  group('Validators.password', () {
    test('rejects empty, short and letter-only/digit-only passwords', () {
      expect(Validators.password(''), AppStrings.requiredField);
      expect(Validators.password('Ab1'), AppStrings.shortPassword);
      expect(Validators.password('abcdefgh'), AppStrings.weakPassword);
      expect(Validators.password('12345678'), AppStrings.weakPassword);
    });
    test('accepts a password with letters and digits, length >= 8', () {
      expect(Validators.password('Passw0rd'), isNull);
      expect(Validators.password('a1b2c3d4'), isNull);
    });
  });

  group('Validators.confirmPassword', () {
    test('rejects empty and mismatching values', () {
      expect(Validators.confirmPassword('', 'Passw0rd'), AppStrings.requiredField);
      expect(
        Validators.confirmPassword('Other123', 'Passw0rd'),
        AppStrings.passwordsDontMatch,
      );
    });
    test('accepts an exact match', () {
      expect(Validators.confirmPassword('Passw0rd', 'Passw0rd'), isNull);
    });
  });

  group('Validators.fullName', () {
    test('rejects empty and names shorter than 3 characters', () {
      expect(Validators.fullName('  '), AppStrings.requiredField);
      expect(Validators.fullName('Ab'), AppStrings.shortName);
    });
    test('accepts names with 3+ characters', () {
      expect(Validators.fullName('Ali'), isNull);
      expect(Validators.fullName('  Ahmed Mohamed  '), isNull);
    });
  });

  group('Validators.emailOrPhone', () {
    test('accepts either a valid email or a valid phone', () {
      expect(Validators.emailOrPhone('user@example.com'), isNull);
      expect(Validators.emailOrPhone('01012345678'), isNull);
    });
    test('rejects garbage', () {
      expect(Validators.emailOrPhone('not-an-identifier'), AppStrings.invalidEmailOrPhone);
    });
  });
}
