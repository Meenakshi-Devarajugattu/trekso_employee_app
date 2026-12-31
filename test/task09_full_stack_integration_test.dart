import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:trekso_employee_app/core/app_theme.dart';
import 'package:trekso_employee_app/models/user_model.dart';
import 'package:trekso_employee_app/screens/admin/add_bus_screen.dart';
import 'package:trekso_employee_app/screens/admin/add_driver_screen.dart';
import 'package:trekso_employee_app/screens/admin/bus_list_screen.dart';
import 'package:trekso_employee_app/screens/admin/driver_assignment_screen.dart';
import 'package:trekso_employee_app/screens/admin/driver_list_screen.dart';
import 'package:trekso_employee_app/screens/admin/edit_bus_screen.dart';
import 'package:trekso_employee_app/screens/admin/edit_driver_screen.dart';
import 'package:trekso_employee_app/screens/admin_dashboard.dart';
import 'package:trekso_employee_app/screens/auth_guard.dart';
import 'package:trekso_employee_app/services/admin_management_service.dart';
import 'package:trekso_employee_app/services/api_service.dart';
import 'package:trekso_employee_app/services/auth_service.dart';
import 'package:trekso_employee_app/services/auth_storage_service.dart';
import 'package:trekso_employee_app/utils/app_routes.dart';

/// Compact in-memory Laravel API simulation for Task 09 Flutter scenarios.
class _Task09Backend {
  _Task09Backend() {
    buses.add({
      'id': 1,
      'bus_number': 'BUS-0001',
      'registration_number': 'ABC-1234',
      'bus_model': 'Volvo',
      'capacity': 40,
      'seating_capacity': 40,
      'status': 'active',
      'bus_status': 'Active',
      'driver_id': null,
      'driver': null,
    });

    drivers.add({
      'id': 1,
      'driver_code': 'DRV-0001',
      'name': 'Ravi Kumar',
      'phone': '9876543210',
      'email': 'ravi@example.com',
      'license_number': 'LIC-001',
      'license_expiry': '2029-12-31',
      'experience_years': 5,
      'status': 'available',
      'availability_status': 'Available',
      'assigned_bus': null,
    });
  }

  final List<Map<String, dynamic>> buses = [];
  final List<Map<String, dynamic>> drivers = [];
  final List<http.Request> requests = [];

  int _nextBusId = 2;
  int _nextDriverId = 2;

  http.Response _json(Map<String, dynamic> body, int statusCode) {
    return http.Response(
      jsonEncode(body),
      statusCode,
      headers: {'content-type': 'application/json'},
    );
  }

  http.Response _success(String message, dynamic data, [int statusCode = 200]) {
    return _json({
      'success': true,
      'message': message,
      'errors': null,
      'data': data,
    }, statusCode);
  }

  http.Response _error(String message, int statusCode) {
    return _json({
      'success': false,
      'message': message,
      'errors': null,
      'data': null,
    }, statusCode);
  }

  String _ucfirst(String value) {
    if (value.isEmpty) return value;
    return '${value[0].toUpperCase()}${value.substring(1)}';
  }

  Map<String, dynamic> _clone(Map<String, dynamic> item) {
    return Map<String, dynamic>.from(item);
  }

  Future<http.Response> handle(http.Request request) async {
    requests.add(request);

    if (request.headers['authorization'] != 'Bearer admin-token') {
      return _error('Unauthenticated.', 401);
    }

    final segments = request.url.pathSegments;
    if (segments.length < 4 ||
        segments[0] != 'api' ||
        segments[1] != 'v1' ||
        segments[2] != 'admin') {
      return _error('Resource not found.', 404);
    }

    if (segments[3] == 'buses') {
      return _handleBuses(request, segments);
    }
    if (segments[3] == 'drivers') {
      return _handleDrivers(request, segments);
    }

    return _error('Resource not found.', 404);
  }

  http.Response _handleBuses(http.Request request, List<String> segments) {
    if (request.method == 'GET' && segments.length == 4) {
      return _success(
        'Buses retrieved successfully.',
        buses.map(_clone).toList(growable: false),
      );
    }

    if (request.method == 'POST' && segments.length == 4) {
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      final id = _nextBusId++;
      final capacity = body['capacity'] as int;
      final status = (body['status'] as String).toLowerCase();
      final bus = <String, dynamic>{
        'id': id,
        'bus_number': 'BUS-${id.toString().padLeft(4, '0')}',
        'registration_number': body['registration_number'],
        'bus_model': 'Test Bus',
        'capacity': capacity,
        'seating_capacity': capacity,
        'status': status,
        'bus_status': _ucfirst(status),
        'driver_id': null,
        'driver': null,
      };
      buses.add(bus);
      return _success('Bus registered successfully.', _clone(bus), 201);
    }

    if (request.method == 'GET' && segments.length == 5) {
      final id = int.tryParse(segments[4]);
      final index = buses.indexWhere((bus) => bus['id'] == id);
      if (index == -1) return _error('Bus not found.', 404);
      return _success(
        'Bus details retrieved successfully.',
        _clone(buses[index]),
      );
    }

    if (request.method == 'PUT' && segments.length == 5) {
      final id = int.tryParse(segments[4]);
      final index = buses.indexWhere((bus) => bus['id'] == id);
      if (index == -1) return _error('Bus not found.', 404);
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      final bus = buses[index];
      if (body.containsKey('registration_number')) {
        bus['registration_number'] = body['registration_number'];
      }
      if (body.containsKey('capacity')) {
        final capacity = body['capacity'] as int;
        bus['capacity'] = capacity;
        bus['seating_capacity'] = capacity;
      }
      if (body.containsKey('status')) {
        final status = (body['status'] as String).toLowerCase();
        bus['status'] = status;
        bus['bus_status'] = _ucfirst(status);
      }
      return _success('Bus updated successfully.', _clone(bus));
    }

    if (request.method == 'POST' &&
        segments.length == 6 &&
        segments[5] == 'assign-driver') {
      final busId = int.tryParse(segments[4]);
      final busIndex = buses.indexWhere((bus) => bus['id'] == busId);
      if (busIndex == -1) return _error('Bus not found.', 404);
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      final driverId = body['driver_id'] as int?;
      final driverIndex = drivers.indexWhere(
        (driver) => driver['id'] == driverId,
      );
      if (driverIndex == -1) return _error('Driver not found.', 404);

      final bus = buses[busIndex];
      final driver = drivers[driverIndex];
      if (bus['status'] != 'active') {
        return _error(
          'Only active buses can receive a driver assignment.',
          409,
        );
      }
      if (driver['status'] != 'available' || driver['assigned_bus'] != null) {
        return _error('Selected driver is not available for assignment.', 409);
      }

      bus['driver_id'] = driver['id'];
      bus['driver'] = {
        'id': driver['id'],
        'driver_code': driver['driver_code'],
        'name': driver['name'],
      };
      driver['status'] = 'assigned';
      driver['availability_status'] = 'Assigned';
      driver['assigned_bus'] = {
        'id': bus['id'],
        'bus_number': bus['bus_number'],
        'registration_number': bus['registration_number'],
        'bus_model': bus['bus_model'],
      };

      return _success('Driver assigned successfully.', {
        'bus_id': bus['id'],
        'bus_number': bus['bus_number'],
        'registration_number': bus['registration_number'],
        'bus_status': bus['status'],
        'driver_id': driver['id'],
        'driver_name': driver['name'],
        'driver_status': driver['status'],
      });
    }

    return _error('Resource not found.', 404);
  }

  http.Response _handleDrivers(http.Request request, List<String> segments) {
    if (request.method == 'GET' && segments.length == 4) {
      final status = request.url.queryParameters['status'];
      var filtered = drivers;
      if (status == 'available') {
        filtered = drivers
            .where(
              (driver) =>
                  driver['status'] == 'available' &&
                  driver['assigned_bus'] == null,
            )
            .toList(growable: false);
      } else if (status != null && status.isNotEmpty) {
        filtered = drivers
            .where((driver) => driver['status'] == status)
            .toList(growable: false);
      }
      return _success(
        'Drivers retrieved successfully.',
        filtered.map(_clone).toList(growable: false),
      );
    }

    if (request.method == 'POST' && segments.length == 4) {
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      final id = _nextDriverId++;
      final status = (body['status'] as String).toLowerCase();
      final driver = <String, dynamic>{
        'id': id,
        'driver_code': 'DRV-${id.toString().padLeft(4, '0')}',
        'name': body['name'],
        'phone': body['phone'],
        'email': body['email'],
        'license_number': body['license_number'],
        'license_expiry': body['license_expiry'],
        'experience_years': body['experience_years'] ?? 0,
        'status': status,
        'availability_status': _ucfirst(status),
        'assigned_bus': null,
      };
      drivers.add(driver);
      return _success('Driver registered successfully.', _clone(driver), 201);
    }

    final id = int.tryParse(segments.length > 4 ? segments[4] : '');
    final index = drivers.indexWhere((driver) => driver['id'] == id);
    if (index == -1) return _error('Driver not found.', 404);

    if (request.method == 'GET' && segments.length == 5) {
      return _success(
        'Driver details retrieved successfully.',
        _clone(drivers[index]),
      );
    }

    if (request.method == 'PUT' && segments.length == 5) {
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      final driver = drivers[index];
      for (final key in [
        'name',
        'phone',
        'email',
        'license_number',
        'license_expiry',
        'experience_years',
      ]) {
        if (body.containsKey(key)) {
          driver[key] = body[key];
        }
      }
      if (body.containsKey('status')) {
        final status = (body['status'] as String).toLowerCase();
        driver['status'] = status;
        driver['availability_status'] = _ucfirst(status);
      }
      return _success('Driver updated successfully.', _clone(driver));
    }

    return _error('Resource not found.', 404);
  }
}

AdminManagementService _serviceFor(_Task09Backend backend) {
  return AdminManagementService(
    apiService: ApiService(client: MockClient(backend.handle)),
    storageService: AuthStorageService(),
  );
}

Future<void> _saveAdminToken() async {
  await AuthStorageService().saveToken('admin-token');
}

void _useLargeSurface(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    FlutterSecureStorage.setMockInitialValues(<String, String>{});
  });

  testWidgets('01 Open Bus Management shows bus list from API', (tester) async {
    _useLargeSurface(tester);
    await _saveAdminToken();
    final backend = _Task09Backend();
    final service = _serviceFor(backend);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: BusListScreen(adminService: service),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Bus Management'), findsOneWidget);
    expect(find.text('ABC-1234'), findsOneWidget);
    expect(find.text('Capacity: 40 seats'), findsOneWidget);
    expect(find.text('Active'), findsWidgets);
    expect(
      backend.requests.any(
        (request) =>
            request.method == 'GET' &&
            request.url.path == '/api/v1/admin/buses',
      ),
      isTrue,
    );
  });

  testWidgets('02 Add a bus shows new bus in the list', (tester) async {
    _useLargeSurface(tester);
    await _saveAdminToken();
    final backend = _Task09Backend();
    final service = _serviceFor(backend);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: BusListScreen(adminService: service),
        routes: {AppRoutes.addBus: (_) => AddBusScreen(adminService: service)},
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FloatingActionButton, 'Add Bus'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'NEW-9000');
    await tester.enterText(find.byType(TextFormField).at(1), '45');
    await tester.ensureVisible(find.widgetWithText(ElevatedButton, 'Save Bus'));
    await tester.tap(find.widgetWithText(ElevatedButton, 'Save Bus'));
    await tester.pumpAndSettle();

    expect(find.text('Bus Management'), findsOneWidget);
    expect(find.text('NEW-9000'), findsOneWidget);
    expect(find.text('Capacity: 45 seats'), findsOneWidget);
    expect(
      backend.requests.any(
        (request) =>
            request.method == 'POST' &&
            request.url.path == '/api/v1/admin/buses',
      ),
      isTrue,
    );
  });

  testWidgets('03 Edit bus information shows updated information', (
    tester,
  ) async {
    _useLargeSurface(tester);
    await _saveAdminToken();
    final backend = _Task09Backend();
    final service = _serviceFor(backend);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: BusListScreen(adminService: service),
        routes: {
          AppRoutes.editBus: (_) => EditBusScreen(adminService: service),
        },
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(OutlinedButton, 'Edit'));
    await tester.pumpAndSettle();
    expect(find.text('Edit Bus'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(0), 'ABC-9999');
    await tester.enterText(find.byType(TextFormField).at(1), '50');
    await tester.ensureVisible(
      find.widgetWithText(ElevatedButton, 'Save Changes'),
    );
    await tester.tap(find.widgetWithText(ElevatedButton, 'Save Changes'));
    await tester.pumpAndSettle();

    expect(find.text('Bus Management'), findsOneWidget);
    expect(find.text('ABC-9999'), findsOneWidget);
    expect(find.text('Capacity: 50 seats'), findsOneWidget);
    expect(
      backend.requests.any(
        (request) =>
            request.method == 'PUT' &&
            request.url.path == '/api/v1/admin/buses/1',
      ),
      isTrue,
    );
  });

  testWidgets('04 Open Driver Management shows driver list from API', (
    tester,
  ) async {
    _useLargeSurface(tester);
    await _saveAdminToken();
    final backend = _Task09Backend();
    final service = _serviceFor(backend);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: DriverListScreen(adminService: service),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Driver Management'), findsOneWidget);
    expect(find.text('Ravi Kumar'), findsOneWidget);
    expect(find.text('Phone: 9876543210'), findsOneWidget);
    expect(find.text('Email: ravi@example.com'), findsOneWidget);
    expect(find.text('Available'), findsOneWidget);
    expect(
      backend.requests.any(
        (request) =>
            request.method == 'GET' &&
            request.url.path == '/api/v1/admin/drivers',
      ),
      isTrue,
    );
  });

  testWidgets('05 Add a driver shows new driver in the list', (tester) async {
    _useLargeSurface(tester);
    await _saveAdminToken();
    final backend = _Task09Backend();
    final service = _serviceFor(backend);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: DriverListScreen(adminService: service),
        routes: {
          AppRoutes.addDriver: (_) => AddDriverScreen(adminService: service),
        },
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FloatingActionButton, 'Add Driver'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), 'Ramesh Kumar');
    await tester.enterText(find.byType(TextFormField).at(1), '9000000001');
    await tester.enterText(
      find.byType(TextFormField).at(2),
      'ramesh@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(3), 'LIC-003');
    await tester.enterText(find.byType(TextFormField).at(4), '2030-12-31');
    await tester.enterText(find.byType(TextFormField).at(5), '7');
    await tester.ensureVisible(
      find.widgetWithText(ElevatedButton, 'Save Driver'),
    );
    await tester.tap(find.widgetWithText(ElevatedButton, 'Save Driver'));
    await tester.pumpAndSettle();

    expect(find.text('Driver Management'), findsOneWidget);
    expect(find.text('Ramesh Kumar'), findsOneWidget);
    expect(find.text('Phone: 9000000001'), findsOneWidget);
    expect(find.text('Email: ramesh@example.com'), findsOneWidget);
    expect(
      backend.requests.any(
        (request) =>
            request.method == 'POST' &&
            request.url.path == '/api/v1/admin/drivers',
      ),
      isTrue,
    );
  });

  testWidgets('06 Edit driver information shows updated information', (
    tester,
  ) async {
    _useLargeSurface(tester);
    await _saveAdminToken();
    final backend = _Task09Backend();
    final service = _serviceFor(backend);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: DriverListScreen(adminService: service),
        routes: {
          AppRoutes.editDriver: (_) => EditDriverScreen(adminService: service),
        },
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(OutlinedButton, 'Edit'));
    await tester.pumpAndSettle();
    expect(find.text('Edit Driver'), findsOneWidget);

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'Ravi Kumar Updated',
    );
    await tester.enterText(find.byType(TextFormField).at(1), '9000000002');
    await tester.ensureVisible(
      find.widgetWithText(ElevatedButton, 'Save Changes'),
    );
    await tester.tap(find.widgetWithText(ElevatedButton, 'Save Changes'));
    await tester.pumpAndSettle();

    expect(find.text('Driver Management'), findsOneWidget);
    expect(find.text('Ravi Kumar Updated'), findsOneWidget);
    expect(find.text('Phone: 9000000002'), findsOneWidget);
    expect(
      backend.requests.any(
        (request) =>
            request.method == 'PUT' &&
            request.url.path == '/api/v1/admin/drivers/1',
      ),
      isTrue,
    );
  });

  testWidgets('07 Assign driver to bus reflects assignment in UI', (
    tester,
  ) async {
    _useLargeSurface(tester);
    await _saveAdminToken();
    final backend = _Task09Backend();
    final service = _serviceFor(backend);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: DriverAssignmentScreen(adminService: service),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('40 Seats'), findsOneWidget);
    expect(find.text('Ravi Kumar'), findsOneWidget);
    expect(find.text('Available'), findsWidgets);

    await tester.ensureVisible(
      find.widgetWithText(ElevatedButton, 'Assign Driver'),
    );
    await tester.tap(find.widgetWithText(ElevatedButton, 'Assign Driver'));
    await tester.pumpAndSettle();

    expect(find.text('API Response'), findsOneWidget);
    expect(find.text('Driver assigned successfully.'), findsOneWidget);
    expect(find.text('Bus: ABC-1234 (active)'), findsOneWidget);
    expect(find.text('Driver: Ravi Kumar (assigned)'), findsOneWidget);
    expect(find.text('No available drivers found.'), findsOneWidget);
    expect(find.text('Ravi Kumar'), findsWidgets);
    expect(
      backend.requests.any(
        (request) =>
            request.method == 'POST' &&
            request.url.path == '/api/v1/admin/buses/1/assign-driver',
      ),
      isTrue,
    );
  });

  testWidgets('08 Submit invalid form shows validation messages', (
    tester,
  ) async {
    _useLargeSurface(tester);
    await _saveAdminToken();
    final backend = _Task09Backend();
    final service = _serviceFor(backend);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: AddBusScreen(adminService: service),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.widgetWithText(ElevatedButton, 'Save Bus'));
    await tester.tap(find.widgetWithText(ElevatedButton, 'Save Bus'));
    await tester.pumpAndSettle();

    expect(find.text('Registration number is required'), findsOneWidget);
    expect(find.text('Capacity is required'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(0), 'BAD-0001');
    await tester.enterText(find.byType(TextFormField).at(1), '101');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Save Bus'));
    await tester.pumpAndSettle();

    expect(find.text('Capacity must not exceed 100 seats'), findsOneWidget);
    expect(
      backend.requests.any(
        (request) =>
            request.method == 'POST' &&
            request.url.path == '/api/v1/admin/buses',
      ),
      isFalse,
    );
  });

  testWidgets('09 API unavailable shows network error', (tester) async {
    _useLargeSurface(tester);
    await _saveAdminToken();

    final service = AdminManagementService(
      apiService: ApiService(
        client: MockClient((request) async {
          throw http.ClientException('Network unreachable');
        }),
      ),
      storageService: AuthStorageService(),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: BusListScreen(adminService: service),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Unable to Load Buses'), findsOneWidget);
    expect(
      find.text(
        'Unable to reach the server. Please check your internet connection.',
      ),
      findsOneWidget,
    );
    expect(find.text('Retry'), findsOneWidget);
  });

  testWidgets('10 Login as employee keeps admin screens inaccessible', (
    tester,
  ) async {
    _useLargeSurface(tester);
    await AuthStorageService().saveToken('employee-token');

    final employeeProfileClient = MockClient((request) async {
      if (request.method == 'GET' &&
          request.url.path == '/api/v1/profile' &&
          request.headers['authorization'] == 'Bearer employee-token') {
        return http.Response(
          jsonEncode({
            'success': true,
            'message': 'Profile retrieved successfully.',
            'errors': null,
            'data': {
              'user': {
                'id': 2,
                'name': 'Employee User',
                'email': 'employee.task09@example.com',
                'roles': ['Employee'],
              },
            },
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      return http.Response(
        jsonEncode({
          'success': false,
          'message': 'Forbidden.',
          'errors': null,
          'data': null,
        }),
        403,
        headers: {'content-type': 'application/json'},
      );
    });

    final authService = AuthService(
      apiService: ApiService(client: employeeProfileClient),
      storageService: AuthStorageService(),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: AuthGuard(
          requiredRole: UserRole.admin,
          authService: authService,
          child: const AdminDashboard(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('EMPLOYEE BUS APP'), findsOneWidget);
    expect(find.text('Welcome Back!'), findsOneWidget);
    expect(find.text('Admin Dashboard'), findsNothing);
    expect(find.text('Manage Buses'), findsNothing);
  });
}
