import 'package:flutter/material.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/san3a_background.dart';
import '../../data/models/account_models.dart';
import '../../data/repositories/auth_repository.dart';
import '../../state/account_controller.dart';

/// Account tab matching Frame 14.png ("My Profile").
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AccountController controller = AccountController.instance;
    final NavigatorState navigator = Navigator.of(context);

    return Scaffold(
      body: San3aBackground(
        child: SafeArea(
          bottom: false,
          child: ListenableBuilder(
            listenable: controller,
            builder: (BuildContext context, _) {
              final UserProfile p = controller.profile;
              final String rawName = p.firstName.isNotEmpty
                  ? p.firstName
                  : 'Youssef';
              final String displayName =
                  AppL10n.isAr && rawName == 'Youssef' ? 'يوسف' : rawName;

              return ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                children: <Widget>[
                  Center(
                    child: Text(
                      AppL10n.tr('My Profile'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  // Top User Card
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 20,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      children: <Widget>[
                        CircleAvatar(
                          radius: 34,
                          backgroundColor: AppColors.primary,
                          child: Text(
                            displayName[0].toUpperCase(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 26,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                displayName,
                                style: const TextStyle(
                                  color: Color(0xFF0F2A23),
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                p.phone.isNotEmpty
                                    ? p.phone
                                    : '+20 1064634660',
                                style: const TextStyle(
                                  color: Color(0xFF64748B),
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    AppL10n.tr('Account Settings'),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _WhiteMenuTile(
                    title: AppL10n.tr('Personal Information'),
                    onTap: () => navigator.pushNamed(AppRoutes.editProfile),
                  ),
                  const SizedBox(height: 12),
                  _WhiteMenuTile(
                    title: AppL10n.tr('Saved Addresses'),
                    onTap: () => navigator.pushNamed(AppRoutes.addresses),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    AppL10n.tr('General'),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _WhiteMenuTile(
                    title: AppL10n.tr('Help & Support'),
                    onTap: () => navigator.pushNamed(AppRoutes.helpSupport),
                  ),
                  const SizedBox(height: 12),
                  _WhiteMenuTile(
                    title: AppL10n.pick(
                      'App Usage Guide',
                      'دليل استخدام التطبيق',
                    ),
                    onTap: () => navigator.pushNamed(AppRoutes.usageGuide),
                  ),
                  const SizedBox(height: 36),
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: ElevatedButton(
                      onPressed: () async {
                        await ApiAuthRepository.instance.logout();
                        AccountController.instance.clearSession();
                        navigator.pushNamedAndRemoveUntil(
                          AppRoutes.roleSelection,
                          (Route<dynamic> _) => false,
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFFDE8E8),
                        foregroundColor: const Color(0xFFDC2626),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(
                        AppL10n.tr('Log Out'),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _WhiteMenuTile extends StatelessWidget {
  const _WhiteMenuTile({required this.title, required this.onTap});

  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  color: Color(0xFF0F2A23),
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Icon(
              AppL10n.isAr
                  ? Icons.chevron_left_rounded
                  : Icons.chevron_right_rounded,
              color: const Color(0xFF94A3B8),
            ),
          ],
        ),
      ),
    );
  }
}
