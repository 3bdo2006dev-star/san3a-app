// Unit tests for JSON parsing / mapping in the data models.
// Run: flutter test testing/flutter/unit/models_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:san3a/core/location/egypt_governorates.dart';
import 'package:san3a/data/models/ai_models.dart';
import 'package:san3a/data/models/service_category.dart';
import 'package:san3a/data/models/technician.dart';

void main() {
  group('AiQuote.fromJson', () {
    test('parses a complete backend payload', () {
      final AiQuote q = AiQuote.fromJson(<String, dynamic>{
        'service_type': 'plumbing',
        'se_id': 1,
        'sc_id': 1,
        'service_name_en': 'Plumbing',
        'service_name_ar': 'سباكة',
        'predicted_hours': 1.5,
        'hours_low': 1.1,
        'hours_high': 2.0,
        'hourly_rate_egp': 160,
        'labor_egp': 240,
        'commission_egp': 36,
        'total_egp': 276,
        'total_low_egp': 200,
        'total_high_egp': 350,
        'pricing_source': 'python_ai',
        'source': 'python_ai',
      });
      expect(q.serviceType, 'plumbing');
      expect(q.totalEgp, 276);
      expect(q.recommendedFeeInt, 276);
      expect(q.rangeLabel(), '200 - 350 EGP');
      expect(q.rangeLabel(isArabic: true), '200 - 350 ج.م');
    });

    test('falls back to safe defaults for an empty payload', () {
      final AiQuote q = AiQuote.fromJson(<String, dynamic>{});
      expect(q.serviceType, 'electrical');
      expect(q.seId, 3);
      expect(q.totalEgp, 230);
      expect(q.source, 'ts_fallback');
    });
  });

  group('AiRecommendedTechnician', () {
    test('parses payload and computes match percent', () {
      final AiRecommendedTechnician t =
          AiRecommendedTechnician.fromJson(<String, dynamic>{
        'sr_id': 12,
        'u_id': 30,
        'technician_id': '12',
        'technician_name': 'Hassan Ali',
        'service_type': 'plumbing',
        'n_jobs': 40,
        'avg_rating': 4.6,
        'avg_price': 260,
        'avg_response': 11,
        'score': 0.876,
        'price_from': 200,
        'price_to': 300,
      });
      expect(t.technicianName, 'Hassan Ali');
      expect(t.matchPercent, 88);
      final Technician mapped = t.toTechnician(seId: 1, profession: 'Plumber');
      expect(mapped.name, 'Hassan Ali');
      expect(mapped.categoryId, 'plumbing');
      expect(mapped.inspectionFee, 200);
      expect(mapped.completedJobs, 40);
    });

    test('clamps match percent into 1..99 and defaults empty payload', () {
      expect(AiRecommendedTechnician.fromJson(<String, dynamic>{'score': 0}).matchPercent, 1);
      expect(AiRecommendedTechnician.fromJson(<String, dynamic>{'score': 5}).matchPercent, 99);
      final AiRecommendedTechnician t = AiRecommendedTechnician.fromJson(<String, dynamic>{});
      expect(t.technicianName, 'Technician');
      expect(t.avgRating, 4.5);
    });
  });

  group('AiDiagnosisResult.fromJson', () {
    test('parses nested diagnosis, quote and recommendations', () {
      final AiDiagnosisResult r = AiDiagnosisResult.fromJson(<String, dynamic>{
        'diagnosis': <String, dynamic>{
          'service_type': 'ac_repair',
          'se_id': 6,
          'sc_id': 5,
          'service_name_en': 'AC Repair',
          'service_name_ar': 'صيانة تكييفات',
          'confidence': 0.82,
          'urgency': 'high',
          'advice_en': 'Turn off the AC.',
          'advice_ar': 'افصل التكييف.',
        },
        'quote': <String, dynamic>{'total_egp': 300, 'total_low_egp': 250, 'total_high_egp': 380},
        'recommendations': <dynamic>[
          <String, dynamic>{'technician_id': '5', 'technician_name': 'T', 'score': 0.5},
        ],
        'source': 'python_ai',
      });
      expect(r.serviceType, 'ac_repair');
      expect(r.isUrgent, isTrue);
      expect(r.quote.totalEgp, 300);
      expect(r.recommendations, hasLength(1));
      expect(r.source, 'python_ai');
    });

    test('survives a completely empty payload', () {
      final AiDiagnosisResult r = AiDiagnosisResult.fromJson(<String, dynamic>{});
      expect(r.serviceType, 'electrical');
      expect(r.urgency, 'normal');
      expect(r.recommendations, isEmpty);
    });
  });

  group('Technician.fromJson', () {
    test('maps backend JSON into a Technician', () {
      final Technician t = Technician.fromJson(<String, dynamic>{
        'sr_id': 7,
        'u_id': 9,
        'u_f_name': 'Ahmed',
        'u_l_name': 'Ali',
        'sr_avg_rating': '4.5',
        'total_reviews': 10,
        'sr_total_com_jobs': 25,
        'sr_is_online': true,
        'sr_verification_status': 'approved',
        'services': <dynamic>[
          <String, dynamic>{
            'se_name': 'Plumbing',
            'se_id': 1,
            'sc_id': 1,
            'prs_id': 3,
            'prs_price_from': '150',
          },
        ],
        'recent_reviews': <dynamic>[
          <String, dynamic>{
            'rev_id': 1,
            'u_f_name': 'Mona',
            'u_l_name': '-',
            'rev_rating': 4,
            'rev_comment': 'Good',
            'rev_created_at': '2026-01-01T10:00:00Z',
          },
        ],
      });
      expect(t.name, 'Ahmed Ali');
      expect(t.categoryId, 'plumbing');
      expect(t.profession, 'Plumbing');
      expect(t.rating, 4.5);
      expect(t.inspectionFee, 150);
      expect(t.isAvailable, isTrue);
      expect(t.completedJobs, 25);
      expect(t.recentReviews.single.reviewerName, 'Mona');
      expect(t.initials, 'AA');
    });

    test('uses fallbacks for an empty payload', () {
      final Technician t = Technician.fromJson(<String, dynamic>{});
      expect(t.name, 'Craftsman');
      expect(t.rating, 4.8);
      expect(t.categoryId, 'electrical');
    });

    test('derives category from profession when sc_id is absent', () {
      final Technician t = Technician.fromJson(<String, dynamic>{
        'profession': 'Cleaning specialist',
      });
      expect(t.categoryId, 'cleaning');
    });
  });

  group('ProviderReview.fromJson', () {
    test('treats "-" last name as empty and defaults missing fields', () {
      final ProviderReview r = ProviderReview.fromJson(<String, dynamic>{
        'rev_id': 3,
        'u_f_name': 'Sara',
        'u_l_name': '-',
        'rev_rating': 5,
      });
      expect(r.reviewerName, 'Sara');
      expect(r.rating, 5);
      expect(r.initial, 'S');
      final ProviderReview empty = ProviderReview.fromJson(<String, dynamic>{});
      expect(empty.reviewerName, 'Customer');
    });
  });

  group('ServiceCategory.fromJson', () {
    test('maps sc_name/sc_icon to slug and icon', () {
      final ServiceCategory c = ServiceCategory.fromJson(<String, dynamic>{
        'sc_id': 1,
        'sc_name': 'Plumbing',
        'sc_icon': 'plumbing',
      });
      expect(c.id, 'plumbing');
      expect(c.scId, 1);
    });
    test('defaults unknown payload to Service name', () {
      final ServiceCategory c = ServiceCategory.fromJson(<String, dynamic>{});
      expect(c.name, 'Service');
      expect(c.id, isNotEmpty);
    });
  });

  group('EgyptGovernorates', () {
    test('contains the 27 Egyptian governorates', () {
      expect(EgyptGovernorates.all, hasLength(27));
    });
    test('finds by English name, Arabic name, or substring', () {
      expect(EgyptGovernorates.findByName('Cairo').id, 'cairo');
      expect(EgyptGovernorates.findByName('القاهرة').id, 'cairo');
      expect(EgyptGovernorates.findByName('Sohag').id, 'sohag');
      expect(EgyptGovernorates.findByName('beheira governorate').id, 'beheira');
    });
    test('falls back to the first governorate for null/unknown input', () {
      expect(EgyptGovernorates.findByName(null).id, EgyptGovernorates.all.first.id);
      expect(EgyptGovernorates.findByName('Atlantis').id, EgyptGovernorates.all.first.id);
    });
  });
}
