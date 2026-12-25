import 'package:material_ui/material_ui.dart';

class OnboardingItem {
  const OnboardingItem({
    required this.title,
    required this.description,
    required this.icon,
    this.imageAsset,
  });

  final String title;
  final String description;
  final IconData icon;
  final String? imageAsset;
}
