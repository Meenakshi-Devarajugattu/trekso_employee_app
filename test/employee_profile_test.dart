import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trekso_employee_app/core/app_theme.dart';
import 'package:trekso_employee_app/models/employee_profile.dart';
import 'package:trekso_employee_app/screens/employee/employee_profile_screen.dart';
import 'package:trekso_employee_app/services/api_service.dart';
import 'package:trekso_employee_app/services/employee_service.dart';
import 'package:trekso_employee_app/utils/app_routes.dart';

class _FakeEmployeeService implements EmployeeService {
  _FakeEmployeeService({
    EmployeeProfile? profile,
    this.updateError,
    this.fetchError,
  }) : profile = profile ?? _defaultProfile();

  EmployeeProfile profile;
  final Object? updateError;
  final Object? fetchError;

  int fetchCalls = 0;
  int updateCalls = 0;
  Map<String, String>? lastUpdate;

  static EmployeeProfile _defaultProfile() {
    return const EmployeeProfile(
      id: 2,
      employeeCode: 'EMP002',
      fullName: 'Employee Test 02',
      email: 'employee02.test@example.com',
      phone: '9123456789',
      address: 'Hyderabad, Telangana',
      department: 'Technology',
      designation: 'Software Developer',
    );
  }

  @override
  Future<EmployeeProfile> fetchProfile() async {
    fetchCalls++;
    if (fetchError != null) {
      throw fetchError!;
    }
    return profile;
  }

  @override
  Future<EmployeeProfile> updateProfile({
    required String phone,
    String? address,
    String? department,
  }) async {
    updateCalls++;
    lastUpdate = {
      'phone': phone,
      'address': address ?? '',
      'department': department ?? '',
    };

    if (updateError != null) {
      throw updateError!;
    }

    profile = EmployeeProfile(
      id: profile.id,
      employeeCode: profile.employeeCode,
      fullName: profile.fullName,
      email: profile.email,
      phone: phone,
      address: (address ?? '').isEmpty ? null : address,
      department: (department ?? '').isEmpty ? null : department,
      designation: profile.designation,
    );
    return profile;
  }
}

Widget _app(EmployeeService service) {
  return MaterialApp(
    theme: AppTheme.lightTheme,
    home: EmployeeProfileScreen(employeeService: service),
  );
}

/// App shell with a Login route so 401/403 redirects can be verified.
Widget _appWithLogin(EmployeeService service) {
  return MaterialApp(
    theme: AppTheme.lightTheme,
    initialRoute: AppRoutes.employeeProfile,
    routes: {
      AppRoutes.login: (_) =>
          const Scaffold(body: Center(child: Text('Login Screen'))),
      AppRoutes.employeeProfile: (_) =>
          EmployeeProfileScreen(employeeService: service),
    },
  );
}

void main() {
  testWidgets('profile screen shows all employee details and Edit Profile', (
    tester,
  ) async {
    await tester.pumpWidget(_app(_FakeEmployeeService()));
    await tester.pumpAndSettle();

    expect(find.text('Employee Test 02'), findsOneWidget);
    expect(find.text('EMP002'), findsWidgets);
    expect(find.text('employee02.test@example.com'), findsOneWidget);
    expect(find.text('9123456789'), findsOneWidget);
    expect(find.text('Technology'), findsOneWidget);
    expect(find.text('Software Developer'), findsWidgets);
    expect(find.text('Hyderabad, Telangana'), findsOneWidget);
    expect(find.text('Edit Profile'), findsOneWidget);
  });

  testWidgets('opens separate edit screen with editable and read-only fields', (
    tester,
  ) async {
    await tester.pumpWidget(_app(_FakeEmployeeService()));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Edit Profile'));
    await tester.tap(find.text('Edit Profile'));
    await tester.pumpAndSettle();

    expect(find.text('Edit Employee Profile'), findsOneWidget);
    expect(find.text('Editable Information'), findsOneWidget);
    expect(find.text('Read-only Information'), findsOneWidget);
    expect(find.text('Save Changes'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);

    // 3 editable fields (phone, address, department) and 4 locked identity
    // fields (employee code, full name, email, designation).
    final fields = tester.widgetList<EditableText>(find.byType(EditableText));
    final lockedFields = fields.where((field) => field.readOnly).length;
    expect(fields.length, 7);
    expect(lockedFields, 4);
  });

  testWidgets('validates phone before calling API', (tester) async {
    final fake = _FakeEmployeeService();
    await tester.pumpWidget(_app(fake));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Edit Profile'));
    await tester.tap(find.text('Edit Profile'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).first, '12345');
    await tester.ensureVisible(find.text('Save Changes'));
    await tester.tap(find.text('Save Changes'));
    await tester.pumpAndSettle();

    expect(find.text('Enter a valid 10-digit phone number'), findsOneWidget);
    expect(fake.updateCalls, 0);
  });

  testWidgets('saves changes, returns to profile, and shows success message', (
    tester,
  ) async {
    final fake = _FakeEmployeeService();
    await tester.pumpWidget(_app(fake));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Edit Profile'));
    await tester.tap(find.text('Edit Profile'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), '9876543210');
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'Vijayawada, Andhra Pradesh',
    );
    await tester.ensureVisible(find.text('Save Changes'));
    await tester.tap(find.text('Save Changes'));
    await tester.pumpAndSettle();

    expect(fake.updateCalls, 1);
    expect(fake.lastUpdate, {
      'phone': '9876543210',
      'address': 'Vijayawada, Andhra Pradesh',
      'department': 'Technology',
    });
    expect(find.text('Employee Profile'), findsOneWidget);
    expect(find.text('Employee profile updated successfully.'), findsOneWidget);
    expect(find.text('Vijayawada, Andhra Pradesh'), findsOneWidget);
  });

  testWidgets('shows clear API error message when update is rejected', (
    tester,
  ) async {
    final fake = _FakeEmployeeService(
      updateError: const ApiException(
        'Validation failed.',
        statusCode: 422,
        fieldErrors: {
          'phone': ['The phone field must not be greater than 15 characters.'],
        },
      ),
    );
    await tester.pumpWidget(_app(fake));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Edit Profile'));
    await tester.tap(find.text('Edit Profile'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Save Changes'));
    await tester.tap(find.text('Save Changes'));
    await tester.pumpAndSettle();

    expect(fake.updateCalls, 1);
    expect(find.text('Edit Employee Profile'), findsOneWidget);
    expect(find.byIcon(Icons.error_outline), findsOneWidget);
    expect(find.textContaining('Validation failed.'), findsOneWidget);
    expect(
      find.textContaining('must not be greater than 15 characters'),
      findsWidgets,
    );
  });

  testWidgets('Cancel editing returns without saving changes', (tester) async {
    final fake = _FakeEmployeeService();
    await tester.pumpWidget(_app(fake));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Edit Profile'));
    await tester.tap(find.text('Edit Profile'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), '9999999999');
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'Somewhere Else, India',
    );
    await tester.ensureVisible(find.text('Cancel'));
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(fake.updateCalls, 0);
    expect(find.text('Employee Profile'), findsOneWidget);
    expect(find.text('9123456789'), findsOneWidget);
    expect(find.text('Hyderabad, Telangana'), findsOneWidget);
    expect(find.text('9999999999'), findsNothing);
    expect(find.text('Somewhere Else, India'), findsNothing);
  });

  testWidgets('shows network error when profile cannot be loaded', (
    tester,
  ) async {
    final fake = _FakeEmployeeService(
      fetchError: const ApiException(
        'Unable to reach the server. Please check your internet connection.',
      ),
    );
    await tester.pumpWidget(_app(fake));
    await tester.pumpAndSettle();

    expect(find.text('Unable to Load Profile'), findsOneWidget);
    expect(
      find.text(
        'Unable to reach the server. Please check your internet connection.',
      ),
      findsOneWidget,
    );
    expect(find.text('Retry'), findsOneWidget);
    expect(fake.fetchCalls, 1);
  });

  testWidgets('shows network error when saving profile changes', (
    tester,
  ) async {
    final fake = _FakeEmployeeService(
      updateError: const ApiException(
        'Unable to reach the server. Please check your internet connection.',
      ),
    );
    await tester.pumpWidget(_app(fake));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Edit Profile'));
    await tester.tap(find.text('Edit Profile'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Save Changes'));
    await tester.tap(find.text('Save Changes'));
    await tester.pumpAndSettle();

    expect(fake.updateCalls, 1);
    expect(find.text('Edit Employee Profile'), findsOneWidget);
    expect(
      find.text(
        'Unable to reach the server. Please check your internet connection.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('handles expired session on profile load by returning to Login', (
    tester,
  ) async {
    final fake = _FakeEmployeeService(
      fetchError: const ApiException('Unauthenticated.', statusCode: 401),
    );
    await tester.pumpWidget(_appWithLogin(fake));
    await tester.pumpAndSettle();

    expect(find.text('Login Screen'), findsOneWidget);
    expect(find.text('Session expired. Please log in again.'), findsOneWidget);
  });

  testWidgets('handles expired session on save by returning to Login', (
    tester,
  ) async {
    final fake = _FakeEmployeeService(
      updateError: const ApiException('Unauthenticated.', statusCode: 401),
    );
    await tester.pumpWidget(_appWithLogin(fake));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Edit Profile'));
    await tester.tap(find.text('Edit Profile'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Save Changes'));
    await tester.tap(find.text('Save Changes'));
    await tester.pumpAndSettle();

    expect(find.text('Login Screen'), findsOneWidget);
    expect(find.text('Session expired. Please log in again.'), findsOneWidget);
  });
}
