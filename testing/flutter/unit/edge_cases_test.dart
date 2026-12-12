// Edge-case / defect-hunting tests. Failures here are documented as bug reports.
// Run: flutter test testing/flutter/unit/edge_cases_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:san3a/data/models/service_category.dart';
import 'package:san3a/data/models/technician.dart';

void main() {
  group('ServiceCategory slug mapping', () {
    test('EC-01: a category whose name merely contains "ac" must not map to AC repair', () {
      // "Package delivery" contains the letters "ac" inside "Package".
      final ServiceCategory c = ServiceCategory.fromJson(<String, dynamic>{
        'sc_id': 6,
        'sc_name': 'Package delivery',
        'sc_icon': 'delivery',
      });
      expect(c.id, isNot('ac_repair'));
    });

    test('EC-02: explicit icon slug wins over fuzzy name matching', () {
      final ServiceCategory c = ServiceCategory.fromJson(<String, dynamic>{
        'sc_name': 'Cleaning',
        'sc_icon': 'cleaning',
      });
      expect(c.id, 'cleaning');
    });
  });

  group('Technician verified flag', () {
    test('EC-03: backend status "verified" should count as verified', () {
      // The backend accepts sr_verification_status IN ('approved','verified'),
      // so the app must treat both as verified.
      final Technician t = Technician.fromJson(<String, dynamic>{
        'sr_id': 1,
        'u_f_name': 'A',
        'u_l_name': 'B',
        'sr_verification_status': 'verified',
      });
      expect(t.isVerified, isTrue);
    });

    test('EC-04: status "pending" must not count as verified', () {
      final Technician t = Technician.fromJson(<String, dynamic>{
        'sr_id': 2,
        'sr_verification_status': 'pending',
      });
      expect(t.isVerified, isFalse);
    });
  });
}
