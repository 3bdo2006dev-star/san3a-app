import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';

class HomeSkeleton extends StatefulWidget {
  const HomeSkeleton({super.key});

  @override
  State<HomeSkeleton> createState() => _HomeSkeletonState();
}

class _HomeSkeletonState extends State<HomeSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 800),
    lowerBound: 0.35,
  )..repeat(reverse: true);

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Color color = Theme.of(context).colorScheme.primaryContainer;

    return Semantics(
      label: 'Loading',
      child: FadeTransition(
        opacity: _pulse,
        child: ListView.builder(
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.all(AppSpacing.lg),
          itemCount: 6,
          itemBuilder: (BuildContext context, int index) => Container(
            height: index == 0 ? AppSizes.avatarLg * 1.4 : AppSizes.avatarMd,
            margin: const EdgeInsets.only(bottom: AppSpacing.lg),
            decoration: BoxDecoration(
              color: color,
              borderRadius: AppRadius.mdAll,
            ),
          ),
        ),
      ),
    );
  }
}
