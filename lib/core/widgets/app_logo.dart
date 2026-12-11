import 'package:flutter/material.dart';

import '../constants/app_assets.dart';
import '../constants/app_constants.dart';

/// SAN3A brand mark wrapped in a [Hero] so it animates smoothly from Splash to Auth.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = AppSizes.logoSm});

  static const String heroTag = 'san3a-logo';

  final double size;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;

    return Hero(
      tag: heroTag,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: colors.primaryContainer,
          borderRadius: BorderRadius.circular(size * 0.26),
          border: Border.all(
            color: colors.primary.withValues(alpha: 0.4),
            width: 1.5,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Image.asset(
          AppAssets.san3aLogo,
          fit: BoxFit.cover,
          errorBuilder: (
            BuildContext context,
            Object error,
            StackTrace? stackTrace,
          ) =>
              Icon(
            Icons.handyman_rounded,
            size: size * 0.55,
            color: colors.secondary,
          ),
        ),
      ),
    );
  }
}
