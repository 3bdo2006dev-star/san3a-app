import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';

class PageIndicator extends StatelessWidget {
  const PageIndicator({
    super.key,
    required this.count,
    required this.currentIndex,
  });

  final int count;
  final int currentIndex;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List<Widget>.generate(count, (int index) {
        final bool active = index == currentIndex;
        return AnimatedContainer(
          duration: AppDurations.normal,
          curve: Curves.easeOut,
          margin: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
          width: active ? AppSpacing.xl : AppSpacing.sm,
          height: AppSpacing.sm,
          decoration: BoxDecoration(
            color: active ? colors.primary : colors.outline,
            borderRadius: AppRadius.pillAll,
          ),
        );
      }),
    );
  }
}
