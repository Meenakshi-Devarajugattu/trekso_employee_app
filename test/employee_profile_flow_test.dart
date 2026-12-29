import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:trekso_employee_app/core/app_theme.dart';
import 'package:trekso_employee_app/screens/employee/employee_profile_screen.dart';
import 'package:trekso_employee_app/screens/employee_dashboard.dart';
import 'package:trekso_employee_app/screens/login_screen.dart';
import 'package:trekso_employee_app/services/api_service.dart';
import 'package:trekso_employee_app/services/auth_service.dart';
import 'package:trekso_employee_app/services/auth_storage_service.dart';
import 'package:trekso_employee_app/services/employee_service.dart';
import 'package:trekso_employee_app/utils/app_routes.dart';

/// Simulates the Laravel backend for the full Task 07 workflow:
/// login -> stored token -> GET profile -> edit -> PUT update -> refresh.
class _FakeLaravelBackend {
  final Map<String, dynamic> profile = {
    'id': 2,
    'employee_code': 'EMP002',
    'full_name': 'Employee Test 02',
    'email': 'employee02.test@example.com',
    'phone': '9123456789',
    'address': 'Hyderabad, Telangana',
    'department': 'Technology',
    'designation': 'Software Developer',
    'office_location': 'Vijayawada',
    'joining_date': '2025-02-01',
  };

  final List<http.Request> requests = <http.Request>[];

  http.Response _json(Map<String, dynamic> body, int statusCode) {
    return http.Response(
      jsonEncode(body),
      statusCode,
      headers: {'content-type': 'application/json'},
    );
  }

  Future<http.Response> handle(http.Request request) async {
    requests.add(request);

    if (request.method == 'POST' && request.url.path == '/api/v1/login') {
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      if (body['email'] != 'employee02.test@example.com' ||
          body['password'] != 'Password@123') {
        return _json({
          'success': false,
          'message': 'Invalid email or password.',
          'errors': null,
          'data': null,
        }, 401);
      }

      return _json({
        'success': true,
        'message': 'Login successful.',
        'errors': null,
        'data': {
          'user': {
            'id': 9,
            'name': 'Employee Test 02',
            'email': 'employee02.test@example.com',
            'roles': ['Employee'],
          },
          'access_token': 'flow-token-123',
          'token_type': 'Bearer',
        },
      }, 200);
    }

    if (request.url.path == '/api/v1/employee/profile') {
      if (request.headers['authorization'] != 'Bearer flow-token-123') {
        return _json({
          'success': false,
          'message': 'Unauthenticated.',
          'errors': null,
          'data': null,
        }, 401);
      }

      if (request.method == 'GET') {
        return _json({
          'success': true,
          'message': 'Employee profile retrieved successfully.',
          'errors': null,
          'data': Map<String, dynamic>.from(profile),
        }, 200);
      }

      if (request.method == 'PUT') {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        final allowed = {'phone', 'address', 'department'};
        if (!body.keys.every(allowed.contains)) {
          return _json({
            'success': false,
            'message': 'Only permitted profile fields can be updated.',
            'errors': {
              'unsupported_fields': body.keys
                  .where((key) => !allowed.contains(key))
                  .toList(),
            },
            'data': null,
          }, 422);
        }

        profile['phone'] = body['phone'];
        profile['address'] = body['address'];
        profile['department'] = body['department'];

        return _json({
          'success': true,
          'message': 'Employee profile updated successfully.',
          'errors': null,
          'data': Map<String, dynamic>.from(profile),
        }, 200);
      }
    }

    return _json({
      'success': false,
      'message': 'Resource not found.',
      'errors': null,
      'data': null,
    }, 404);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'Task 07 workflow: login, load profile from API, edit, save and refresh',
    (tester) async {
      FlutterSecureStorage.setMockInitialValues(<String, String>{});

      final backend = _FakeLaravelBackend();
      final apiService = ApiService(client: MockClient(backend.handle));
      final storage = AuthStorageService();
      final authService = AuthService(
        apiService: apiService,
        storageService: storage,
      );
      final employeeService = EmployeeService(
        apiService: apiService,
        storageService: storage,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          initialRoute: AppRoutes.login,
          routes: {
            AppRoutes.login: (_) => LoginScreen(authService: authService),
            AppRoutes.employeeDashboard: (_) => const EmployeeDashboard(),
            AppRoutes.employeeProfile: (_) =>
                EmployeeProfileScreen(employeeService: employeeService),
          },
        ),
      );
      await tester.pumpAndSettle();

      // 1. Employee logs in.
      await tester.enterText(
        find.byType(TextFormField).at(0),
        'employee02.test@example.com',
      );
      await tester.enterText(find.byType(TextFormField).at(1), 'Password@123');
      await tester.ensureVisible(find.widgetWithText(ElevatedButton, 'Login'));
      await tester.tap(find.widgetWithText(ElevatedButton, 'Login'));
      await tester.pumpAndSettle();

      expect(find.text('Employee Dashboard'), findsOneWidget);

      // 2. Token is stored securely by AuthService.
      expect(await storage.getToken(), 'flow-token-123');

      // 3-6. Opening the profile screen calls GET /employee/profile and
      // displays the data returned by the backend.
      await tester.ensureVisible(find.text('View My Profile'));
      await tester.tap(find.text('View My Profile'));
      await tester.pumpAndSettle();

      expect(find.text('Employee Profile'), findsOneWidget);
      expect(find.text('Employee Test 02'), findsOneWidget);
      expect(find.text('EMP002'), findsWidgets);
      expect(find.text('9123456789'), findsOneWidget);
      expect(find.text('Technology'), findsOneWidget);
      expect(find.text('Hyderabad, Telangana'), findsOneWidget);

      final profileGets = backend.requests.where(
        (request) =>
            request.method == 'GET' &&
            request.url.path == '/api/v1/employee/profile',
      );
      expect(profileGets.length, 1);
      expect(
        profileGets.first.headers['authorization'],
        'Bearer flow-token-123',
      );

      // 7-9. Open edit screen and submit permitted field changes.
      await tester.ensureVisible(find.text('Edit Profile'));
      await tester.tap(find.text('Edit Profile'));
      await tester.pumpAndSettle();

      expect(find.text('Edit Employee Profile'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField).at(0), '9876543210');
      await tester.enterText(
        find.byType(TextFormField).at(1),
        'Vijayawada, Andhra Pradesh',
      );
      await tester.enterText(find.byType(TextFormField).at(2), 'Operations');

      await tester.ensureVisible(find.text('Save Changes'));
      await tester.tap(find.text('Save Changes'));
      await tester.pumpAndSettle();

      // 10-12. PUT sends only permitted fields with the stored token.
      final putRequests = backend.requests.where(
        (request) =>
            request.method == 'PUT' &&
            request.url.path == '/api/v1/employee/profile',
      );
      expect(putRequests.length, 1);
      expect(
        putRequests.first.headers['authorization'],
        'Bearer flow-token-123',
      );

      final sentBody =
          jsonDecode(putRequests.first.body) as Map<String, dynamic>;
      expect(sentBody, {
        'phone': '9876543210',
        'address': 'Vijayawada, Andhra Pradesh',
        'department': 'Operations',
      });

      // 13. Success message and refreshed profile values are displayed.
      expect(find.text('Employee Profile'), findsOneWidget);
      expect(
        find.text('Employee profile updated successfully.'),
        findsOneWidget,
      );
      expect(find.text('9876543210'), findsOneWidget);
      expect(find.text('Vijayawada, Andhra Pradesh'), findsOneWidget);
      expect(find.text('Operations'), findsOneWidget);

      // Manual refresh fetches the latest saved profile from the API again.
      await tester.tap(find.byTooltip('Refresh profile'));
      await tester.pumpAndSettle();

      final refreshedGets = backend.requests.where(
        (request) =>
            request.method == 'GET' &&
            request.url.path == '/api/v1/employee/profile',
      );
      expect(refreshedGets.length, 2);
      expect(find.text('9876543210'), findsOneWidget);
      expect(find.text('Vijayawada, Andhra Pradesh'), findsOneWidget);
    },
  );
}
