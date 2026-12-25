import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../data/models/technician.dart';

/// Hero-enabled avatar shared between technician lists and details screen.
class TechnicianAvatar extends StatelessWidget {
  const TechnicianAvatar({
    super.key,
    required this.technician,
    this.size = AppSizes.avatarMd,
  });

  final Technician technician;
  final double size;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Hero(
      tag: 'technician-${technician.id}',
      child: Material(
        shape: const CircleBorder(),
        color: theme.colorScheme.primaryContainer,
        child: SizedBox.square(
          dimension: size,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: FittedBox(
              child: Text(
                technician.initials,
                style: theme.textTheme.titleLarge?.copyWith(
                  color: theme.colorScheme.onPrimaryContainer,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
