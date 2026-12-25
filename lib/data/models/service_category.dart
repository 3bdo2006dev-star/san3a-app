import 'package:material_ui/material_ui.dart';

class ServiceCategory {
  const ServiceCategory({
    required this.id,
    required this.name,
    required this.icon,
    this.scId,
    this.slug,
    this.description,
  });

  final String id;
  final String name;
  final IconData icon;
  final int? scId;
  final String? slug;
  final String? description;

  factory ServiceCategory.fromJson(Map<String, dynamic> json) {
    final int? scId = (json['sc_id'] as num?)?.toInt();
    final String name = (json['sc_name'] as String? ?? 'Service').trim();
    final String rawIcon = (json['sc_icon'] as String? ?? name).toLowerCase();
    final String normalizedSlug = _slugFrom(rawIcon, name);

    return ServiceCategory(
      id: normalizedSlug,
      scId: scId,
      slug: normalizedSlug,
      name: name,
      description: json['sc_description'] as String?,
      icon: iconForSlug(normalizedSlug),
    );
  }

  static String _slugFrom(String rawIcon, String name) {
    final String combined = '$rawIcon ${name.toLowerCase()}';
    if (combined.contains('plumb')) return 'plumbing';
    if (combined.contains('electr')) return 'electrical';
    if (combined.contains('carpen')) return 'carpentry';
    if (combined.contains('paint')) return 'painting';
    if (combined.contains('ac') || combined.contains('air')) return 'ac_repair';
    if (combined.contains('clean')) return 'cleaning';
    return rawIcon.isNotEmpty ? rawIcon : 'plumbing';
  }

  static IconData iconForSlug(String slug) {
    switch (slug.toLowerCase()) {
      case 'plumbing':
        return Icons.plumbing_rounded;
      case 'electrical':
        return Icons.electrical_services_rounded;
      case 'carpentry':
        return Icons.carpenter_rounded;
      case 'painting':
        return Icons.format_paint_rounded;
      case 'ac':
      case 'ac_repair':
        return Icons.ac_unit_rounded;
      case 'cleaning':
        return Icons.cleaning_services_rounded;
      default:
        return Icons.home_repair_service_rounded;
    }
  }
}
