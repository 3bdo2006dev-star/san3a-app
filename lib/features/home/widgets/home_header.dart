import 'package:flutter/material.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';

class HomeHeader extends StatelessWidget {
  const HomeHeader({
    super.key,
    required this.location,
    required this.searchController,
    required this.onSearch,
    required this.onToggleTheme,
    required this.onNotifications,
    this.onOpenSearch,
  });

  final String location;
  final TextEditingController searchController;
  final ValueChanged<String> onSearch;
  final VoidCallback onToggleTheme;
  final VoidCallback onNotifications;
  final VoidCallback? onOpenSearch;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final TextTheme text = theme.textTheme;
    final bool isDark = theme.brightness == Brightness.dark;

    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            AppColors.forest,
            AppColors.deepGreen,
            AppColors.primaryDark,
          ],
        ),
        borderRadius: BorderRadius.vertical(
          bottom: Radius.circular(AppRadius.xl),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  ClipOval(
                    child: Image.asset(
                      AppAssets.san3aLogo,
                      width: AppSizes.logoHeader,
                      height: AppSizes.logoHeader,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const CircleAvatar(
                        radius: AppSizes.logoHeader / 2,
                        child: Icon(Icons.handyman),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Your location',
                          style: text.bodySmall?.copyWith(
                            color: AppColors.onPrimary.withValues(alpha: 0.85),
                          ),
                        ),
                        Text(
                          location,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.titleMedium?.copyWith(
                            color: AppColors.onPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (onOpenSearch != null)
                    IconButton(
                      tooltip: 'Open search',
                      color: AppColors.onPrimary,
                      onPressed: onOpenSearch,
                      icon: const Icon(Icons.manage_search),
                    ),
                  IconButton(
                    tooltip: 'Change theme',
                    color: AppColors.onPrimary,
                    onPressed: onToggleTheme,
                    icon: Icon(
                      isDark
                          ? Icons.light_mode_outlined
                          : Icons.dark_mode_outlined,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Notifications',
                    color: AppColors.onPrimary,
                    onPressed: onNotifications,
                    icon: const Badge(
                      child: Icon(Icons.notifications_outlined),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                'What needs fixing today?',
                style: text.headlineSmall?.copyWith(color: AppColors.onPrimary),
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: searchController,
                onChanged: onSearch,
                textInputAction: TextInputAction.search,
                decoration: const InputDecoration(
                  hintText: 'Search by name or profession',
                  prefixIcon: Icon(Icons.search),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
