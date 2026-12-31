import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trekso_employee_app/utils/app_routes.dart';
import 'package:trekso_employee_app/utils/validators.dart';
import 'package:trekso_employee_app/widgets/loading_widget.dart';

void main() {
  testWidgets('Trekso Employee login screen test', (WidgetTester tester) async {
    // Launch the Trekso Employee application
    await tester.pumpWidget(
      MaterialApp(initialRoute: AppRoutes.login, routes: AppRoutes.routes),
    );

    // Verify that the login screen is displayed
    expect(find.text('EMPLOYEE BUS APP'), findsOneWidget);
    expect(find.text('Welcome Back!'), findsOneWidget);
    expect(find.text('Enter your login credentials'), findsOneWidget);
    expect(find.widgetWithText(ElevatedButton, 'Login'), findsOneWidget);
  });

  testWidgets('Login validates empty fields with reusable validators', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(initialRoute: AppRoutes.login, routes: AppRoutes.routes),
    );

    final loginButton = find.widgetWithText(ElevatedButton, 'Login');
    await tester.ensureVisible(loginButton);
    await tester.tap(loginButton);
    await tester.pumpAndSettle();

    expect(find.text('Email is required'), findsOneWidget);
    expect(find.text('Password is required'), findsOneWidget);
  });

  testWidgets('Register link opens registration screen', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(initialRoute: AppRoutes.login, routes: AppRoutes.routes),
    );

    final registerLink = find.widgetWithText(TextButton, 'Register');
    await tester.ensureVisible(registerLink);
    await tester.tap(registerLink);
    await tester.pumpAndSettle();

    expect(find.text('Create Account'), findsOneWidget);
    expect(find.text('Full Name'), findsOneWidget);
    expect(find.text('Register'), findsWidgets);
  });

  testWidgets('LoadingWidget shows progress indicator and message', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: LoadingWidget(message: 'Loading trips...')),
      ),
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Loading trips...'), findsOneWidget);
  });

  test('Validators return expected messages', () {
    expect(Validators.validateEmail(''), 'Email is required');
    expect(Validators.validateEmail('   '), 'Email is required');
    expect(Validators.validateEmail('invalid'), 'Enter a valid email address');
    expect(Validators.validateEmail('invalid@'), 'Enter a valid email address');
    expect(Validators.validateEmail('user@trekso.com'), isNull);
    expect(Validators.validateEmail('  user@trekso.com  '), isNull);

    expect(Validators.validatePassword(''), 'Password is required');
    expect(
      Validators.validatePassword('1234567'),
      'Password must contain at least 8 characters',
    );
    expect(Validators.validatePassword('12345678'), isNull);
    expect(Validators.validatePassword('Trekso@123'), isNull);

    expect(Validators.validateConfirmPassword('abc12345', 'abc12345'), isNull);
    expect(
      Validators.validateConfirmPassword('abc12456', 'abc12345'),
      'Passwords do not match',
    );

    expect(Validators.validateName(''), 'Name is required');
    expect(Validators.validateName('Rahul'), isNull);
    expect(Validators.validatePhone('9876543210'), isNull);
    expect(
      Validators.validatePhone('12345'),
      'Enter a valid 10-digit phone number',
    );
  });

  test('All required routes are registered', () {
    expect(
      AppRoutes.routes.keys,
      containsAll(<String>[
        AppRoutes.login,
        AppRoutes.register,
        AppRoutes.employeeDashboard,
        AppRoutes.driverDashboard,
        AppRoutes.adminDashboard,
        AppRoutes.profile,
      ]),
    );
  });
}
