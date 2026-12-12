import 'package:dio/dio.dart';

import '../localization/app_localizations.dart';
import 'browser_geolocation.dart';
import 'picked_location.dart';

class GeocodingService {
  GeocodingService._() {
    _dio = Dio(
      BaseOptions(
        baseUrl: 'https://nominatim.openstreetmap.org',
        connectTimeout: const Duration(seconds: 6),
        receiveTimeout: const Duration(seconds: 6),
        headers: const <String, dynamic>{
          'Accept': 'application/json',
        },
      ),
    );
  }

  static final GeocodingService instance = GeocodingService._();

  static const double defaultLat = 31.184512;
  static const double defaultLng = 30.521044;

  late final Dio _dio;

  String get _lang => AppL10n.isAr ? 'ar' : 'en';

  Future<PickedLocation> getCurrentLocation({String? language}) async {
    final String lang = language ?? _lang;
    final (double, double)? coords = await getBrowserCoordinates();
    final double lat = coords?.$1 ?? defaultLat;
    final double lng = coords?.$2 ?? defaultLng;
    return reverseGeocode(lat, lng, language: lang);
  }

  Future<PickedLocation> reverseGeocode(
    double lat,
    double lng, {
    String? language,
  }) async {
    final String lang = language ?? _lang;
    try {
      final Response<dynamic> res = await _dio.get<dynamic>(
        '/reverse',
        queryParameters: <String, dynamic>{
          'format': 'jsonv2',
          'lat': lat.toStringAsFixed(6),
          'lon': lng.toStringAsFixed(6),
          'addressdetails': 1,
          'accept-language': lang,
        },
      );
      final dynamic body = res.data;
      if (body is Map<String, dynamic>) {
        return _fromNominatimMap(body, fallbackLat: lat, fallbackLng: lng);
      }
    } catch (_) {
      // Fall back to realistic local locality lookup when offline or rate-limited.
    }
    return _fallbackFromCoords(lat, lng, isAr: lang == 'ar');
  }

  Future<List<PickedLocation>> searchPlaces(
    String query, {
    String? language,
  }) async {
    final String trimmed = query.trim();
    if (trimmed.isEmpty) return const <PickedLocation>[];
    final String lang = language ?? _lang;
    try {
      final Response<dynamic> res = await _dio.get<dynamic>(
        '/search',
        queryParameters: <String, dynamic>{
          'format': 'jsonv2',
          'q': trimmed,
          'countrycodes': 'eg',
          'limit': 5,
          'addressdetails': 1,
          'accept-language': lang,
        },
      );
      final dynamic body = res.data;
      if (body is List) {
        return body
            .whereType<Map<dynamic, dynamic>>()
            .map((Map<dynamic, dynamic> raw) =>
                _fromNominatimMap(Map<String, dynamic>.from(raw)))
            .toList();
      }
    } catch (_) {
      // Ignore network errors and return local match if available.
    }
    return <PickedLocation>[
      PickedLocation(
        latitude: defaultLat,
        longitude: defaultLng,
        addressLine: trimmed,
        area: trimmed,
        city: lang == 'ar' ? 'البحيرة' : 'Beheira',
        formattedAddress:
            lang == 'ar' ? '$trimmed، البحيرة' : '$trimmed, Beheira',
      ),
    ];
  }

  PickedLocation _fromNominatimMap(
    Map<String, dynamic> map, {
    double? fallbackLat,
    double? fallbackLng,
  }) {
    final double lat = double.tryParse((map['lat'] ?? '').toString()) ??
        fallbackLat ??
        defaultLat;
    final double lng = double.tryParse((map['lon'] ?? '').toString()) ??
        fallbackLng ??
        defaultLng;

    final Map<String, dynamic> addr = map['address'] is Map
        ? Map<String, dynamic>.from(map['address'] as Map)
        : <String, dynamic>{};

    final String road = _firstNonEmpty(addr, const <String>[
      'road',
      'pedestrian',
      'residential',
      'suburb',
      'neighbourhood',
      'quarter',
      'hamlet',
    ]);
    final String house = (addr['house_number'] as String? ?? '').trim();
    final String street =
        house.isNotEmpty && road.isNotEmpty ? '$house $road' : road;

    final String area = _firstNonEmpty(addr, const <String>[
      'city_district',
      'town',
      'village',
      'suburb',
      'county',
      'city',
    ]);

    final String city = _firstNonEmpty(addr, const <String>[
      'state',
      'city',
      'governorate',
      'region',
    ]);

    final List<String> parts = <String>[];
    for (final String p in <String>[street, area, city]) {
      final String clean = p.trim();
      if (clean.isNotEmpty && !parts.contains(clean)) {
        parts.add(clean);
      }
    }

    String formatted = parts.join(AppL10n.isAr ? '، ' : ', ');
    if (formatted.isEmpty) {
      formatted = (map['display_name'] as String? ?? '').trim();
    }
    if (formatted.isEmpty) {
      return _fallbackFromCoords(lat, lng, isAr: AppL10n.isAr);
    }

    return PickedLocation(
      latitude: lat,
      longitude: lng,
      addressLine: street.isNotEmpty ? street : (area.isNotEmpty ? area : formatted),
      area: area.isNotEmpty ? area : (city.isNotEmpty ? city : 'Beheira'),
      city: city.isNotEmpty ? city : 'Beheira',
      formattedAddress: formatted,
    );
  }

  String _firstNonEmpty(Map<String, dynamic> map, List<String> keys) {
    for (final String k in keys) {
      final dynamic v = map[k];
      if (v is String && v.trim().isNotEmpty) return v.trim();
    }
    return '';
  }

  PickedLocation _fallbackFromCoords(
    double lat,
    double lng, {
    required bool isAr,
  }) {
    final List<_LocalitySeed> seeds = <_LocalitySeed>[
      _LocalitySeed(
        31.1845,
        30.5210,
        isAr ? 'شارع الثورة' : 'El-Thawra St',
        isAr ? 'المحمودية' : 'El-Mahmoudeya',
        isAr ? 'البحيرة' : 'Beheira',
      ),
      _LocalitySeed(
        31.0409,
        30.4698,
        isAr ? 'شارع الجمهورية' : 'El-Gomhoureya St',
        isAr ? 'دمنهور' : 'Damanhour',
        isAr ? 'البحيرة' : 'Beheira',
      ),
      _LocalitySeed(
        30.8833,
        30.6667,
        isAr ? 'شارع المحطة' : 'Station St',
        isAr ? 'إيتاي البارود' : 'Itay Al Barud',
        isAr ? 'البحيرة' : 'Beheira',
      ),
      _LocalitySeed(
        31.2001,
        29.9187,
        isAr ? 'طريق الكورنيش' : 'Corniche Rd',
        isAr ? 'محطة الرمل' : 'Raml Station',
        isAr ? 'الإسكندرية' : 'Alexandria',
      ),
      _LocalitySeed(
        30.0444,
        31.2357,
        isAr ? 'شارع التحرير' : 'El-Tahrir St',
        isAr ? 'الدقي' : 'Dokki',
        isAr ? 'القاهرة الكبرى' : 'Greater Cairo',
      ),
    ];

    _LocalitySeed best = seeds.first;
    double bestDist = double.infinity;
    for (final _LocalitySeed s in seeds) {
      final double d =
          (s.lat - lat) * (s.lat - lat) + (s.lng - lng) * (s.lng - lng);
      if (d < bestDist) {
        bestDist = d;
        best = s;
      }
    }

    final String sep = isAr ? '، ' : ', ';
    return PickedLocation(
      latitude: lat,
      longitude: lng,
      addressLine: best.street,
      area: best.area,
      city: best.city,
      formattedAddress: '${best.street}$sep${best.area}$sep${best.city}',
    );
  }
}

class _LocalitySeed {
  const _LocalitySeed(this.lat, this.lng, this.street, this.area, this.city);

  final double lat;
  final double lng;
  final String street;
  final String area;
  final String city;
}
