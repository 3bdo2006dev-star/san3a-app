class ProviderReview {
  const ProviderReview({
    required this.id,
    required this.reviewerName,
    required this.rating,
    required this.comment,
    required this.createdAt,
  });

  final String id;
  final String reviewerName;
  final int rating;
  final String comment;
  final DateTime createdAt;

  String get initial => reviewerName.trim().isNotEmpty
      ? reviewerName.trim()[0].toUpperCase()
      : 'U';

  factory ProviderReview.fromJson(Map<String, dynamic> json) {
    final String f = (json['u_f_name'] as String? ?? '').trim();
    final String rawL = (json['u_l_name'] as String? ?? '').trim();
    final String l = rawL == '-' ? '' : rawL;
    final String full = (json['reviewer_name'] as String?) ?? '$f $l'.trim();
    return ProviderReview(
      id: (json['rev_id'] ?? '').toString(),
      reviewerName: full.isNotEmpty ? full : 'Customer',
      rating: (json['rev_rating'] as num?)?.toInt() ?? 5,
      comment: (json['rev_comment'] as String?) ?? '',
      createdAt: DateTime.tryParse((json['rev_created_at'] ?? '').toString()) ??
          DateTime.now(),
    );
  }
}

class Technician {
  const Technician({
    required this.id,
    required this.name,
    required this.categoryId,
    required this.profession,
    required this.rating,
    required this.reviewCount,
    required this.distanceKm,
    required this.inspectionFee,
    required this.isVerified,
    required this.isAvailable,
    this.area = 'Cairo',
    this.completedJobs = 85,
    this.bio =
        'Verified local craftsman with transparent pricing and on-time visits.',
    this.srId,
    this.uId,
    this.seId,
    this.prsId,
    this.yearsOfEx = 5,
    this.profileImage,
    this.portfolioUrls = const <String>[],
    this.recentReviews = const <ProviderReview>[],
  });

  final String id;
  final String name;
  final String categoryId;
  final String profession;
  final double rating;
  final int reviewCount;
  final double distanceKm;
  final int inspectionFee;
  final bool isVerified;
  final bool isAvailable;
  final String area;
  final int completedJobs;
  final String bio;
  final int? srId;
  final int? uId;
  final int? seId;
  final int? prsId;
  final int yearsOfEx;
  final String? profileImage;
  final List<String> portfolioUrls;
  final List<ProviderReview> recentReviews;

  String get initials => name
      .trim()
      .split(RegExp(r'\s+'))
      .where((String part) => part.isNotEmpty)
      .take(2)
      .map((String part) => part.substring(0, 1).toUpperCase())
      .join();

  factory Technician.fromJson(
    Map<String, dynamic> json, {
    String? fallbackCategoryId,
  }) {
    final int? srId = (json['sr_id'] as num?)?.toInt();
    final int? uId = (json['u_id'] as num?)?.toInt();
    final String f = (json['u_f_name'] as String? ?? '').trim();
    final String rawL = (json['u_l_name'] as String? ?? '').trim();
    final String l = rawL == '-' ? '' : rawL;
    final String fullName =
        ((json['full_name'] as String?) ?? '$f $l').trim().replaceAll(' -', '');

    final Map<String, dynamic>? primary =
        json['primary_service'] is Map<String, dynamic>
            ? json['primary_service'] as Map<String, dynamic>
            : null;
    final List<dynamic>? servicesList = json['services'] as List<dynamic>?;
    final Map<String, dynamic>? firstService =
        (servicesList != null && servicesList.isNotEmpty && servicesList.first is Map)
            ? Map<String, dynamic>.from(servicesList.first as Map)
            : primary;

    final String profession = (firstService?['se_name'] as String?) ??
        (json['profession'] as String?) ??
        'Technician';
    final int? seId = (firstService?['se_id'] as num?)?.toInt();
    final int? prsId = (firstService?['prs_id'] as num?)?.toInt();
    final int fee = (double.tryParse(
              (firstService?['prs_price_from'] ?? json['inspection_fee'] ?? '150')
                  .toString(),
            ) ??
            150)
        .round();

    final String catId =
        fallbackCategoryId ?? _categoryFromScIdOrName(firstService, profession);

    final List<String> portfolio = (json['portfolio'] as List<dynamic>? ?? <dynamic>[])
        .map((dynamic e) => e.toString())
        .toList();

    final List<ProviderReview> recent =
        (json['recent_reviews'] as List<dynamic>? ?? <dynamic>[])
            .whereType<Map<dynamic, dynamic>>()
            .map(
              (Map<dynamic, dynamic> r) =>
                  ProviderReview.fromJson(Map<String, dynamic>.from(r)),
            )
            .toList();

    return Technician(
      id: (srId ?? json['id'] ?? '').toString(),
      srId: srId,
      uId: uId,
      seId: seId,
      prsId: prsId,
      name: fullName.isNotEmpty ? fullName : 'Craftsman',
      categoryId: catId,
      profession: profession,
      rating: double.tryParse((json['sr_avg_rating'] ?? '4.8').toString()) ?? 4.8,
      reviewCount: (json['total_reviews'] as num?)?.toInt() ?? recent.length,
      distanceKm: double.tryParse((json['distance_km'] ?? '2.0').toString()) ?? 2.0,
      inspectionFee: fee,
      isVerified: (json['sr_verification_status'] as String? ?? 'approved') ==
          'approved',
      isAvailable: (json['sr_is_online'] as bool?) ?? true,
      area: (json['area'] as String?) ?? 'El-Mahmoudeya, Beheira',
      completedJobs: (json['sr_total_com_jobs'] as num?)?.toInt() ?? 0,
      yearsOfEx: (json['sr_years_of_ex'] as num?)?.toInt() ?? 5,
      profileImage: json['u_profile_image'] as String?,
      bio: (json['sr_bio'] as String?)?.isNotEmpty == true
          ? json['sr_bio'] as String
          : 'Verified local craftsman with transparent pricing and on-time visits.',
      portfolioUrls: portfolio,
      recentReviews: recent,
    );
  }

  static String _categoryFromScIdOrName(
    Map<String, dynamic>? service,
    String profession,
  ) {
    final int? scId = (service?['sc_id'] as num?)?.toInt();
    if (scId != null) {
      return switch (scId) {
        1 => 'plumbing',
        2 => 'electrical',
        3 => 'carpentry',
        4 => 'painting',
        5 => 'ac_repair',
        6 => 'cleaning',
        _ => 'electrical',
      };
    }
    final String lower = profession.toLowerCase();
    if (lower.contains('plumb')) return 'plumbing';
    if (lower.contains('electr')) return 'electrical';
    if (lower.contains('carpen')) return 'carpentry';
    if (lower.contains('paint')) return 'painting';
    if (lower.contains('ac')) return 'ac_repair';
    if (lower.contains('clean')) return 'cleaning';
    return 'electrical';
  }
}
