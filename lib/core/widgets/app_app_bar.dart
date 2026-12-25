import 'package:material_ui/material_ui.dart';

import '../constants/app_constants.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Unified AppBar with automatic RTL-aware back arrow and optional transparent mode.
class AppAppBar extends StatelessWidget implements PreferredSizeWidget {
  const AppAppBar({
    super.key,
    this.title,
    this.titleWidget,
    this.showBack = true,
    this.onBack,
    this.actions,
    this.centerTitle = true,
    this.bottom,
    this.transparent = false,
  });

  const AppAppBar.transparent({
    Key? key,
    String? title,
    bool showBack = true,
    VoidCallback? onBack,
    List<Widget>? actions,
  }) : this(
          key: key,
          title: title,
          showBack: showBack,
          onBack: onBack,
          actions: actions,
          transparent: true,
        );

  final String? title;
  final Widget? titleWidget;
  final bool showBack;
  final VoidCallback? onBack;
  final List<Widget>? actions;
  final bool centerTitle;
  final PreferredSizeWidget? bottom;
  final bool transparent;

  @override
  Size get preferredSize => Size.fromHeight(
        AppSizes.appBarHeight + (bottom?.preferredSize.height ?? 0),
      );

  @override
  Widget build(BuildContext context) {
    final bool canPop = ModalRoute.of(context)?.canPop ?? false;

    return AppBar(
      backgroundColor: transparent ? Colors.transparent : null,
      centerTitle: centerTitle,
      automaticallyImplyLeading: false,
      leading: showBack && canPop
          ? Padding(
              padding: const EdgeInsetsDirectional.only(start: AppSpacing.sm),
              child: IconButton(
                icon: const Icon(
                  Icons.arrow_back_ios_new_rounded,
                  size: AppSizes.iconSm,
                ),
                style: IconButton.styleFrom(
                  backgroundColor: transparent
                      ? context.colors.surface.withValues(alpha: 0.6)
                      : null,
                ),
                onPressed: onBack ?? () => Navigator.of(context).maybePop(),
              ),
            )
          : null,
      title: titleWidget ?? (title != null ? Text(title!) : null),
      actions: actions,
      bottom: bottom,
    );
  }
}

/// Booking status badge matching database `bookings.status` states.
enum BookingStatus { pending, accepted, inProgress, completed, cancelled }

class BookingStatusChip extends StatelessWidget {
  const BookingStatusChip({
    super.key,
    required this.status,
    this.label,
  });

  final BookingStatus status;
  final String? label;

  Color get _color => switch (status) {
        BookingStatus.pending => AppColors.statusPending,
        BookingStatus.accepted => AppColors.statusAccepted,
        BookingStatus.inProgress => AppColors.statusInProgress,
        BookingStatus.completed => AppColors.statusCompleted,
        BookingStatus.cancelled => AppColors.statusCancelled,
      };

  String get _defaultLabel => switch (status) {
        BookingStatus.pending => 'Pending',
        BookingStatus.accepted => 'Accepted',
        BookingStatus.inProgress => 'In Progress',
        BookingStatus.completed => 'Completed',
        BookingStatus.cancelled => 'Cancelled',
      };

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: _color.withValues(alpha: 0.15),
        borderRadius: AppRadius.pillAll,
      ),
      child: Text(
        label ?? _defaultLabel,
        style: context.textTheme.labelSmall?.copyWith(
          color: _color,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
