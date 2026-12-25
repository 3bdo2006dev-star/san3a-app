import 'package:material_ui/material_ui.dart';

import '../constants/app_constants.dart';

/// Scrollable, centered body with a max width to prevent keyboard overflow
/// on small phones and over-stretching on tablets.
class ResponsiveBody extends StatelessWidget {
  const ResponsiveBody({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          child: ConstrainedBox(
            constraints:
                const BoxConstraints(maxWidth: AppSizes.maxContentWidth),
            child: child,
          ),
        ),
      ),
    );
  }
}
