import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../data/models/onboarding_item.dart';

class OnboardingPage extends StatelessWidget {
  const OnboardingPage({super.key, required this.item});

  final OnboardingItem item;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double artSize =
            (constraints.maxHeight * 0.42).clamp(130.0, 280.0).toDouble();

        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                _Illustration(item: item, size: artSize),
                const SizedBox(height: AppSpacing.xl),
                Text(
                  item.title,
                  textAlign: TextAlign.center,
                  style: text.headlineMedium,
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  item.description,
                  textAlign: TextAlign.center,
                  style: text.bodyLarge?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Illustration extends StatelessWidget {
  const _Illustration({required this.item, required this.size});

  final OnboardingItem item;
  final double size;

  @override
  Widget build(BuildContext context) {
    final String? asset = item.imageAsset;
    if (asset != null) {
      return Image.asset(asset, width: size, height: size, fit: BoxFit.contain);
    }

    final ColorScheme colors = Theme.of(context).colorScheme;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: colors.primaryContainer,
        shape: BoxShape.circle,
      ),
      child: Icon(item.icon, size: size * 0.42, color: colors.primary),
    );
  }
}
