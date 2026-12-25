import 'package:material_ui/material_ui.dart';

import 'core/theme/app_theme.dart';
import 'core/widgets/san3a_background.dart';
import 'data/models/app_user.dart';
import 'data/repositories/auth_repository.dart';
import 'features/admin/admin_dashboard_screen.dart';
import 'features/admin/admin_login_screen.dart';
import 'state/account_controller.dart';
import 'state/theme_controller.dart';

class San3aAdminApp extends StatelessWidget {
  const San3aAdminApp({super.key});

  @override
  Widget build(BuildContext context) {
    final ThemeController themeController = ThemeController.instance;
    final AccountController accountController = AccountController.instance;

    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[
        themeController,
        accountController,
      ]),
      builder: (BuildContext context, _) {
        final bool isAr = accountController.locale.languageCode == 'ar';
        return MaterialApp(
          title: 'SAN3A Admin Portal',
          debugShowCheckedModeBanner: false,
          locale: accountController.locale,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: themeController.themeMode,
          builder: (BuildContext context, Widget? child) {
            return Directionality(
              textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
              child: child ?? const SizedBox.shrink(),
            );
          },
          home: const _AdminAuthGate(),
        );
      },
    );
  }
}

class _AdminAuthGate extends StatefulWidget {
  const _AdminAuthGate();

  @override
  State<_AdminAuthGate> createState() => _AdminAuthGateState();
}

class _AdminAuthGateState extends State<_AdminAuthGate> {
  bool _checking = true;
  bool _authenticated = false;

  @override
  void initState() {
    super.initState();
    _restore();
  }

  Future<void> _restore() async {
    await AccountController.instance.initLocale();
    final AppUser? user = await ApiAuthRepository.instance.restoreSession();
    if (!mounted) return;
    if (user != null && user.role == UserRole.admin) {
      AccountController.instance.syncFromUser(user);
      setState(() {
        _authenticated = true;
        _checking = false;
      });
    } else {
      setState(() {
        _authenticated = false;
        _checking = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_checking) {
      return const Scaffold(
        body: San3aBackground(
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }
    return _authenticated
        ? const AdminDashboardScreen()
        : const AdminLoginScreen();
  }
}
