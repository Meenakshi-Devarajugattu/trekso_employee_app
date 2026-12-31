import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trekso_employee_app/core/app_theme.dart';
import 'package:trekso_employee_app/models/user_model.dart';
import 'package:trekso_employee_app/screens/admin_dashboard.dart';
import 'package:trekso_employee_app/screens/driver_dashboard.dart';
import 'package:trekso_employee_app/screens/employee_dashboard.dart';
import 'package:trekso_employee_app/screens/login_screen.dart';
import 'package:trekso_employee_app/screens/register_screen.dart';
import 'package:trekso_employee_app/services/api_service.dart';
import 'package:trekso_employee_app/services/auth_service.dart';
import 'package:trekso_employee_app/utils/app_routes.dart';

class _FakeAuthService implements AuthService {
  _FakeAuthService({this.user, this.error, this.completer});

  final UserModel? user;
  final Object? error;
  final Completer<void>? completer;

  int loginCalls = 0;
  String? lastEmail;
  String? lastPassword;

  @override
  Future<UserModel> login({
    required String email,
    required String password,
  }) async {
    loginCalls++;
    lastEmail = email;
    lastPassword = password;

    if (completer != null) {
      await completer!.future;
    }
    if (error != null) {
      throw error!;
    }

    return user ??
        const UserModel(
          id: '1',
          name: 'Rahul Kumar',
          email: 'rahul@example.com',
          role: UserRole.employee,
        );
  }

  @override
  Future<UserModel> register({
    required String name,
    required String email,
    required String password,
    String role = 'employee',
  }) {
    throw UnimplementedError();
  }

  @override
  Future<UserModel> fetchProfile() {
    throw UnimplementedError();
  }

  @override
  Future<bool> logout({String? token}) async => true;
}

Widget _buildLoginScreen(AuthService authService) {
  return MaterialApp(
    key: UniqueKey(),
    theme: AppTheme.lightTheme,
    home: LoginScreen(authService: authService),
    routes: {
      AppRoutes.register: (_) => const RegisterScreen(),
      AppRoutes.employeeDashboard: (_) => const EmployeeDashboard(),
      AppRoutes.driverDashboard: (_) => const DriverDashboard(),
      AppRoutes.adminDashboard: (_) => const AdminDashboard(),
    },
  );
}

Finder get _loginButton => find.widgetWithText(ElevatedButton, 'Login');

void main() {
  testWidgets('renders all required login UI components', (tester) async {
    await tester.pumpWidget(_buildLoginScreen(_FakeAuthService()));

    expect(find.byIcon(Icons.directions_bus_rounded), findsOneWidget);
    expect(find.text('EMPLOYEE BUS APP'), findsOneWidget);
    expect(find.text('Welcome Back!'), findsOneWidget);
    expect(find.text('Enter your login credentials'), findsOneWidget);
    expect(find.text('Email Address'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.byTooltip('Show password'), findsOneWidget);
    expect(_loginButton, findsOneWidget);
    expect(find.widgetWithText(TextButton, 'Register'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('shows required errors for empty email and password', (
    tester,
  ) async {
    final fake = _FakeAuthService();
    await tester.pumpWidget(_buildLoginScreen(fake));

    await tester.ensureVisible(_loginButton);
    await tester.tap(_loginButton);
    await tester.pumpAndSettle();

    expect(find.text('Email is required'), findsOneWidget);
    expect(find.text('Password is required'), findsOneWidget);
    expect(fake.loginCalls, 0);
  });

  testWidgets('blocks API call for an invalid email with a valid password', (
    tester,
  ) async {
    final fake = _FakeAuthService();
    await tester.pumpWidget(_buildLoginScreen(fake));

    await tester.enterText(find.byType(TextFormField).at(0), 'not-an-email');
    await tester.enterText(find.byType(TextFormField).at(1), '12345678');
    await tester.ensureVisible(_loginButton);
    await tester.tap(_loginButton);
    await tester.pumpAndSettle();

    expect(find.text('Enter a valid email address'), findsOneWidget);
    expect(fake.loginCalls, 0);
  });

  testWidgets('shows password required error when password is empty', (
    tester,
  ) async {
    final fake = _FakeAuthService();
    await tester.pumpWidget(_buildLoginScreen(fake));

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'rahul@example.com',
    );
    await tester.ensureVisible(_loginButton);
    await tester.tap(_loginButton);
    await tester.pumpAndSettle();

    expect(find.text('Password is required'), findsOneWidget);
    expect(fake.loginCalls, 0);
  });

  testWidgets('blocks API call for passwords shorter than 8 characters', (
    tester,
  ) async {
    final fake = _FakeAuthService();
    await tester.pumpWidget(_buildLoginScreen(fake));

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'rahul@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'short12');
    await tester.ensureVisible(_loginButton);
    await tester.tap(_loginButton);
    await tester.pumpAndSettle();

    expect(
      find.text('Password must contain at least 8 characters'),
      findsOneWidget,
    );
    expect(fake.loginCalls, 0);
  });

  testWidgets('passes validation with valid email and 8-character password', (
    tester,
  ) async {
    final fake = _FakeAuthService();
    await tester.pumpWidget(_buildLoginScreen(fake));

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'rahul@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(1), '12345678');
    await tester.ensureVisible(_loginButton);
    await tester.tap(_loginButton);
    await tester.pumpAndSettle();

    expect(fake.loginCalls, 1);
    expect(fake.lastEmail, 'rahul@example.com');
    expect(find.text('Employee Dashboard'), findsOneWidget);
  });

  testWidgets('toggles password visibility', (tester) async {
    await tester.pumpWidget(_buildLoginScreen(_FakeAuthService()));

    EditableText passwordField() {
      return tester.widget<EditableText>(find.byType(EditableText).at(1));
    }

    expect(passwordField().obscureText, isTrue);
    expect(find.byIcon(Icons.visibility_outlined), findsOneWidget);

    await tester.ensureVisible(find.byTooltip('Show password'));
    await tester.tap(find.byTooltip('Show password'));
    await tester.pump();

    expect(passwordField().obscureText, isFalse);
    expect(find.byTooltip('Hide password'), findsOneWidget);
    expect(find.byIcon(Icons.visibility_off_outlined), findsOneWidget);

    await tester.tap(find.byTooltip('Hide password'));
    await tester.pump();

    expect(passwordField().obscureText, isTrue);
  });

  testWidgets('shows loading indicator and navigates on successful login', (
    tester,
  ) async {
    final completer = Completer<void>();
    final fake = _FakeAuthService(completer: completer);
    await tester.pumpWidget(_buildLoginScreen(fake));

    await tester.enterText(
      find.byType(TextFormField).at(0),
      '  rahul@example.com  ',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'Trekso@123');
    await tester.ensureVisible(_loginButton);
    await tester.tap(_loginButton);
    await tester.pump();

    expect(fake.loginCalls, 1);
    expect(fake.lastEmail, 'rahul@example.com');
    expect(fake.lastPassword, 'Trekso@123');
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(
      tester.widget<ElevatedButton>(find.byType(ElevatedButton)).onPressed,
      isNull,
    );

    completer.complete();
    await tester.pumpAndSettle();

    expect(find.text('Employee Dashboard'), findsOneWidget);
    expect(find.text('Welcome, Employee!'), findsOneWidget);
  });

  testWidgets('routes driver users to the driver dashboard', (tester) async {
    final fake = _FakeAuthService(
      user: const UserModel(
        id: '2',
        name: 'Arjun Kumar',
        email: 'arjun@example.com',
        role: UserRole.driver,
      ),
    );
    await tester.pumpWidget(_buildLoginScreen(fake));

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'arjun@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'Trekso@123');
    await tester.ensureVisible(_loginButton);
    await tester.tap(_loginButton);
    await tester.pumpAndSettle();

    expect(find.text('Driver Dashboard'), findsOneWidget);
    expect(find.text('Welcome, Driver!'), findsOneWidget);
  });

  testWidgets('does not navigate for a missing or unknown role', (
    tester,
  ) async {
    final fake = _FakeAuthService(
      user: const UserModel(
        id: '9',
        name: 'Unknown Role',
        email: 'unknown@example.com',
        role: UserRole.unknown,
      ),
    );
    await tester.pumpWidget(_buildLoginScreen(fake));

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'unknown@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'Trekso@123');
    await tester.ensureVisible(_loginButton);
    await tester.tap(_loginButton);
    await tester.pumpAndSettle();

    expect(find.text('Invalid user role'), findsOneWidget);
    expect(find.text('Welcome Back!'), findsOneWidget);
    expect(find.text('Employee Dashboard'), findsNothing);
    expect(find.text('Driver Dashboard'), findsNothing);
    expect(find.text('Admin Dashboard'), findsNothing);
  });

  testWidgets('routes admin users to the admin dashboard', (tester) async {
    final fake = _FakeAuthService(
      user: const UserModel(
        id: '3',
        name: 'Admin User',
        email: 'admin@example.com',
        role: UserRole.admin,
      ),
    );
    await tester.pumpWidget(_buildLoginScreen(fake));

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'admin@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'Trekso@123');
    await tester.ensureVisible(_loginButton);
    await tester.tap(_loginButton);
    await tester.pumpAndSettle();

    expect(find.text('Admin Dashboard'), findsOneWidget);
    expect(find.text('Welcome, Admin!'), findsOneWidget);
  });

  testWidgets('shows API error in the error area and clears it on edit', (
    tester,
  ) async {
    final fake = _FakeAuthService(
      error: const ApiException('Invalid email or password.', statusCode: 401),
    );
    await tester.pumpWidget(_buildLoginScreen(fake));

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'rahul@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'wrongpass');
    await tester.ensureVisible(_loginButton);
    await tester.tap(_loginButton);
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.error_outline), findsOneWidget);
    expect(find.text('Invalid email or password.'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);

    await tester.enterText(find.byType(TextFormField).at(1), 'newpass123');
    await tester.pump();

    expect(find.text('Invalid email or password.'), findsNothing);
  });

  testWidgets('navigates to registration screen from register link', (
    tester,
  ) async {
    await tester.pumpWidget(_buildLoginScreen(_FakeAuthService()));

    final registerButton = find.widgetWithText(TextButton, 'Register');
    await tester.ensureVisible(registerButton);
    await tester.tap(registerButton);
    await tester.pumpAndSettle();

    expect(find.text('Create Account'), findsOneWidget);
    expect(find.text('Full Name'), findsOneWidget);
  });
}
