import 'package:flutter/foundation.dart';

/// Mirrors the `users` table (customer / provider summary).
@immutable
class UserProfile {
  const UserProfile({
    required this.firstName,
    required this.lastName,
    required this.phone,
    required this.email,
    this.role = 'Customer',
    this.uId,
    this.srId,
    this.profileImage,
    this.srAvgRating,
    this.srTotalComJobs,
    this.srYearsOfEx,
    this.srIsOnline,
    this.srVerificationStatus,
  });

  final String firstName;
  final String lastName;
  final String phone;
  final String email;
  final String role;
  final int? uId;
  final int? srId;
  final String? profileImage;
  final double? srAvgRating;
  final int? srTotalComJobs;
  final int? srYearsOfEx;
  final bool? srIsOnline;
  final String? srVerificationStatus;

  String get fullName => '$firstName $lastName'.trim();

  String get initials {
    final String first = firstName.trim();
    final String last = lastName.trim();
    final String a = first.isEmpty ? '' : first[0];
    final String b = last.isEmpty ? '' : last[0];
    final String result = '$a$b'.toUpperCase();
    return result.isEmpty ? '?' : result;
  }

  factory UserProfile.fromUserJson(Map<String, dynamic> json) {
    final String first = (json['u_f_name'] as String? ?? '').trim();
    final String rawLast = (json['u_l_name'] as String? ?? '').trim();
    final String last = rawLast == '-' ? '' : rawLast;
    final String roleStr = (json['u_role'] as String? ?? 'customer').toLowerCase();
    return UserProfile(
      uId: (json['u_id'] as num?)?.toInt(),
      srId: (json['sr_id'] as num?)?.toInt(),
      firstName: first,
      lastName: last,
      phone: json['u_phone'] as String? ?? '',
      email: json['u_email'] as String? ?? '',
      role: roleStr == 'provider' ? 'Verified Service Provider' : 'Customer',
      profileImage: json['u_profile_image'] as String?,
      srAvgRating: (json['sr_avg_rating'] as num?)?.toDouble(),
      srTotalComJobs: (json['sr_total_com_jobs'] as num?)?.toInt(),
      srYearsOfEx: (json['sr_years_of_ex'] as num?)?.toInt(),
      srIsOnline: json['sr_is_online'] as bool?,
      srVerificationStatus: json['sr_verification_status'] as String?,
    );
  }

  UserProfile copyWith({
    String? firstName,
    String? lastName,
    String? phone,
    String? email,
    String? role,
    int? uId,
    int? srId,
    String? profileImage,
    double? srAvgRating,
    int? srTotalComJobs,
    int? srYearsOfEx,
    bool? srIsOnline,
    String? srVerificationStatus,
  }) {
    return UserProfile(
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      role: role ?? this.role,
      uId: uId ?? this.uId,
      srId: srId ?? this.srId,
      profileImage: profileImage ?? this.profileImage,
      srAvgRating: srAvgRating ?? this.srAvgRating,
      srTotalComJobs: srTotalComJobs ?? this.srTotalComJobs,
      srYearsOfEx: srYearsOfEx ?? this.srYearsOfEx,
      srIsOnline: srIsOnline ?? this.srIsOnline,
      srVerificationStatus: srVerificationStatus ?? this.srVerificationStatus,
    );
  }
}

/// Mirrors `favorite_provider` joined with `provider_services` & `service_provider`.
@immutable
class SavedProvider {
  const SavedProvider({
    required this.id,
    required this.name,
    required this.specialty,
    required this.area,
    required this.rating,
    required this.completedJobs,
    this.isAvailable = true,
    this.prsId,
    this.srId,
  });

  final String id;
  final String name;
  final String specialty;
  final String area;
  final double rating;
  final int completedJobs;
  final bool isAvailable;
  final int? prsId;
  final int? srId;

  factory SavedProvider.fromJson(Map<String, dynamic> json) {
    final String f = (json['u_f_name'] as String? ?? '').trim();
    final String rawL = (json['u_l_name'] as String? ?? '').trim();
    final String l = rawL == '-' ? '' : rawL;
    final int? sr = (json['sr_id'] as num?)?.toInt();
    final int? prs = (json['prs_id'] as num?)?.toInt();
    return SavedProvider(
      id: (sr ?? prs ?? '').toString(),
      srId: sr,
      prsId: prs,
      name: '$f $l'.trim(),
      specialty: json['se_name'] as String? ?? 'Craftsman',
      area: json['ad_area'] as String? ?? 'Beheira',
      rating: double.tryParse((json['sr_avg_rating'] ?? '4.8').toString()) ?? 4.8,
      completedJobs: (json['sr_total_com_jobs'] as num?)?.toInt() ?? 0,
      isAvailable: (json['sr_is_online'] as bool?) ?? true,
    );
  }
}

/// Mirrors the `addresses` table.
@immutable
class SavedAddress {
  const SavedAddress({
    required this.id,
    required this.label,
    required this.addressLine,
    required this.area,
    required this.city,
    this.adId,
    this.latitude,
    this.longitude,
  });

  final String id;
  final String label;
  final String addressLine;
  final String area;
  final String city;
  final int? adId;
  final double? latitude;
  final double? longitude;

  String get displaySummary {
    final List<String> parts = <String>[
      if (addressLine.isNotEmpty) addressLine,
      if (area.isNotEmpty) area,
      if (city.isNotEmpty) city,
    ];
    return parts.join(', ');
  }

  factory SavedAddress.fromJson(Map<String, dynamic> json) {
    final dynamic rawId = json['ad_id'];
    final int? idInt = rawId is num
        ? rawId.toInt()
        : int.tryParse((rawId ?? '').toString());
    return SavedAddress(
      id: (idInt ?? json['id'] ?? '').toString(),
      adId: idInt,
      label: (json['ad_label'] as String?) ?? 'Address',
      addressLine: (json['ad_address_line'] as String?) ?? '',
      area: (json['ad_area'] as String?) ?? '',
      city: (json['ad_city'] as String?) ?? '',
      latitude: double.tryParse((json['ad_latitude'] ?? '').toString()),
      longitude: double.tryParse((json['ad_longitude'] ?? '').toString()),
    );
  }
}
