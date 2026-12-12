import 'package:flutter/foundation.dart';

@immutable
class PickedLocation {
  const PickedLocation({
    required this.latitude,
    required this.longitude,
    required this.addressLine,
    required this.area,
    required this.city,
    required this.formattedAddress,
    this.radiusKm,
  });

  final double latitude;
  final double longitude;
  final String addressLine;
  final String area;
  final String city;
  final String formattedAddress;
  final int? radiusKm;

  String get shortLabel {
    if (area.isNotEmpty && city.isNotEmpty && area != city) {
      return '$area, $city';
    }
    if (city.isNotEmpty) return city;
    if (area.isNotEmpty) return area;
    return formattedAddress;
  }

  PickedLocation copyWith({
    double? latitude,
    double? longitude,
    String? addressLine,
    String? area,
    String? city,
    String? formattedAddress,
    int? radiusKm,
  }) {
    return PickedLocation(
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      addressLine: addressLine ?? this.addressLine,
      area: area ?? this.area,
      city: city ?? this.city,
      formattedAddress: formattedAddress ?? this.formattedAddress,
      radiusKm: radiusKm ?? this.radiusKm,
    );
  }
}
