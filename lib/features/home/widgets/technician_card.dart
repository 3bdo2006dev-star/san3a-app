import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/technician.dart';
import 'technician_avatar.dart';

class TechnicianCard extends StatelessWidget {
  const TechnicianCard({
    super.key,
    required this.technician,
    required this.onTap,
  });

  final Technician technician;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final TextTheme text = theme.textTheme;

    return Card(
      child: InkWell(
        borderRadius: AppRadius.lgAll,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: <Widget>[
              TechnicianAvatar(technician: technician),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Flexible(
                          child: Text(
                            technician.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.titleMedium,
                          ),
                        ),
                        if (technician.isVerified) ...<Widget>[
                          const SizedBox(width: AppSpacing.xs),
                          Icon(
                            Icons.verified,
                            size: AppSizes.iconSm,
                            color: theme.colorScheme.primary,
                            semanticLabel: 'Verified',
                          ),
                        ],
                      ],
                    ),
                    Text(
                      '${technician.profession} • ${technician.distanceKm} km',
                      style: text.bodySmall,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(
                      spacing: AppSpacing.md,
                      runSpacing: AppSpacing.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            const Icon(
                              Icons.star_rounded,
                              size: AppSizes.iconSm,
                              color: AppColors.star,
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Text(
                              '${technician.rating} (${technician.reviewCount})',
                              style: text.labelMedium,
                            ),
                          ],
                        ),
                        Text(
                          technician.isAvailable ? 'Available' : 'Busy',
                          style: text.labelMedium?.copyWith(
                            color: technician.isAvailable
                                ? theme.colorScheme.primary
                                : theme.colorScheme.error,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }
}
