// Golden screenshot harness: renders the REAL San3a screens with flutter_test
// and saves PNG evidence into testing/screenshots/flutter/.
//
// Run:  flutter test testing/flutter/golden/screens_golden_test.dart --update-goldens
//
// Fonts are loaded from the local Flutter SDK and Windows so text is readable
// (the default test font Ahem would render every glyph as a box).
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:san3a/core/theme/app_theme.dart';
import 'package:san3a/data/models/app_user.dart';
import 'package:san3a/data/repositories/home_repository.dart';
import 'package:san3a/features/ai/ai_diagnosis_screen.dart';
import 'package:san3a/features/auth/login_screen.dart';
import 'package:san3a/features/auth/register_screen.dart';
import 'package:san3a/features/auth/role_selection_screen.dart';
import 'package:san3a/features/auth/welcome_auth_screen.dart';
import 'package:san3a/features/categories/categories_screen.dart';
import 'package:san3a/features/onboarding/app_language_screen.dart';
import 'package:san3a/features/onboarding/onboarding_screen.dart';
import 'package:san3a/features/search/search_screen.dart';
import 'package:san3a/features/shell/main_shell.dart';

const String _sdkFonts =
    'C:/Users/hyper/Downloads/src/flutter_windows_3.47.7-stable/flutter/bin/cache/artifacts/material_fonts';

Future<void> _loadFont(String family, List<String> paths) async {
  final FontLoader loader = FontLoader(family);
  for (final String p in paths) {
    final File f = File(p);
    if (!f.existsSync()) continue;
    final Uint8List bytes = f.readAsBytesSync();
    loader.addFont(Future<ByteData>.value(ByteData.sublistView(bytes)));
  }
  await loader.load();
}

void main() {
  setUpAll(() async {
    await _loadFont('Roboto', <String>[
      '$_sdkFonts/roboto-regular.ttf',
      '$_sdkFonts/roboto-medium.ttf',
      '$_sdkFonts/roboto-bold.ttf',
      'C:/Windows/Fonts/segoeui.ttf', // Arabic-capable fallback
      'C:/Windows/Fonts/segoeuib.ttf',
    ]);
    await _loadFont(
        'MaterialIcons', <String>['$_sdkFonts/materialicons-regular.otf']);
  });

  final ThemeData theme = AppTheme.light.copyWith(
    textTheme: AppTheme.light.textTheme.apply(fontFamily: 'Roboto'),
    primaryTextTheme:
        AppTheme.light.primaryTextTheme.apply(fontFamily: 'Roboto'),
  );

  Future<void> capture(
    WidgetTester tester,
    Widget screen,
    String fileName, {
    Size size = const Size(390, 844),
    bool settle = true,
    Future<void> Function(WidgetTester)? after,
  }) async {
    tester.view.physicalSize = size * 2;
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: theme,
        home: screen,
      ),
    );
    if (settle) {
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
    } else {
      await tester.pump(const Duration(seconds: 1));
    }
    if (after != null) {
      await after(tester);
      await tester.pumpAndSettle(const Duration(milliseconds: 300));
    }
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../../screenshots/flutter/$fileName'),
    );
  }

  testWidgets('golden: app language', (WidgetTester t) async {
    await capture(t, const AppLanguageScreen(), '02_app_language.png');
  });

  testWidgets('golden: onboarding', (WidgetTester t) async {
    await capture(t, const OnboardingScreen(), '03_onboarding.png');
  });

  testWidgets('golden: role selection', (WidgetTester t) async {
    await capture(t, const RoleSelectionScreen(), '04_role_selection.png');
  });

  testWidgets('golden: welcome auth', (WidgetTester t) async {
    await capture(
      t,
      const WelcomeAuthScreen(role: UserRole.customer),
      '05_welcome_auth.png',
    );
  });

  testWidgets('golden: login', (WidgetTester t) async {
    await capture(t, const LoginScreen(), '06_login.png');
  });

  testWidgets('golden: login validation errors', (WidgetTester t) async {
    await capture(
      t,
      const LoginScreen(),
      '07_login_validation.png',
      after: (WidgetTester tt) async {
        await tt.tap(find.widgetWithText(OutlinedButton, 'Login'));
      },
    );
  });

  testWidgets('golden: register', (WidgetTester t) async {
    await capture(t, const RegisterScreen(), '08_register.png');
  });

  testWidgets('golden: register validation errors', (WidgetTester t) async {
    await capture(
      t,
      const RegisterScreen(),
      '09_register_validation.png',
      after: (WidgetTester tt) async {
        await tt.tap(find.widgetWithText(OutlinedButton, 'Create Account'));
      },
    );
  });

  testWidgets('golden: home shell (mock repository)', (WidgetTester t) async {
    await capture(
      t,
      const MainShell(homeRepository: MockHomeRepository(delay: Duration.zero)),
      '10_home.png',
      settle: false,
    );
  });

  testWidgets('golden: categories', (WidgetTester t) async {
    await capture(
      t,
      const CategoriesScreen(
          repository: MockHomeRepository(delay: Duration.zero)),
      '11_categories.png',
      settle: false,
    );
  });

  testWidgets('golden: search', (WidgetTester t) async {
    await capture(
      t,
      const SearchScreen(repository: MockHomeRepository(delay: Duration.zero)),
      '12_search.png',
      settle: false,
    );
  });

  testWidgets('golden: ai diagnosis', (WidgetTester t) async {
    await capture(t, const AiDiagnosisScreen(), '13_ai_diagnosis.png');
  });
}
