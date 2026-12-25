import 'package:material_ui/material_ui.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/san3a_background.dart';
import '../../data/repositories/auth_repository.dart';
import '../../state/account_controller.dart';

/// Profile tab in ProviderShell — matches Frame-29.png.
class ProviderProfileScreen extends StatelessWidget {
  const ProviderProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AccountController account = AccountController.instance;
    final NavigatorState navigator = Navigator.of(context);

    return Scaffold(
      body: San3aBackground(
        child: SafeArea(
          bottom: false,
          child: ListenableBuilder(
            listenable: account,
            builder: (BuildContext context, _) {
              final profile = account.profile;
              final String displayName = profile.fullName.isNotEmpty
                  ? profile.fullName
                  : AppL10n.pick('Provider', 'مقدم خدمة');
              final String initial =
                  displayName.isNotEmpty ? displayName[0].toUpperCase() : 'P';
              final double rating = profile.srAvgRating ?? 4.9;
              final int jobsDone = profile.srTotalComJobs ?? 0;
              final int years = profile.srYearsOfEx ?? 5;
              final bool verified = profile.srVerificationStatus == 'approved';

              return ListView(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
                children: <Widget>[
                  Center(
                    child: Text(
                      AppL10n.tr('Profile'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Center(
                    child: Container(
                      width: 92,
                      height: 92,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border:
                            Border.all(color: AppColors.primary, width: 2.5),
                        color: AppColors.emeraldCard,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        initial,
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontSize: 36,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Center(
                    child: Text(
                      displayName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Center(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          AppL10n.pick('Craftsman ', 'حرفي '),
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Icon(
                          verified
                              ? Icons.verified_user_rounded
                              : Icons.hourglass_top_rounded,
                          color: verified
                              ? const Color(0xFF22C55E)
                              : AppColors.warning,
                          size: 16,
                        ),
                        Text(
                          verified
                              ? AppL10n.pick(' Verified', ' موثّق')
                              : AppL10n.pick(' Pending', ' قيد المراجعة'),
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: _StatBox(
                          top: '★ ${rating.toStringAsFixed(1)}',
                          topColor: Colors.white,
                          bottom: AppL10n.pick('Rating', 'التقييم'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _StatBox(
                          top: '$jobsDone',
                          topColor: AppColors.primary,
                          bottom: AppL10n.pick('Jobs Done', 'أعمال منجزة'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _StatBox(
                          top: AppL10n.pick('$years Yrs', '$years سنوات'),
                          topColor: Colors.white,
                          bottom: AppL10n.pick('Experience', 'الخبرة'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  Text(
                    AppL10n.pick('Recent Work Photos', 'صور الأعمال الحديثة'),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 12),
                  GestureDetector(
                    onTap: () => Navigator.of(context)
                        .pushNamed(AppRoutes.selectVerifiedJobs),
                    child: const Row(
                      children: <Widget>[
                        _PhotoTile(
                            Icons.electrical_services_rounded, Colors.white70),
                        SizedBox(width: 12),
                        _PhotoTile(Icons.lightbulb_rounded, Color(0xFFFDE047)),
                        SizedBox(width: 12),
                        _PhotoTile(Icons.bolt_rounded, Color(0xFFFACC15)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  _ProfileActionTile(
                    icon: Icons.location_on_rounded,
                    iconColor: Colors.redAccent,
                    title: AppL10n.pick(
                      'Change Work Area & Radius',
                      'تغيير منطقة ونطاق العمل',
                    ),
                    onTap: () => Navigator.of(context).pushNamed(
                      AppRoutes.workArea,
                      arguments: true,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _ProfileActionTile(
                    icon: Icons.lock_rounded,
                    iconColor: const Color(0xFFFACC15),
                    title: AppL10n.pick(
                      'Security & ID Verification',
                      'الأمان والتحقق من الهوية',
                    ),
                    onTap: () => Navigator.of(context)
                        .pushNamed(AppRoutes.securityIdStatus),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: OutlinedButton(
                      onPressed: () async {
                        await ApiAuthRepository.instance.logout();
                        AccountController.instance.clearSession();
                        navigator.pushNamedAndRemoveUntil(
                          AppRoutes.roleSelection,
                          (Route<dynamic> _) => false,
                        );
                      },
                      style: OutlinedButton.styleFrom(
                        backgroundColor: const Color(0xFF06251B),
                        foregroundColor: Colors.white,
                        side: const BorderSide(
                            color: Color(0xFF991B1B), width: 1.8),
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

class _StatBox extends StatelessWidget {
  const _StatBox({
    required this.top,
    required this.topColor,
    required this.bottom,
  });

  final String top;
  final Color topColor;
  final String bottom;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
      decoration: BoxDecoration(
        color: AppColors.emeraldCard,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: <Widget>[
          Text(
            top,
            style: TextStyle(
              color: topColor,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            bottom,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.7),
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _PhotoTile extends StatelessWidget {
  const _PhotoTile(this.icon, this.color);

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        height: 82,
        decoration: BoxDecoration(
          color: const Color(0xFF06291D),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Icon(icon, color: color, size: 28),
      ),
    );
  }
}

class _ProfileActionTile extends StatelessWidget {
  const _ProfileActionTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        decoration: BoxDecoration(
          color: AppColors.emeraldCard,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: <Widget>[
            Icon(icon, color: iconColor, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: Colors.white60,
            ),
          ],
        ),
      ),
    );
  }
}
