import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:trekso_employee_app/core/app_theme.dart';
import 'package:trekso_employee_app/screens/admin/add_bus_screen.dart';
import 'package:trekso_employee_app/screens/admin/bus_list_screen.dart';
import 'package:trekso_employee_app/screens/admin/driver_list_screen.dart';
import 'package:trekso_employee_app/screens/admin/edit_bus_screen.dart';
import 'package:trekso_employee_app/screens/admin_dashboard.dart';
import 'package:trekso_employee_app/services/admin_management_service.dart';
import 'package:trekso_employee_app/services/api_service.dart';
import 'package:trekso_employee_app/services/auth_storage_service.dart';
import 'package:trekso_employee_app/utils/app_routes.dart';

/// In-memory simulation of the Laravel admin bus endpoints used by Task 06.
class _FakeAdminBackend {
  _FakeAdminBackend() {
    buses.addAll([
      {
        'id': 1,
        'bus_number': 'BUS-00000001',
        'registration_number': 'ABC-1234',
        'bus_model': 'Volvo',
        'seating_capacity': 40,
        'capacity': 40,
        'bus_status': 'Active',
        'status': 'active',
        'driver_id': 11,
        'driver': {
          'id': 11,
          'driver_code': 'DRV-00000011',
          'name': 'Ravi Kumar',
        },
      },
      {
        'id': 2,
        'bus_number': 'BUS-00000002',
        'registration_number': 'XYZ-5678',
        'bus_model': 'Ashok Leyland',
        'seating_capacity': 30,
        'capacity': 30,
        'bus_status': 'Maintenance',
        'status': 'maintenance',
        'driver_id': null,
        'driver': null,
      },
    ]);
  }

  final List<Map<String, dynamic>> buses = [];
  final List<Map<String, dynamic>> drivers = [
    {
      'id': 11,
      'driver_code': 'DRV-00000011',
      'name': 'Ravi Kumar',
      'phone': '9876543210',
      'email': 'ravi@example.com',
      'license_number': 'LIC-11',
      'license_expiry': '2028-01-01',
      'experience_years': 5,
      'status': 'assigned',
      'availability_status': 'Assigned',
      'assigned_bus': {
        'id': 1,
        'bus_number': 'BUS-00000001',
        'registration_number': 'ABC-1234',
        'bus_model': 'Volvo',
      },
    },
  ];
  final List<http.Request> requests = [];
  int _nextBusId = 3;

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
    // api / v1 / admin / buses [/ id]
    if (segments.length >= 4 &&
        segments[0] == 'api' &&
        segments[1] == 'v1' &&
        segments[2] == 'admin') {
      final resource = segments[3];

      if (resource == 'buses') {
        return _handleBuses(request, segments);
      }
      if (resource == 'drivers') {
        if (request.method == 'GET' && segments.length == 4) {
          return _json(
            _success('Drivers retrieved successfully.', drivers),
            200,
          );
        }
      }
    }

    return _json(_error('Resource not found.', 404), 404);
  }

  http.Response _handleBuses(http.Request request, List<String> segments) {
    if (request.method == 'GET' && segments.length == 4) {
      final status = request.url.queryParameters['status'];
      final filtered = status == null || status.isEmpty
          ? buses
          : buses.where((bus) => bus['status'] == status).toList();
      return _json(
        _success(
          'Buses retrieved successfully.',
          filtered.map((bus) => Map<String, dynamic>.from(bus)).toList(),
        ),
        200,
      );
    }

    if (request.method == 'POST' && segments.length == 4) {
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      final id = _nextBusId++;
      final status = (body['status'] as String).toLowerCase();
      final capacity = body['capacity'] as int;

      final bus = <String, dynamic>{
        'id': id,
        'bus_number': 'BUS-${id.toString().padLeft(8, '0')}',
        'registration_number': body['registration_number'],
        'bus_model': 'Not specified',
        'seating_capacity': capacity,
        'capacity': capacity,
        'bus_status': _ucfirst(status),
        'status': status,
        'driver_id': null,
        'driver': null,
      };
      buses.add(bus);
      return _json(
        _success(
          'Bus registered successfully.',
          Map<String, dynamic>.from(bus),
        ),
        201,
      );
    }

    final id = int.tryParse(segments.length > 4 ? segments[4] : '');
    final index = id == null ? -1 : buses.indexWhere((bus) => bus['id'] == id);
    if (index == -1) {
      return _json(_error('Bus not found.', 404), 404);
    }

    if (request.method == 'GET' && segments.length == 5) {
      return _json(
        _success(
          'Bus details retrieved successfully.',
          Map<String, dynamic>.from(buses[index]),
        ),
        200,
      );
    }

    if (request.method == 'PUT' && segments.length == 5) {
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      final bus = buses[index];

      if (body.containsKey('registration_number')) {
        bus['registration_number'] = body['registration_number'];
      }
      if (body.containsKey('capacity')) {
        bus['capacity'] = body['capacity'];
        bus['seating_capacity'] = body['capacity'];
      }
      if (body.containsKey('status')) {
        final status = (body['status'] as String).toLowerCase();
        bus['status'] = status;
        bus['bus_status'] = _ucfirst(status);
      }

      return _json(
        _success('Bus updated successfully.', Map<String, dynamic>.from(bus)),
        200,
      );
    }

    if (request.method == 'DELETE' && segments.length == 5) {
      buses.removeAt(index);
      return _json(_success('Bus deleted successfully.', null), 200);
    }

    return _json(_error('Resource not found.', 404), 404);
  }
}

AdminManagementService _buildService(_FakeAdminBackend backend) {
  return AdminManagementService(
    apiService: ApiService(client: MockClient(backend.handle)),
    storageService: AuthStorageService(),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    FlutterSecureStorage.setMockInitialValues(<String, String>{});
  });

  testWidgets(
    'AdminDashboard exposes the Bus Management section and navigation actions',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.lightTheme, home: const AdminDashboard()),
      );

      expect(find.text('Bus Management'), findsOneWidget);
      expect(
        find.widgetWithText(ElevatedButton, 'Manage Buses'),
        findsOneWidget,
      );
      expect(
        find.widgetWithText(OutlinedButton, 'Manage Drivers'),
        findsOneWidget,
      );
    },
  );

  testWidgets('Admin can list, register, edit, deactivate and delete buses', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final storage = AuthStorageService();
    await storage.saveToken('admin-token');
    final backend = _FakeAdminBackend();
    final service = _buildService(backend);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: BusListScreen(adminService: service),
        routes: {
          AppRoutes.addBus: (_) => AddBusScreen(adminService: service),
          AppRoutes.editBus: (_) => EditBusScreen(adminService: service),
        },
      ),
    );
    await tester.pumpAndSettle();

    // Bus list displays registration, capacity, status and assigned driver.
    expect(find.text('ABC-1234'), findsOneWidget);
    expect(find.text('Capacity: 40 seats'), findsOneWidget);
    expect(find.text('Active'), findsOneWidget);
    expect(find.text('Driver: Ravi Kumar'), findsOneWidget);
    expect(find.text('XYZ-5678'), findsOneWidget);
    expect(find.text('Maintenance'), findsOneWidget);
    expect(find.text('Driver: Not assigned'), findsOneWidget);

    // Open Add Bus screen and verify required/capacity validation.
    await tester.tap(find.widgetWithText(FloatingActionButton, 'Add Bus'));
    await tester.pumpAndSettle();
    expect(find.text('Add Bus'), findsOneWidget);

    await tester.ensureVisible(find.widgetWithText(ElevatedButton, 'Save Bus'));
    await tester.tap(find.widgetWithText(ElevatedButton, 'Save Bus'));
    await tester.pumpAndSettle();
    expect(find.text('Registration number is required'), findsOneWidget);
    expect(find.text('Capacity is required'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(0), 'NEW-9000');
    await tester.enterText(find.byType(TextFormField).at(1), '101');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Save Bus'));
    await tester.pumpAndSettle();
    expect(find.text('Capacity must not exceed 100 seats'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(1), '45');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Save Bus'));
    await tester.pumpAndSettle();

    // POST was sent with the correct payload and the list refreshed.
    final postRequest = backend.requests.firstWhere(
      (request) =>
          request.method == 'POST' && request.url.path == '/api/v1/admin/buses',
    );
    final postBody = jsonDecode(postRequest.body) as Map<String, dynamic>;
    expect(postRequest.headers['authorization'], 'Bearer admin-token');
    expect(postBody, {
      'registration_number': 'NEW-9000',
      'capacity': 45,
      'status': 'active',
    });
    expect(find.text('NEW-9000'), findsOneWidget);
    expect(
      find.text('Bus "NEW-9000" registered successfully.'),
      findsOneWidget,
    );

    // Edit the newly created bus.
    await tester.tap(find.widgetWithText(OutlinedButton, 'Edit').last);
    await tester.pumpAndSettle();
    expect(find.text('Edit Bus'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(0), 'NEW-9001');
    await tester.enterText(find.byType(TextFormField).at(1), '50');
    await tester.ensureVisible(
      find.widgetWithText(ElevatedButton, 'Save Changes'),
    );
    await tester.tap(find.widgetWithText(ElevatedButton, 'Save Changes'));
    await tester.pumpAndSettle();

    final putRequest = backend.requests.firstWhere(
      (request) =>
          request.method == 'PUT' &&
          request.url.path == '/api/v1/admin/buses/3',
    );
    final putBody = jsonDecode(putRequest.body) as Map<String, dynamic>;
    expect(putBody, {
      'registration_number': 'NEW-9001',
      'capacity': 50,
      'status': 'active',
    });
    expect(find.text('NEW-9001'), findsOneWidget);
    expect(find.text('Capacity: 50 seats'), findsOneWidget);
    expect(find.text('Bus "NEW-9001" updated successfully.'), findsOneWidget);

    // Deactivate the bus through the card menu.
    final newBusCard = find.ancestor(
      of: find.text('NEW-9001'),
      matching: find.byType(Card),
    );
    await tester.tap(
      find.descendant(
        of: newBusCard,
        matching: find.byTooltip('More bus actions'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Deactivate'));
    await tester.pumpAndSettle();

    final deactivateRequest = backend.requests.lastWhere(
      (request) =>
          request.method == 'PUT' &&
          request.url.path == '/api/v1/admin/buses/3',
    );
    expect(jsonDecode(deactivateRequest.body), {'status': 'inactive'});
    expect(
      find.text('Bus "NEW-9001" deactivated successfully.'),
      findsOneWidget,
    );

    // Delete the bus through the card menu and confirm the dialog.
    final deactivatedCard = find.ancestor(
      of: find.text('NEW-9001'),
      matching: find.byType(Card),
    );
    expect(
      find.descendant(of: deactivatedCard, matching: find.text('Inactive')),
      findsOneWidget,
    );
    await tester.tap(
      find.descendant(
        of: deactivatedCard,
        matching: find.byTooltip('More bus actions'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Delete Bus'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();

    expect(
      backend.requests
          .where(
            (request) =>
                request.method == 'DELETE' &&
                request.url.path == '/api/v1/admin/buses/3',
          )
          .length,
      1,
    );
    expect(find.text('NEW-9001'), findsNothing);
    expect(find.text('Bus "NEW-9001" deleted successfully.'), findsOneWidget);
  });

  testWidgets('DriverListScreen displays driver and assigned bus details', (
    tester,
  ) async {
    final storage = AuthStorageService();
    await storage.saveToken('admin-token');
    final service = _buildService(_FakeAdminBackend());

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: DriverListScreen(adminService: service),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Driver Management'), findsOneWidget);
    expect(find.text('Ravi Kumar'), findsOneWidget);
    expect(find.text('Assigned'), findsOneWidget);
    expect(find.text('Assigned Bus: ABC-1234'), findsOneWidget);
  });

  testWidgets('EditBusScreen loads bus details when opened with only an id', (
    tester,
  ) async {
    final storage = AuthStorageService();
    await storage.saveToken('admin-token');
    final backend = _FakeAdminBackend();
    final service = _buildService(backend);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: EditBusScreen(busId: 1, adminService: service),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Edit Bus'), findsOneWidget);
    expect(find.text('ABC-1234'), findsOneWidget);
    expect(find.text('40'), findsOneWidget);
    expect(
      backend.requests.any(
        (request) =>
            request.method == 'GET' &&
            request.url.path == '/api/v1/admin/buses/1',
      ),
      isTrue,
    );
  });
}
