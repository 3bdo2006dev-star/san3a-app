import 'package:material_ui/material_ui.dart';

import 'service_category.dart';

class HomeService {
  const HomeService({
    required this.id,
    required this.name,
    required this.description,
    required this.icon,
    required this.minPrice,
    required this.maxPrice,
    this.categoryId = 'plumbing',
    this.seId,
    this.scId,
    this.estimatedDuration = 60,
    this.pricingType = 'fixed',
  });

  final String id;
  final String name;
  final String description;
  final IconData icon;
  final int minPrice;
  final int maxPrice;
  final String categoryId;
  final int? seId;
  final int? scId;
  final int estimatedDuration;
  final String pricingType;

  String get estimate => '$minPrice–$maxPrice EGP';

  factory HomeService.fromJson(
    Map<String, dynamic> json, {
    String? categorySlug,
  }) {
    final int? seId = (json['se_id'] as num?)?.toInt();
    final int? scId = (json['sc_id'] as num?)?.toInt();
    final String name = (json['se_name'] as String? ?? 'Service').trim();
    final double base =
        double.tryParse((json['se_base_price'] ?? '200').toString()) ?? 200;
    final int minP = base.round();
    final int maxP = (base * 1.5).round();
    final String cat = categorySlug ?? _inferCategory(name, scId);

    return HomeService(
      id: (seId ?? name).toString(),
      seId: seId,
      scId: scId,
      name: name,
      description: (json['se_description'] as String?) ?? '',
      icon: ServiceCategory.iconForSlug(cat),
      minPrice: minP,
      maxPrice: maxP > minP ? maxP : minP + 50,
      categoryId: cat,
      estimatedDuration: (json['se_estimated_duration'] as num?)?.toInt() ?? 60,
      pricingType: (json['se_pricing_type'] as String?) ?? 'fixed',
    );
  }

  static String _inferCategory(String name, int? scId) {
    final String lower = name.toLowerCase();
    if (lower.contains('plumb') ||
        lower.contains('leak') ||
        lower.contains('pipe')) {
      return 'plumbing';
    }
    if (lower.contains('electr') ||
        lower.contains('fan') ||
        lower.contains('outlet')) {
      return 'electrical';
    }
    if (lower.contains('carpen') ||
        lower.contains('door') ||
        lower.contains('furniture')) {
      return 'carpentry';
    }
    if (lower.contains('paint')) return 'painting';
    if (lower.contains('ac ') || lower.contains('ac_')) return 'ac_repair';
    if (lower.contains('clean')) return 'cleaning';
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
}
