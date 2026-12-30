import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:trekso_employee_app/core/app_theme.dart';
import 'package:trekso_employee_app/screens/admin/add_driver_screen.dart';
import 'package:trekso_employee_app/screens/admin/driver_assignment_screen.dart';
import 'package:trekso_employee_app/screens/admin/driver_detail_screen.dart';
import 'package:trekso_employee_app/screens/admin/driver_list_screen.dart';
import 'package:trekso_employee_app/screens/admin/edit_driver_screen.dart';
import 'package:trekso_employee_app/screens/admin_dashboard.dart';
import 'package:trekso_employee_app/services/admin_management_service.dart';
import 'package:trekso_employee_app/services/api_service.dart';
import 'package:trekso_employee_app/services/auth_storage_service.dart';
import 'package:trekso_employee_app/utils/app_routes.dart';

/// In-memory simulation of the Laravel driver CRUD and assignment endpoints.
class _FakeDriverBackend {
  _FakeDriverBackend() {
    buses.addAll([
      {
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
      },
      {
        'id': 2,
        'bus_number': 'BUS-0002',
        'registration_number': 'DEF-5678',
        'bus_model': 'Tata',
        'capacity': 50,
        'seating_capacity': 50,
        'status': 'active',
        'bus_status': 'Active',
        'driver_id': 2,
        'driver': {'id': 2, 'driver_code': 'DRV-0002', 'name': 'Priya Sharma'},
      },
      {
        'id': 3,
        'bus_number': 'BUS-0003',
        'registration_number': 'MNT-0001',
        'bus_model': 'Ashok Leyland',
        'capacity': 30,
        'seating_capacity': 30,
        'status': 'maintenance',
        'bus_status': 'Maintenance',
        'driver_id': null,
        'driver': null,
      },
    ]);

    drivers.addAll([
      {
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
      },
      {
        'id': 2,
        'driver_code': 'DRV-0002',
        'name': 'Priya Sharma',
        'phone': '9123456780',
        'email': 'priya@example.com',
        'license_number': 'LIC-002',
        'license_expiry': '2028-06-30',
        'experience_years': 4,
        'status': 'assigned',
        'availability_status': 'Assigned',
        'assigned_bus': {
          'id': 2,
          'bus_number': 'BUS-0002',
          'registration_number': 'DEF-5678',
          'bus_model': 'Tata',
        },
      },
    ]);
  }

  final List<Map<String, dynamic>> buses = [];
  final List<Map<String, dynamic>> drivers = [];
  final List<http.Request> requests = [];
  int _nextDriverId = 3;

  http.Response _json(Map<String, dynamic> body, int statusCode) {
    return http.Response(
      jsonEncode(body),
      statusCode,
      headers: {'content-type': 'application/json'},
    );
  }

  Map<String, dynamic> _success(String message, dynamic data) {
    return {'success': true, 'message': message, 'errors': null, 'data': data};
  }

  Map<String, dynamic> _error(
    String message,
    int statusCode, [
    Map<String, dynamic>? errors,
  ]) {
    return {
      'success': false,
      'message': message,
      'errors': errors,
      'data': null,
    };
  }

  String _ucfirst(String value) {
    if (value.isEmpty) return value;
    return '${value[0].toUpperCase()}${value.substring(1)}';
  }

  Future<http.Response> handle(http.Request request) async {
    requests.add(request);

    if (request.headers['authorization'] != 'Bearer admin-token') {
      return _json(_error('Unauthenticated.', 401), 401);
    }

    final segments = request.url.pathSegments;
    if (segments.length < 4 ||
        segments[0] != 'api' ||
        segments[1] != 'v1' ||
        segments[2] != 'admin') {
      return _json(_error('Resource not found.', 404), 404);
    }

    if (segments[3] == 'buses') {
      return _handleBuses(request, segments);
    }
    if (segments[3] == 'drivers') {
      return _handleDrivers(request, segments);
    }

    return _json(_error('Resource not found.', 404), 404);
  }

  http.Response _handleBuses(http.Request request, List<String> segments) {
    if (request.method == 'GET' && segments.length == 4) {
      return _json(
        _success(
          'Buses retrieved successfully.',
          buses.map((bus) => Map<String, dynamic>.from(bus)).toList(),
        ),
        200,
      );
    }

    // POST /admin/buses/{id}/assign-driver
    if (request.method == 'POST' &&
        segments.length == 6 &&
        segments[5] == 'assign-driver') {
      final busId = int.tryParse(segments[4]);
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      final driverId = body['driver_id'] as int?;
      final busIndex = buses.indexWhere((bus) => bus['id'] == busId);

      if (busIndex == -1) {
        return _json(_error('Bus not found.', 404), 404);
      }
      if (driverId == null) {
        return _json(
          _error('Validation failed.', 422, {
            'driver_id': ['The driver id field is required.'],
          }),
          422,
        );
      }

      final bus = buses[busIndex];
      if (bus['status'] != 'active') {
        return _json(
          _error('Only active buses can receive a driver assignment.', 409),
          409,
        );
      }

      final driverIndex = drivers.indexWhere(
        (driver) => driver['id'] == driverId,
      );
      if (driverIndex == -1) {
        return _json(_error('Driver not found.', 404), 404);
      }

      final driver = drivers[driverIndex];
      if (driver['status'] != 'available' || driver['assigned_bus'] != null) {
        return _json(
          _error('Selected driver is not available for assignment.', 409),
          409,
        );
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

      return _json(
        _success('Driver assigned successfully.', {
          'bus_id': bus['id'],
          'bus_number': bus['bus_number'],
          'registration_number': bus['registration_number'],
          'bus_status': bus['status'],
          'driver_id': driver['id'],
          'driver_name': driver['name'],
          'driver_status': driver['status'],
        }),
        200,
      );
    }

    return _json(_error('Resource not found.', 404), 404);
  }

  http.Response _handleDrivers(http.Request request, List<String> segments) {
    if (request.method == 'GET' && segments.length == 4) {
      final status = request.url.queryParameters['status'];
      List<Map<String, dynamic>> filtered = drivers;
      if (status != null && status.isNotEmpty) {
        if (status == 'available') {
          filtered = drivers
              .where(
                (driver) =>
                    driver['status'] == 'available' &&
                    driver['assigned_bus'] == null,
              )
              .toList();
        } else {
          filtered = drivers
              .where((driver) => driver['status'] == status)
              .toList();
        }
      }
      return _json(
        _success(
          'Drivers retrieved successfully.',
          filtered.map((driver) => Map<String, dynamic>.from(driver)).toList(),
        ),
        200,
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
      return _json(
        _success(
          'Driver registered successfully.',
          Map<String, dynamic>.from(driver),
        ),
        201,
      );
    }

    final id = int.tryParse(segments.length > 4 ? segments[4] : '');
    final index = id == null
        ? -1
        : drivers.indexWhere((driver) => driver['id'] == id);
    if (index == -1) {
      return _json(_error('Driver not found.', 404), 404);
    }

    if (request.method == 'GET' && segments.length == 5) {
      return _json(
        _success(
          'Driver details retrieved successfully.',
          Map<String, dynamic>.from(drivers[index]),
        ),
        200,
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
      return _json(
        _success(
          'Driver updated successfully.',
          Map<String, dynamic>.from(driver),
        ),
        200,
      );
    }

    if (request.method == 'DELETE' && segments.length == 5) {
      final driver = drivers[index];
      if (driver['assigned_bus'] != null) {
        return _json(
          _error(
            'Driver cannot be deleted because they have an active bus assignment. Update the driver status to Inactive instead.',
            409,
          ),
          409,
        );
      }
      drivers.removeAt(index);
      return _json(_success('Driver deleted successfully.', null), 200);
    }

    return _json(_error('Resource not found.', 404), 404);
  }
}

AdminManagementService _buildService(_FakeDriverBackend backend) {
  return AdminManagementService(
    apiService: ApiService(client: MockClient(backend.handle)),
    storageService: AuthStorageService(),
  );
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

  testWidgets('AdminDashboard exposes Driver Management actions', (
    tester,
  ) async {
    _useLargeSurface(tester);

    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.lightTheme, home: const AdminDashboard()),
    );

    expect(find.text('Driver Management'), findsOneWidget);
    expect(
      find.widgetWithText(OutlinedButton, 'Manage Drivers'),
      findsOneWidget,
    );
    expect(
      find.widgetWithText(OutlinedButton, 'Add New Driver'),
      findsOneWidget,
    );
    expect(
      find.widgetWithText(ElevatedButton, 'Assign Driver'),
      findsOneWidget,
    );
  });

  testWidgets('Admin can list, view, add, edit and deactivate drivers', (
    tester,
  ) async {
    _useLargeSurface(tester);

    final storage = AuthStorageService();
    await storage.saveToken('admin-token');
    final backend = _FakeDriverBackend();
    final service = _buildService(backend);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: DriverListScreen(adminService: service),
        routes: {
          AppRoutes.addDriver: (_) => AddDriverScreen(adminService: service),
          AppRoutes.editDriver: (_) => EditDriverScreen(adminService: service),
          AppRoutes.driverDetail: (_) =>
              DriverDetailScreen(adminService: service),
        },
      ),
    );
    await tester.pumpAndSettle();

    // Driver list shows required information and actions.
    expect(find.text('Driver Management'), findsOneWidget);
    expect(find.text('Ravi Kumar'), findsOneWidget);
    expect(find.text('Phone: 9876543210'), findsOneWidget);
    expect(find.text('Email: ravi@example.com'), findsOneWidget);
    expect(find.text('Available'), findsOneWidget);
    expect(find.text('Priya Sharma'), findsOneWidget);
    expect(find.text('Phone: 9123456780'), findsOneWidget);
    expect(find.text('Email: priya@example.com'), findsOneWidget);
    expect(find.text('Assigned'), findsOneWidget);
    expect(find.text('Assigned Bus: DEF-5678'), findsOneWidget);
    expect(
      find.widgetWithText(OutlinedButton, 'View Details'),
      findsNWidgets(2),
    );
    expect(find.widgetWithText(OutlinedButton, 'Edit'), findsNWidgets(2));

    // Open Add Driver and verify field validation.
    await tester.tap(find.widgetWithText(FloatingActionButton, 'Add Driver'));
    await tester.pumpAndSettle();
    expect(find.text('Add Driver'), findsOneWidget);

    await tester.ensureVisible(
      find.widgetWithText(ElevatedButton, 'Save Driver'),
    );
    await tester.tap(find.widgetWithText(ElevatedButton, 'Save Driver'));
    await tester.pumpAndSettle();

    expect(find.text('Name is required'), findsOneWidget);
    expect(find.text('Phone number is required'), findsOneWidget);
    expect(find.text('Email is required'), findsOneWidget);
    expect(find.text('License number is required'), findsOneWidget);
    expect(find.text('License expiry date is required'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(0), 'Ramesh Kumar');
    await tester.enterText(find.byType(TextFormField).at(1), '12345');
    await tester.enterText(find.byType(TextFormField).at(2), 'bad-email');
    await tester.enterText(find.byType(TextFormField).at(3), 'LIC-003');
    await tester.enterText(find.byType(TextFormField).at(4), '2030-12-31');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Save Driver'));
    await tester.pumpAndSettle();

    expect(find.text('Enter a valid 10-digit phone number'), findsOneWidget);
    expect(find.text('Enter a valid email address'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(1), '9000000001');
    await tester.enterText(
      find.byType(TextFormField).at(2),
      'ramesh@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(5), '7');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Save Driver'));
    await tester.pumpAndSettle();

    final postRequest = backend.requests.firstWhere(
      (request) =>
          request.method == 'POST' &&
          request.url.path == '/api/v1/admin/drivers',
    );
    final postBody = jsonDecode(postRequest.body) as Map<String, dynamic>;
    expect(postRequest.headers['authorization'], 'Bearer admin-token');
    expect(postBody, {
      'name': 'Ramesh Kumar',
      'phone': '9000000001',
      'email': 'ramesh@example.com',
      'license_number': 'LIC-003',
      'license_expiry': '2030-12-31',
      'experience_years': 7,
      'status': 'available',
    });
    expect(find.text('Ramesh Kumar'), findsOneWidget);
    expect(find.text('Phone: 9000000001'), findsOneWidget);
    expect(find.text('Email: ramesh@example.com'), findsOneWidget);
    expect(
      find.text('Driver "Ramesh Kumar" added successfully.'),
      findsOneWidget,
    );

    // View driver details and edit through the detail screen.
    final rameshCard = find.ancestor(
      of: find.text('Ramesh Kumar'),
      matching: find.byType(Card),
    );
    await tester.tap(
      find.descendant(
        of: rameshCard,
        matching: find.widgetWithText(OutlinedButton, 'View Details'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Driver Details'), findsOneWidget);
    expect(find.text('LIC-003'), findsOneWidget);
    expect(find.text('7 years'), findsOneWidget);
    expect(find.text('No bus assigned'), findsOneWidget);

    await tester.tap(find.widgetWithText(ElevatedButton, 'Edit Driver'));
    await tester.pumpAndSettle();
    expect(find.text('Edit Driver'), findsOneWidget);

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'Ramesh Kumar Updated',
    );
    await tester.enterText(find.byType(TextFormField).at(1), '9000000002');
    await tester.enterText(find.byType(TextFormField).at(5), '8');
    await tester.ensureVisible(
      find.widgetWithText(ElevatedButton, 'Save Changes'),
    );
    await tester.tap(find.widgetWithText(ElevatedButton, 'Save Changes'));
    await tester.pumpAndSettle();

    final putRequest = backend.requests.firstWhere(
      (request) =>
          request.method == 'PUT' &&
          request.url.path == '/api/v1/admin/drivers/3',
    );
    final putBody = jsonDecode(putRequest.body) as Map<String, dynamic>;
    expect(putBody, {
      'name': 'Ramesh Kumar Updated',
      'phone': '9000000002',
      'email': 'ramesh@example.com',
      'license_number': 'LIC-003',
      'license_expiry': '2030-12-31',
      'experience_years': 8,
      'status': 'available',
    });
    expect(putBody.containsKey('password'), isFalse);
    expect(putBody.containsKey('role'), isFalse);
    expect(putBody.containsKey('user_id'), isFalse);

    // Detail screen refreshed from API after edit.
    expect(find.text('Driver Details'), findsOneWidget);
    expect(find.text('Ramesh Kumar Updated'), findsWidgets);
    expect(find.text('9000000002'), findsOneWidget);

    // Returning to the driver list refreshes the displayed information.
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Driver Management'), findsOneWidget);
    expect(find.text('Ramesh Kumar Updated'), findsOneWidget);
    expect(find.text('Phone: 9000000002'), findsOneWidget);

    // Deactivate the driver from the card menu.
    final updatedCard = find.ancestor(
      of: find.text('Ramesh Kumar Updated'),
      matching: find.byType(Card),
    );
    await tester.tap(
      find.descendant(
        of: updatedCard,
        matching: find.byTooltip('More driver actions'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Deactivate'));
    await tester.pumpAndSettle();

    final deactivateRequest = backend.requests.lastWhere(
      (request) =>
          request.method == 'PUT' &&
          request.url.path == '/api/v1/admin/drivers/3',
    );
    expect(jsonDecode(deactivateRequest.body), {'status': 'inactive'});
    expect(
      find.text('Driver "Ramesh Kumar Updated" deactivated successfully.'),
      findsOneWidget,
    );
    expect(find.text('Inactive'), findsOneWidget);
  });

  testWidgets(
    'Admin can select a bus and available driver, assign and refresh data',
    (tester) async {
      _useLargeSurface(tester);

      final storage = AuthStorageService();
      await storage.saveToken('admin-token');
      final backend = _FakeDriverBackend();
      final service = _buildService(backend);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: DriverAssignmentScreen(adminService: service),
        ),
      );
      await tester.pumpAndSettle();

      // Initial data comes from the API, not hardcoded values.
      final initialGetRequests = backend.requests.where(
        (request) => request.method == 'GET',
      );
      expect(
        initialGetRequests.any(
          (request) => request.url.path == '/api/v1/admin/buses',
        ),
        isTrue,
      );
      final driverGet = initialGetRequests.firstWhere(
        (request) => request.url.path == '/api/v1/admin/drivers',
      );
      expect(driverGet.url.queryParameters['status'], 'available');

      expect(find.text('Driver Assignment'), findsOneWidget);
      expect(find.text('Select Bus'), findsOneWidget);
      expect(find.text('Bus Capacity'), findsOneWidget);
      expect(find.text('40 Seats'), findsOneWidget);
      expect(find.text('Select Available Driver'), findsOneWidget);
      expect(find.text('Ravi Kumar'), findsOneWidget);
      expect(find.text('Current Status'), findsOneWidget);
      expect(find.text('Available'), findsWidgets);
      expect(find.text('Current Assignment'), findsOneWidget);
      expect(find.text('Not assigned'), findsOneWidget);

      // Submit assignment through the Laravel API.
      await tester.ensureVisible(
        find.widgetWithText(ElevatedButton, 'Assign Driver'),
      );
      await tester.tap(find.widgetWithText(ElevatedButton, 'Assign Driver'));
      await tester.pumpAndSettle();

      final assignRequest = backend.requests.firstWhere(
        (request) =>
            request.method == 'POST' &&
            request.url.path == '/api/v1/admin/buses/1/assign-driver',
      );
      expect(assignRequest.headers['authorization'], 'Bearer admin-token');
      expect(jsonDecode(assignRequest.body), {'driver_id': 1});

      // API response is displayed on the screen.
      expect(find.text('API Response'), findsOneWidget);
      expect(find.text('Driver assigned successfully.'), findsOneWidget);
      expect(find.text('Bus: ABC-1234 (active)'), findsOneWidget);
      expect(find.text('Driver: Ravi Kumar (assigned)'), findsOneWidget);

      // Bus and available driver data were refreshed after the assignment.
      final refreshedGets = backend.requests.where(
        (request) =>
            request.method == 'GET' &&
            request.url.path == '/api/v1/admin/buses',
      );
      expect(refreshedGets.length, greaterThanOrEqualTo(2));
      final refreshedDrivers = backend.requests.where(
        (request) =>
            request.method == 'GET' &&
            request.url.path == '/api/v1/admin/drivers',
      );
      expect(refreshedDrivers.length, greaterThanOrEqualTo(2));

      expect(find.text('No available drivers found.'), findsOneWidget);
      expect(find.text('Ravi Kumar'), findsWidgets);
    },
  );

  testWidgets('DriverAssignmentScreen displays API assignment errors', (
    tester,
  ) async {
    _useLargeSurface(tester);

    final storage = AuthStorageService();
    await storage.saveToken('admin-token');
    final backend = _FakeDriverBackend();
    // Make the only active bus unavailable so the API returns a 409.
    backend.buses[0]['status'] = 'maintenance';
    backend.buses[0]['bus_status'] = 'Maintenance';
    backend.buses[1]['status'] = 'maintenance';
    backend.buses[1]['bus_status'] = 'Maintenance';
    backend.buses[1]['driver_id'] = null;
    backend.buses[1]['driver'] = null;
    backend.drivers[1]['status'] = 'available';
    backend.drivers[1]['availability_status'] = 'Available';
    backend.drivers[1]['assigned_bus'] = null;

    final service = _buildService(backend);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: DriverAssignmentScreen(adminService: service),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(
      find.widgetWithText(ElevatedButton, 'Assign Driver'),
    );
    await tester.tap(find.widgetWithText(ElevatedButton, 'Assign Driver'));
    await tester.pumpAndSettle();

    expect(find.text('Assignment Failed'), findsOneWidget);
    expect(
      find.text('Only active buses can receive a driver assignment.'),
      findsWidgets,
    );
    expect(find.text('API Response'), findsNothing);
  });
}
