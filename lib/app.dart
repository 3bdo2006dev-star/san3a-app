import 'package:material_ui/material_ui.dart';

import 'core/constants/app_strings.dart';
import 'core/routes/app_router.dart';
import 'core/routes/app_routes.dart';
import 'core/theme/app_theme.dart';
import 'data/repositories/home_repository.dart';
import 'data/repositories/notifications_repository.dart';
import 'state/account_controller.dart';
import 'state/theme_controller.dart';

class San3aApp extends StatelessWidget {
  const San3aApp({
    super.key,
    this.initialRoute = AppRoutes.splash,
    this.homeRepository,
    this.notificationsRepository,
  });

  final String initialRoute;
  final HomeRepository? homeRepository;
  final NotificationsRepository? notificationsRepository;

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
          title: AppStrings.appName,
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
          initialRoute: initialRoute,
          onGenerateRoute: (RouteSettings settings) =>
              AppRouter.onGenerateRoute(
            settings,
            homeRepository: homeRepository,
            notificationsRepository: notificationsRepository,
          ),
        );
      },
    );
  }
}
