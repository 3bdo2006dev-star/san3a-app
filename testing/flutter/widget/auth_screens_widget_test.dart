// Widget / UI tests for the authentication screens (rendering + form validation).
// Run: flutter test testing/flutter/widget/auth_screens_widget_test.dart
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:san3a/features/auth/login_screen.dart';
import 'package:san3a/features/auth/register_screen.dart';

void main() {
  group('LoginScreen', () {
    testWidgets('renders identifier and password fields',
        (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: LoginScreen()));
      expect(find.byType(TextFormField), findsNWidgets(2));
      expect(find.text('Login'), findsWidgets);
    });

    testWidgets('shows validation errors when submitting an empty form',
        (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: LoginScreen()));
      await tester.tap(find.widgetWithText(OutlinedButton, 'Login'));
      await tester.pump();
      expect(find.text('This field is required'), findsNWidgets(2));
    });

    testWidgets('rejects an invalid identifier and short password',
        (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: LoginScreen()));
      final Finder fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'not-an-email');
      await tester.enterText(fields.at(1), 'abc');
      await tester.tap(find.widgetWithText(OutlinedButton, 'Login'));
      await tester.pump();
      expect(find.textContaining('valid email'), findsOneWidget);
      expect(
          find.text('Password must be at least 8 characters'), findsOneWidget);
    });
  });

  group('RegisterScreen', () {
    Future<void> pumpRegister(WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const MaterialApp(home: RegisterScreen()));
    }

    testWidgets('renders five inputs and the governorate selector',
        (WidgetTester tester) async {
      await pumpRegister(tester);
      expect(find.byType(TextFormField), findsNWidgets(5));
      expect(find.text('Cairo'), findsOneWidget);
    });

    testWidgets('shows required-field errors on empty submit',
        (WidgetTester tester) async {
      await pumpRegister(tester);
      await tester.tap(find.widgetWithText(OutlinedButton, 'Create Account'));
      await tester.pump();
      expect(find.text('This field is required'), findsNWidgets(5));
    });

    testWidgets('reports mismatching passwords', (WidgetTester tester) async {
      await pumpRegister(tester);
      final Finder f = find.byType(TextFormField);
      await tester.enterText(f.at(0), 'Ahmed Ali');
      await tester.enterText(f.at(1), '01012345678');
      await tester.enterText(f.at(2), 'ahmed@example.com');
      await tester.enterText(f.at(3), 'Passw0rd1');
      await tester.enterText(f.at(4), 'Different1');
      await tester.tap(find.widgetWithText(OutlinedButton, 'Create Account'));
      await tester.pump();
      expect(find.text('Passwords do not match'), findsOneWidget);
    });
  });
}
