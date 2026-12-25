import 'package:material_ui/material_ui.dart';

import '../constants/app_constants.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Base pressable surface card built on the centralized theme tokens.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.color,
    this.borderColor,
    this.borderRadius,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final Color? borderColor;
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    final BorderRadius radius = borderRadius ?? AppRadius.lgAll;
    return Material(
      color: color ?? context.colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: borderColor ?? context.colors.outline),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// Service category tile card.
class ServiceCategoryCard extends StatelessWidget {
  const ServiceCategoryCard({
    super.key,
    required this.title,
    required this.icon,
    this.onTap,
    this.isSelected = false,
  });

  final String title;
  final IconData icon;
  final VoidCallback? onTap;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = context.colors;
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(
        vertical: AppSpacing.lg,
        horizontal: AppSpacing.md,
      ),
      color: isSelected ? scheme.primary.withValues(alpha: 0.15) : null,
      borderColor: isSelected ? scheme.primary : null,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: AppSizes.avatarMd,
            height: AppSizes.avatarMd,
            decoration: BoxDecoration(
              color: scheme.primary.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: scheme.primary, size: AppSizes.iconLg),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.textTheme.titleSmall,
          ),
        ],
      ),
    );
  }
}

/// Verified provider summary card with online badge and favorite toggle.
class ProviderCard extends StatelessWidget {
  const ProviderCard({
    super.key,
    required this.name,
    required this.profession,
    required this.rating,
    this.completedJobs = 0,
    this.isVerified = false,
    this.isOnline = false,
    this.isFavorite = false,
    this.priceFrom,
    this.onTap,
    this.onFavoriteTap,
  });

  final String name;
  final String profession;
  final double rating;
  final int completedJobs;
  final bool isVerified;
  final bool isOnline;
  final bool isFavorite;
  final num? priceFrom;
  final VoidCallback? onTap;
  final VoidCallback? onFavoriteTap;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = context.colors;
    final TextTheme text = context.textTheme;

    return AppCard(
      onTap: onTap,
      child: Row(
        children: <Widget>[
          Stack(
            children: <Widget>[
              CircleAvatar(
                radius: AppSizes.avatarMd / 2,
                backgroundColor: scheme.surfaceContainerHighest,
                child: Icon(Icons.person, color: scheme.onSurfaceVariant),
              ),
              PositionedDirectional(
                bottom: 0,
                end: 0,
                child: Container(
                  width: AppSpacing.md,
                  height: AppSpacing.md,
                  decoration: BoxDecoration(
                    color:
                        isOnline ? AppColors.success : scheme.onSurfaceVariant,
                    shape: BoxShape.circle,
                    border: Border.all(color: scheme.surface, width: 2),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Flexible(
                      child: Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.titleMedium,
                      ),
                    ),
                    if (isVerified) ...<Widget>[
                      const SizedBox(width: AppSpacing.xs),
                      const Icon(
                        Icons.verified,
                        size: AppSizes.iconSm,
                        color: AppColors.info,
                      ),
                    ],
                  ],
                ),
                Text(profession, style: text.bodySmall),
                const SizedBox(height: AppSpacing.xs),
                Row(
                  children: <Widget>[
                    const Icon(
                      Icons.star_rounded,
                      size: AppSizes.iconSm,
                      color: AppColors.star,
                    ),
                    const SizedBox(width: 2),
                    Text(rating.toStringAsFixed(1), style: text.labelMedium),
                    const SizedBox(width: AppSpacing.sm),
                    Text('($completedJobs)', style: text.bodySmall),
                    if (priceFrom != null) ...<Widget>[
                      const Spacer(),
                      Text(
                        'From $priceFrom ${AppConstants.currency}',
                        style:
                            text.labelMedium?.copyWith(color: scheme.primary),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          if (onFavoriteTap != null)
            IconButton(
              onPressed: onFavoriteTap,
              icon: Icon(
                isFavorite ? Icons.favorite : Icons.favorite_border,
                color: isFavorite ? AppColors.error : scheme.onSurfaceVariant,
              ),
            ),
        ],
      ),
    );
  }
}
