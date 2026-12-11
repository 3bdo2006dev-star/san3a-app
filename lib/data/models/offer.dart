import 'package:flutter/widgets.dart';

class Offer {
  const Offer({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    this.categoryId,
  });

  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
  final String? categoryId;
}
