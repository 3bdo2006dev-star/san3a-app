import '../../data/models/service_item.dart';
import '../../data/models/technician.dart';

class AiQuote {
  const AiQuote({
    required this.serviceType,
    required this.seId,
    required this.scId,
    required this.serviceNameEn,
    required this.serviceNameAr,
    required this.predictedHours,
    required this.hoursLow,
    required this.hoursHigh,
    required this.hourlyRateEgp,
    required this.laborEgp,
    required this.commissionEgp,
    required this.totalEgp,
    required this.totalLowEgp,
    required this.totalHighEgp,
    required this.pricingSource,
    required this.source,
  });

  final String serviceType;
  final int seId;
  final int scId;
  final String serviceNameEn;
  final String serviceNameAr;
  final double predictedHours;
  final double hoursLow;
  final double hoursHigh;
  final double hourlyRateEgp;
  final double laborEgp;
  final double commissionEgp;
  final double totalEgp;
  final double totalLowEgp;
  final double totalHighEgp;
  final String pricingSource;
  final String source;

  int get recommendedFeeInt => totalEgp.round();

  String rangeLabel({bool isArabic = false}) {
    final int lo = totalLowEgp.round();
    final int hi = totalHighEgp.round();
    return isArabic ? '$lo - $hi ج.م' : '$lo - $hi EGP';
  }

  factory AiQuote.fromJson(Map<String, dynamic> json) {
    return AiQuote(
      serviceType: (json['service_type'] as String?) ?? 'electrical',
      seId: (json['se_id'] as num?)?.toInt() ?? 3,
      scId: (json['sc_id'] as num?)?.toInt() ?? 2,
      serviceNameEn: (json['service_name_en'] as String?) ?? 'Service',
      serviceNameAr: (json['service_name_ar'] as String?) ?? 'خدمة',
      predictedHours: (json['predicted_hours'] as num?)?.toDouble() ?? 1.5,
      hoursLow: (json['hours_low'] as num?)?.toDouble() ?? 1.2,
      hoursHigh: (json['hours_high'] as num?)?.toDouble() ?? 2.0,
      hourlyRateEgp: (json['hourly_rate_egp'] as num?)?.toDouble() ?? 130,
      laborEgp: (json['labor_egp'] as num?)?.toDouble() ?? 200,
      commissionEgp: (json['commission_egp'] as num?)?.toDouble() ?? 30,
      totalEgp: (json['total_egp'] as num?)?.toDouble() ?? 230,
      totalLowEgp: (json['total_low_egp'] as num?)?.toDouble() ?? 190,
      totalHighEgp: (json['total_high_egp'] as num?)?.toDouble() ?? 290,
      pricingSource: (json['pricing_source'] as String?) ?? 'ai',
      source: (json['source'] as String?) ?? 'ts_fallback',
    );
  }
}

class AiRecommendedTechnician {
  const AiRecommendedTechnician({
    required this.srId,
    required this.uId,
    required this.technicianId,
    required this.technicianName,
    required this.avatarUrl,
    required this.isOnline,
    required this.serviceType,
    required this.governorate,
    required this.city,
    required this.area,
    required this.completedJobs,
    required this.avgRating,
    required this.avgPrice,
    required this.avgResponse,
    required this.score,
    this.priceFrom,
    this.priceTo,
  });

  final int? srId;
  final int? uId;
  final String technicianId;
  final String technicianName;
  final String? avatarUrl;
  final bool isOnline;
  final String serviceType;
  final String? governorate;
  final String? city;
  final String? area;
  final int completedJobs;
  final double avgRating;
  final double avgPrice;
  final double avgResponse;
  final double score;
  final double? priceFrom;
  final double? priceTo;

  int get matchPercent => (score * 100).round().clamp(1, 99);

  Technician toTechnician({int? seId, String? profession}) {
    return Technician(
      id: (srId ?? technicianId).toString(),
      srId: srId ?? int.tryParse(technicianId),
      uId: uId,
      seId: seId,
      name: technicianName,
      categoryId: serviceType,
      profession: profession ?? serviceType,
      rating: avgRating,
      reviewCount: completedJobs,
      distanceKm: 2.0,
      inspectionFee: (priceFrom ?? avgPrice).round(),
      isVerified: true,
      isAvailable: isOnline,
      area: area ?? city ?? governorate ?? 'Beheira',
      completedJobs: completedJobs,
      profileImage: avatarUrl,
    );
  }

  factory AiRecommendedTechnician.fromJson(Map<String, dynamic> json) {
    return AiRecommendedTechnician(
      srId: (json['sr_id'] as num?)?.toInt(),
      uId: (json['u_id'] as num?)?.toInt(),
      technicianId: (json['technician_id'] ?? '').toString(),
      technicianName: (json['technician_name'] as String?) ?? 'Technician',
      avatarUrl: json['avatar_url'] as String?,
      isOnline: (json['is_online'] as bool?) ?? false,
      serviceType: (json['service_type'] as String?) ?? 'electrical',
      governorate: json['governorate'] as String?,
      city: json['city'] as String?,
      area: json['area'] as String?,
      completedJobs: (json['n_jobs'] as num?)?.toInt() ?? 0,
      avgRating: (json['avg_rating'] as num?)?.toDouble() ?? 4.5,
      avgPrice: (json['avg_price'] as num?)?.toDouble() ?? 250,
      avgResponse: (json['avg_response'] as num?)?.toDouble() ?? 15,
      score: (json['score'] as num?)?.toDouble() ?? 0.75,
      priceFrom: (json['price_from'] as num?)?.toDouble(),
      priceTo: (json['price_to'] as num?)?.toDouble(),
    );
  }
}

class AiDiagnosisResult {
  const AiDiagnosisResult({
    required this.serviceType,
    required this.seId,
    required this.scId,
    required this.serviceNameEn,
    required this.serviceNameAr,
    required this.confidence,
    required this.urgency,
    required this.adviceEn,
    required this.adviceAr,
    required this.quote,
    required this.recommendations,
    required this.source,
  });

  final String serviceType;
  final int seId;
  final int scId;
  final String serviceNameEn;
  final String serviceNameAr;
  final double confidence;
  final String urgency;
  final String adviceEn;
  final String adviceAr;
  final AiQuote quote;
  final List<AiRecommendedTechnician> recommendations;
  final String source;

  bool get isUrgent => urgency == 'high';

  HomeService toHomeService() {
    return HomeService(
      id: seId.toString(),
      seId: seId,
      scId: scId,
      name: serviceNameEn,
      description: adviceEn,
      icon: HomeService.fromJson(<String, dynamic>{
        'se_id': seId,
        'sc_id': scId,
        'se_name': serviceNameEn,
      }).icon,
      minPrice: quote.totalLowEgp.round(),
      maxPrice: quote.totalHighEgp.round(),
      categoryId: serviceType,
    );
  }

  factory AiDiagnosisResult.fromJson(Map<String, dynamic> json) {
    final Map<String, dynamic> diag =
        (json['diagnosis'] as Map<String, dynamic>?) ?? <String, dynamic>{};
    final Map<String, dynamic> quoteJson =
        (json['quote'] as Map<String, dynamic>?) ?? <String, dynamic>{};
    final List<dynamic> rawRecs =
        (json['recommendations'] as List<dynamic>?) ?? <dynamic>[];

    return AiDiagnosisResult(
      serviceType: (diag['service_type'] as String?) ?? 'electrical',
      seId: (diag['se_id'] as num?)?.toInt() ?? 3,
      scId: (diag['sc_id'] as num?)?.toInt() ?? 2,
      serviceNameEn: (diag['service_name_en'] as String?) ?? 'Service',
      serviceNameAr: (diag['service_name_ar'] as String?) ?? 'خدمة',
      confidence: (diag['confidence'] as num?)?.toDouble() ?? 0.8,
      urgency: (diag['urgency'] as String?) ?? 'normal',
      adviceEn: (diag['advice_en'] as String?) ?? '',
      adviceAr: (diag['advice_ar'] as String?) ?? '',
      quote: AiQuote.fromJson(quoteJson),
      recommendations: rawRecs
          .whereType<Map<String, dynamic>>()
          .map(AiRecommendedTechnician.fromJson)
          .toList(),
      source: (json['source'] as String?) ?? 'ts_fallback',
    );
  }
}
