import 'package:material_ui/material_ui.dart';

/// Spacing constants on a 4pt grid.
abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;

  static const EdgeInsets screen =
      EdgeInsets.symmetric(horizontal: lg, vertical: lg);
}

/// Border radius tokens.
abstract final class AppRadius {
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double pill = 100;

  static BorderRadius get smAll => BorderRadius.circular(sm);
  static BorderRadius get mdAll => BorderRadius.circular(md);
  static BorderRadius get lgAll => BorderRadius.circular(lg);
  static BorderRadius get xlAll => BorderRadius.circular(xl);
  static BorderRadius get pillAll => BorderRadius.circular(pill);
}

/// Fixed component sizes and layout constraints.
abstract final class AppSizes {
  static const double buttonSmall = 40;
  static const double buttonMedium = 48;
  static const double buttonLarge = 56;
  static const double inputHeight = 56;

  static const double iconSm = 18;
  static const double iconMd = 24;
  static const double iconLg = 32;
  static const double iconXl = 64;

  static const double logoSm = 48;
  static const double logoHeader = 44;
  static const double logoLg = 92;

  static const double avatarSm = 40;
  static const double avatarMd = 56;
  static const double avatarLg = 96;

  static const double appBarHeight = 56;

  static const double categoryTileWidth = 96;
  static const double categoryTileHeight = 68;
  static const double offerWidth = 280;
  static const double offerHeight = 92;
  static const double maxContentWidth = 720;
  static const double maxFormWidth = 480;

  /// Service-details hero block.
  static const double serviceHeroHeight = 150;
  static const double serviceHeroIcon = 72;

  /// Maximum width of a chat bubble before it wraps.
  static const double chatBubbleMaxWidth = 320;

  /// Bottom inset so lists clear the floating action button.
  static const double listBottomInset = 88;
}

/// Standard animation durations.
abstract final class AppDurations {
  static const Duration fast = Duration(milliseconds: 150);
  static const Duration normal = Duration(milliseconds: 250);
  static const Duration slow = Duration(milliseconds: 400);
}

/// Global application constants.
abstract final class AppConstants {
  static const String appNameEn = 'SAN3A';
  static const String appNameAr = 'صنعة';
  static const String currency = 'EGP';
}
