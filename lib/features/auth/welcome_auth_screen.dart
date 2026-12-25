import 'package:material_ui/material_ui.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/san3a_background.dart';
import '../../data/models/app_user.dart';

/// Route: AppRoutes.welcomeAuth ('/welcome-auth') — matches Frame 5.png.
class WelcomeAuthScreen extends StatelessWidget {
  const WelcomeAuthScreen({
    super.key,
    this.role = UserRole.customer,
  });

  final UserRole role;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: San3aBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Column(
              children: <Widget>[
                const Spacer(flex: 2),
                const San3aLogoCircle(
                  size: 232,
                  showEmeraldRing: true,
                ),
                const SizedBox(height: 36),
                Text(
                  AppL10n.tr("Let's Get Started!"),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  AppL10n.pick(
                    'Login to access your account or\ncreate a new one to join us.',
                    'قم بتسجيل الدخول للوصول إلى حسابك أو\nأنشئ حسابًا جديدًا للانضمام إلينا.',
                  ),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 15,
                    height: 1.45,
                  ),
                ),
                const Spacer(flex: 2),
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pushNamed(
                      AppRoutes.login,
                      arguments: role,
                    ),
                    style: OutlinedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppColors.primary,
                      side: const BorderSide(
                        color: AppColors.primary,
                        width: 2,
                      ),
                      shape: const StadiumBorder(),
                    ),
                    child: Text(
                      AppL10n.pick('Login', 'تسجيل الدخول'),
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pushNamed(
                      AppRoutes.register,
                      arguments: role,
                    ),
                    style: OutlinedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppColors.primary,
                      side: const BorderSide(
                        color: AppColors.primary,
                        width: 2,
                      ),
                      shape: const StadiumBorder(),
                    ),
                    child: Text(
                      AppL10n.tr('Sign Up'),
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const Spacer(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
