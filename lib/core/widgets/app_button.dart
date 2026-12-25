import 'package:material_ui/material_ui.dart';

import '../constants/app_constants.dart';
import '../theme/app_colors.dart';

enum AppButtonVariant { primary, secondary, outlined, text, danger }

enum AppButtonSize { small, medium, large }

/// Unified button component across the entire SAN3A app.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.size = AppButtonSize.medium,
    this.icon,
    this.trailingIcon,
    this.isLoading = false,
    this.isExpanded = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final AppButtonSize size;
  final IconData? icon;
  final IconData? trailingIcon;
  final bool isLoading;
  final bool isExpanded;

  double get _height => switch (size) {
        AppButtonSize.small => AppSizes.buttonSmall,
        AppButtonSize.medium => AppSizes.buttonMedium,
        AppButtonSize.large => AppSizes.buttonLarge,
      };

  @override
  Widget build(BuildContext context) {
    final bool enabled = onPressed != null && !isLoading;
    final VoidCallback? onTap = enabled ? onPressed : null;

    final Color fg = _foreground(context);
    final Widget child = _content(fg);

    final RoundedRectangleBorder shape =
        RoundedRectangleBorder(borderRadius: AppRadius.mdAll);
    final Size minSize = Size(isExpanded ? double.infinity : 0, _height);

    final Widget button = switch (variant) {
      AppButtonVariant.outlined => OutlinedButton(
          onPressed: onTap,
          style: OutlinedButton.styleFrom(
            minimumSize: minSize,
            shape: shape,
          ),
          child: child,
        ),
      AppButtonVariant.text => TextButton(
          onPressed: onTap,
          style: TextButton.styleFrom(minimumSize: Size(0, _height)),
          child: child,
        ),
      _ => ElevatedButton(
          onPressed: onTap,
          style: ElevatedButton.styleFrom(
            minimumSize: minSize,
            shape: shape,
            backgroundColor: _background(context),
            foregroundColor: fg,
          ),
          child: child,
        ),
    };

    return isExpanded && variant != AppButtonVariant.text
        ? SizedBox(width: double.infinity, child: button)
        : button;
  }

  Color _background(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return switch (variant) {
      AppButtonVariant.secondary => scheme.secondary,
      AppButtonVariant.danger => AppColors.error,
      _ => scheme.primary,
    };
  }

  Color _foreground(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return switch (variant) {
      AppButtonVariant.secondary => scheme.onSecondary,
      AppButtonVariant.danger => Colors.white,
      AppButtonVariant.outlined || AppButtonVariant.text => scheme.primary,
      AppButtonVariant.primary => scheme.onPrimary,
    };
  }

  Widget _content(Color fg) {
    if (isLoading) {
      return SizedBox(
        height: AppSizes.iconMd,
        width: AppSizes.iconMd,
        child: CircularProgressIndicator(strokeWidth: 2.4, color: fg),
      );
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        if (icon != null) ...<Widget>[
          Icon(icon, size: AppSizes.iconSm + 2),
          const SizedBox(width: AppSpacing.sm),
        ],
        Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
        if (trailingIcon != null) ...<Widget>[
          const SizedBox(width: AppSpacing.sm),
          Icon(trailingIcon, size: AppSizes.iconSm + 2),
        ],
      ],
    );
  }
}

/// Backwards-compatible wrapper used by auth & onboarding flows.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return AppButton(
      label: label,
      onPressed: onPressed,
      isLoading: isLoading,
      trailingIcon: icon,
    );
  }
}
