import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:trekso_employee_app/core/app_theme.dart';
import 'package:trekso_employee_app/models/bus_route.dart';
import 'package:trekso_employee_app/screens/admin/add_route_screen.dart';
import 'package:trekso_employee_app/screens/admin/add_stop_screen.dart';
import 'package:trekso_employee_app/screens/admin/edit_route_screen.dart';
import 'package:trekso_employee_app/screens/admin/edit_stop_screen.dart';
import 'package:trekso_employee_app/screens/admin/route_list_screen.dart';
import 'package:trekso_employee_app/screens/admin/stop_management_screen.dart';
import 'package:trekso_employee_app/screens/admin_dashboard.dart';
import 'package:trekso_employee_app/services/admin_management_service.dart';
import 'package:trekso_employee_app/services/api_service.dart';
import 'package:trekso_employee_app/services/auth_storage_service.dart';
import 'package:trekso_employee_app/utils/app_routes.dart';

/// In-memory simulation of the Laravel route and route-stop management APIs.
class _FakeRouteBackend {
  _FakeRouteBackend() {
    routes.addAll([
      {
        'id': 1,
        'route_code': 'RTE-VJA-GNT',
        'route_name': 'Vijayawada to Guntur Express',
        'description': 'Daily office shuttle',
        'start_location': 'Vijayawada',
        'end_location': 'Guntur',
        'starting_point': 'Vijayawada',
        'destination': 'Guntur',
        'status': 'active',
        'route_status': 'Active',
        'stops_count': 4,
        'trips_count': 2,
      },
      {
        'id': 2,
        'route_code': 'RTE-GNT-TNL',
        'route_name': 'Guntur to Tenali Local',
        'description': null,
        'start_location': 'Guntur',
        'end_location': 'Tenali',
        'starting_point': 'Guntur',
        'destination': 'Tenali',
        'status': 'inactive',
        'route_status': 'Inactive',
        'stops_count': 0,
        'trips_count': 0,
      },
    ]);

    routeStops.addAll([
      {
        'route_stop_id': 1,
        'route_id': 1,
        'stop_id': 1,
        'stop_name': 'Vijayawada Bus Stand',
        'location': 'Vijayawada',
        'stop_order': 1,
        'pickup_available': true,
        'drop_available': true,
        'arrival_time': '08:00:00',
      },
      {
        'route_stop_id': 2,
        'route_id': 1,
        'stop_id': 2,
        'stop_name': 'Benz Circle',
        'location': 'Vijayawada',
        'stop_order': 2,
        'pickup_available': true,
        'drop_available': true,
        'arrival_time': '08:15:00',
      },
      {
        'route_stop_id': 3,
        'route_id': 1,
        'stop_id': 3,
        'stop_name': 'Ramavarappadu',
        'location': 'Vijayawada',
        'stop_order': 3,
        'pickup_available': true,
        'drop_available': true,
        'arrival_time': '08:30:00',
      },
      {
        'route_stop_id': 4,
        'route_id': 1,
        'stop_id': 4,
        'stop_name': 'College',
        'location': 'Guntur',
        'stop_order': 4,
        'pickup_available': false,
        'drop_available': true,
        'arrival_time': '09:00:00',
      },
    ]);
  }

  final List<Map<String, dynamic>> routes = [];
  final List<Map<String, dynamic>> routeStops = [];
  final List<http.Request> requests = [];
  int _nextRouteId = 3;
  int _nextStopId = 5;

  http.Response _json(Map<String, dynamic> body, int statusCode) {
    return http.Response(
      jsonEncode(body),
      statusCode,
      headers: {'content-type': 'application/json'},
    );
  }

  Map<String, dynamic> _success(
    String message,
    dynamic data, [
    int code = 200,
  ]) {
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

  Map<String, dynamic> _routeJson(Map<String, dynamic> route) {
    final copy = Map<String, dynamic>.from(route);
    copy['stops_count'] = routeStops
        .where((stop) => stop['route_id'] == route['id'])
        .length;
    copy['starting_point'] = copy['start_location'];
    copy['destination'] = copy['end_location'];
    return copy;
  }

  Map<String, dynamic> _clone(Map<String, dynamic> item) {
    return Map<String, dynamic>.from(item);
  }

  List<Map<String, dynamic>> _stopsForRoute(int routeId) {
    final stops = routeStops
        .where((stop) => stop['route_id'] == routeId)
        .map(_clone)
        .toList();
    stops.sort((a, b) {
      final compare = (a['stop_order'] as int).compareTo(
        b['stop_order'] as int,
      );
      if (compare != 0) return compare;
      return (a['route_stop_id'] as int).compareTo(b['route_stop_id'] as int);
    });
    return stops;
  }

  void _renumberRouteStops(int routeId) {
    final stops =
        routeStops.where((stop) => stop['route_id'] == routeId).toList()
          ..sort((a, b) {
            final compare = (a['stop_order'] as int).compareTo(
              b['stop_order'] as int,
            );
            if (compare != 0) return compare;
            return (a['route_stop_id'] as int).compareTo(
              b['route_stop_id'] as int,
            );
          });

    for (var index = 0; index < stops.length; index++) {
      stops[index]['stop_order'] = index + 1;
    }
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
        segments[2] != 'admin' ||
        segments[3] != 'routes') {
      return _json(_error('Resource not found.', 404), 404);
    }

    return _handleRoutes(request, segments);
  }

  http.Response _handleRoutes(http.Request request, List<String> segments) {
    if (segments.length == 4) {
      if (request.method == 'GET') {
        final status = request.url.queryParameters['status'];
        final filtered = status == null || status.isEmpty
            ? routes
            : routes
                  .where((route) => route['status'] == status.toLowerCase())
                  .toList();
        return _json(
          _success(
            'Routes retrieved successfully.',
            filtered.map(_routeJson).toList(growable: false),
          ),
          200,
        );
      }

      if (request.method == 'POST') {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        final name = (body['route_name'] as String? ?? '').trim();
        final code = (body['route_code'] as String? ?? '').trim().toUpperCase();
        final start = (body['start_location'] as String? ?? '').trim();
        final end = (body['end_location'] as String? ?? '').trim();
        final errors = <String, dynamic>{};

        if (name.isEmpty) {
          errors['route_name'] = ['The route name field is required.'];
        }
        if (code.isEmpty) {
          errors['route_code'] = ['The route code field is required.'];
        }
        if (start.isEmpty) {
          errors['start_location'] = ['The start location field is required.'];
        }
        if (end.isEmpty) {
          errors['end_location'] = ['The end location field is required.'];
        }
        if (start.isNotEmpty &&
            end.isNotEmpty &&
            start.toLowerCase() == end.toLowerCase()) {
          errors['end_location'] = [
            'Destination must be different from starting point.',
          ];
        }
        if (routes.any((route) => route['route_code'] == code)) {
          errors['route_code'] = ['The route code has already been taken.'];
        }
        if (errors.isNotEmpty) {
          return _json(_error('Validation failed.', 422, errors), 422);
        }

        final id = _nextRouteId++;
        final status = (body['status'] as String? ?? 'active').toLowerCase();
        final route = <String, dynamic>{
          'id': id,
          'route_code': code,
          'route_name': name,
          'description': body['description'],
          'start_location': start,
          'end_location': end,
          'starting_point': start,
          'destination': end,
          'status': status,
          'route_status': _ucfirst(status),
          'stops_count': 0,
          'trips_count': 0,
        };
        routes.add(route);
        return _json(
          _success('Route created successfully.', _routeJson(route), 201),
          201,
        );
      }

      return _json(_error('Resource not found.', 404), 404);
    }

    final routeId = int.tryParse(segments[4]);
    final routeIndex = routeId == null
        ? -1
        : routes.indexWhere((route) => route['id'] == routeId);
    if (routeIndex == -1) {
      return _json(_error('Route not found.', 404), 404);
    }
    final route = routes[routeIndex];

    if (segments.length == 5) {
      if (request.method == 'GET') {
        return _json(
          _success('Route details retrieved successfully.', _routeJson(route)),
          200,
        );
      }

      if (request.method == 'PUT') {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        for (final key in [
          'route_name',
          'route_code',
          'start_location',
          'end_location',
          'description',
        ]) {
          if (body.containsKey(key)) {
            route[key] = body[key];
          }
        }
        if (body.containsKey('route_code') && body['route_code'] is String) {
          route['route_code'] = (body['route_code'] as String).toUpperCase();
        }
        if (body.containsKey('status')) {
          final status = (body['status'] as String).toLowerCase();
          route['status'] = status;
          route['route_status'] = _ucfirst(status);
        }
        route['starting_point'] = route['start_location'];
        route['destination'] = route['end_location'];
        return _json(
          _success('Route updated successfully.', _routeJson(route)),
          200,
        );
      }

      return _json(_error('Resource not found.', 404), 404);
    }

    if (segments.length == 6 && segments[5] == 'status') {
      if (request.method == 'PATCH') {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        final status = (body['status'] as String? ?? '').toLowerCase();
        if (!const ['active', 'inactive'].contains(status)) {
          return _json(
            _error('Validation failed.', 422, {
              'status': ['The selected status is invalid.'],
            }),
            422,
          );
        }
        route['status'] = status;
        route['route_status'] = _ucfirst(status);
        return _json(
          _success('Route status updated successfully.', _routeJson(route)),
          200,
        );
      }
      return _json(_error('Resource not found.', 404), 404);
    }

    if (segments.length == 6 && segments[5] == 'stops') {
      if (request.method == 'GET') {
        return _json(
          _success(
            'Route stops retrieved successfully.',
            _stopsForRoute(routeId!),
          ),
          200,
        );
      }

      if (request.method == 'POST') {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        final name = (body['stop_name'] as String? ?? '').trim();
        final location = (body['location'] as String? ?? '').trim();
        final order = body['stop_order'];
        final errors = <String, dynamic>{};

        if (name.isEmpty) {
          errors['stop_name'] = ['The stop name field is required.'];
        }
        if (location.isEmpty) {
          errors['location'] = ['The location field is required.'];
        }
        if (order is! int || order < 1) {
          errors['stop_order'] = ['The stop order must be a positive integer.'];
        } else if (routeStops.any(
          (stop) => stop['route_id'] == routeId && stop['stop_order'] == order,
        )) {
          errors['stop_order'] = [
            'This stop order is already used in this route.',
          ];
        }
        if (name.isNotEmpty &&
            routeStops.any(
              (stop) =>
                  stop['route_id'] == routeId &&
                  (stop['stop_name'] as String).toLowerCase() ==
                      name.toLowerCase(),
            )) {
          errors['stop_name'] = [
            'A stop with this name already exists on this route.',
          ];
        }
        if (errors.isNotEmpty) {
          return _json(_error('Validation failed.', 422, errors), 422);
        }

        final stopId = _nextStopId++;
        final routeStop = <String, dynamic>{
          'route_stop_id': stopId,
          'route_id': routeId,
          'stop_id': stopId,
          'stop_name': name,
          'location': location,
          'stop_order': order,
          'pickup_available': body['pickup_available'] ?? true,
          'drop_available': body['drop_available'] ?? true,
          'arrival_time': body['arrival_time'],
        };
        routeStops.add(routeStop);
        return _json(
          _success('Route stop added successfully.', _clone(routeStop), 201),
          201,
        );
      }

      return _json(_error('Resource not found.', 404), 404);
    }

    if (segments.length == 7 && segments[5] == 'stops') {
      final stopId = int.tryParse(segments[6]);
      final stopIndex = stopId == null
          ? -1
          : routeStops.indexWhere(
              (stop) =>
                  stop['route_id'] == routeId && stop['stop_id'] == stopId,
            );
      if (stopIndex == -1) {
        return _json(_error('Stop not found on this route.', 404), 404);
      }
      final routeStop = routeStops[stopIndex];

      if (request.method == 'PUT') {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        final newName = body.containsKey('stop_name')
            ? (body['stop_name'] as String? ?? '').trim()
            : routeStop['stop_name'] as String;
        if (routeStops.any(
          (stop) =>
              stop['route_id'] == routeId &&
              stop['stop_id'] != stopId &&
              (stop['stop_name'] as String).toLowerCase() ==
                  newName.toLowerCase(),
        )) {
          return _json(
            _error('Validation failed.', 422, {
              'stop_name': [
                'A stop with this name already exists on this route.',
              ],
            }),
            422,
          );
        }

        final routeStopCount = routeStops
            .where((stop) => stop['route_id'] == routeId)
            .length;
        final hasOrder = body.containsKey('stop_order');
        final newOrder = hasOrder ? body['stop_order'] as int : null;
        if (hasOrder && (newOrder! < 1 || newOrder > routeStopCount)) {
          return _json(
            _error('Validation failed.', 422, {
              'stop_order': [
                'Stop order must be between 1 and $routeStopCount.',
              ],
            }),
            422,
          );
        }

        for (final key in ['stop_name', 'location']) {
          if (body.containsKey(key)) {
            routeStop[key] = body[key];
          }
        }
        for (final key in ['pickup_available', 'drop_available']) {
          if (body.containsKey(key)) {
            routeStop[key] = body[key];
          }
        }
        if (body.containsKey('arrival_time')) {
          routeStop['arrival_time'] = body['arrival_time'];
        }

        if (hasOrder && newOrder != routeStop['stop_order']) {
          final ordered =
              routeStops.where((stop) => stop['route_id'] == routeId).toList()
                ..sort((a, b) {
                  final compare = (a['stop_order'] as int).compareTo(
                    b['stop_order'] as int,
                  );
                  if (compare != 0) return compare;
                  return (a['route_stop_id'] as int).compareTo(
                    b['route_stop_id'] as int,
                  );
                });
          ordered.remove(routeStop);
          final position = (newOrder! - 1).clamp(0, ordered.length);
          ordered.insert(position, routeStop);
          for (var index = 0; index < ordered.length; index++) {
            ordered[index]['stop_order'] = index + 1;
          }
        } else {
          routeStop['stop_order'] = newOrder ?? routeStop['stop_order'];
        }

        return _json(
          _success('Route stop updated successfully.', _clone(routeStop)),
          200,
        );
      }

      if (request.method == 'DELETE') {
        routeStops.removeAt(stopIndex);
        _renumberRouteStops(routeId!);
        return _json(
          _success('Stop removed from route successfully.', null),
          200,
        );
      }

      return _json(_error('Resource not found.', 404), 404);
    }

    return _json(_error('Resource not found.', 404), 404);
  }
}

AdminManagementService _buildService(_FakeRouteBackend backend) {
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

Future<void> _saveAdminToken() async {
  await AuthStorageService().saveToken('admin-token');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    FlutterSecureStorage.setMockInitialValues(<String, String>{});
  });

  testWidgets('AdminDashboard exposes Route Management actions', (
    tester,
  ) async {
    _useLargeSurface(tester);

    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.lightTheme, home: const AdminDashboard()),
    );

    expect(find.text('Route Management'), findsOneWidget);
    expect(
      find.widgetWithText(ElevatedButton, 'Manage Routes'),
      findsOneWidget,
    );
    expect(
      find.widgetWithText(OutlinedButton, 'Add New Route'),
      findsOneWidget,
    );
  });

  testWidgets('Admin can list, add, edit and change route status', (
    tester,
  ) async {
    _useLargeSurface(tester);
    await _saveAdminToken();
    final backend = _FakeRouteBackend();
    final service = _buildService(backend);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: RouteListScreen(adminService: service),
        routes: {
          AppRoutes.addRoute: (_) => AddRouteScreen(adminService: service),
          AppRoutes.editRoute: (_) => EditRouteScreen(adminService: service),
          AppRoutes.stopManagement: (_) =>
              StopManagementScreen(adminService: service),
        },
      ),
    );
    await tester.pumpAndSettle();

    // Existing routes are loaded from the API.
    expect(find.text('Route Management'), findsOneWidget);
    expect(find.text('Vijayawada to Guntur Express'), findsOneWidget);
    expect(find.text('Route Code: RTE-VJA-GNT'), findsOneWidget);
    expect(find.text('Starting Point: Vijayawada'), findsOneWidget);
    expect(find.text('Destination: Guntur'), findsOneWidget);
    expect(find.text('Guntur to Tenali Local'), findsOneWidget);
    expect(find.text('Inactive'), findsOneWidget);
    expect(
      find.widgetWithText(OutlinedButton, 'Manage Stops'),
      findsNWidgets(2),
    );
    expect(find.widgetWithText(OutlinedButton, 'Edit Route'), findsNWidgets(2));

    // Open Add Route and check validation.
    await tester.tap(find.widgetWithText(FloatingActionButton, 'Add Route'));
    await tester.pumpAndSettle();
    expect(find.text('Add Route'), findsOneWidget);

    await tester.ensureVisible(
      find.widgetWithText(ElevatedButton, 'Save Route'),
    );
    await tester.tap(find.widgetWithText(ElevatedButton, 'Save Route'));
    await tester.pumpAndSettle();
    expect(find.text('Route name is required'), findsOneWidget);
    expect(find.text('Route code is required'), findsOneWidget);
    expect(find.text('Starting point is required'), findsOneWidget);
    expect(find.text('Destination is required'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(0), 'College Special');
    await tester.enterText(find.byType(TextFormField).at(1), 'rte-clg-01');
    await tester.enterText(find.byType(TextFormField).at(2), 'Vijayawada');
    await tester.enterText(find.byType(TextFormField).at(3), 'Vijayawada');
    await tester.ensureVisible(
      find.widgetWithText(ElevatedButton, 'Save Route'),
    );
    await tester.tap(find.widgetWithText(ElevatedButton, 'Save Route'));
    await tester.pumpAndSettle();
    expect(
      find.text('Destination must be different from starting point'),
      findsOneWidget,
    );

    await tester.enterText(find.byType(TextFormField).at(3), 'Mangalagiri');
    await tester.enterText(
      find.byType(TextFormField).at(4),
      'Special college route',
    );
    await tester.ensureVisible(
      find.widgetWithText(ElevatedButton, 'Save Route'),
    );
    await tester.tap(find.widgetWithText(ElevatedButton, 'Save Route'));
    await tester.pumpAndSettle();

    final postRequest = backend.requests.firstWhere(
      (request) =>
          request.method == 'POST' &&
          request.url.path == '/api/v1/admin/routes',
    );
    expect(postRequest.headers['authorization'], 'Bearer admin-token');
    expect(jsonDecode(postRequest.body), {
      'route_name': 'College Special',
      'route_code': 'RTE-CLG-01',
      'start_location': 'Vijayawada',
      'end_location': 'Mangalagiri',
      'description': 'Special college route',
      'status': 'active',
    });
    expect(find.text('College Special'), findsOneWidget);
    expect(find.text('Route Code: RTE-CLG-01'), findsOneWidget);
    expect(
      find.text('Route "College Special" created successfully.'),
      findsOneWidget,
    );

    // Edit the newly created route, including status.
    final newRouteCard = find.ancestor(
      of: find.text('College Special'),
      matching: find.byType(Card),
    );
    await tester.tap(
      find.descendant(
        of: newRouteCard,
        matching: find.widgetWithText(OutlinedButton, 'Edit Route'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Edit Route'), findsOneWidget);

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'College Special Express',
    );
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Inactive').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.widgetWithText(ElevatedButton, 'Save Changes'),
    );
    await tester.tap(find.widgetWithText(ElevatedButton, 'Save Changes'));
    await tester.pumpAndSettle();

    final putRequest = backend.requests.firstWhere(
      (request) =>
          request.method == 'PUT' &&
          request.url.path == '/api/v1/admin/routes/3',
    );
    expect(jsonDecode(putRequest.body), {
      'route_name': 'College Special Express',
      'route_code': 'RTE-CLG-01',
      'start_location': 'Vijayawada',
      'end_location': 'Mangalagiri',
      'description': 'Special college route',
      'status': 'inactive',
    });
    expect(find.text('College Special Express'), findsOneWidget);
    expect(
      find.text('Route "College Special Express" updated successfully.'),
      findsOneWidget,
    );

    // Activate the route through the card menu.
    final updatedCard = find.ancestor(
      of: find.text('College Special Express'),
      matching: find.byType(Card),
    );
    expect(
      find.descendant(of: updatedCard, matching: find.text('Inactive')),
      findsOneWidget,
    );
    await tester.tap(
      find.descendant(
        of: updatedCard,
        matching: find.byTooltip('More route actions'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Activate'));
    await tester.pumpAndSettle();

    final patchRequest = backend.requests.lastWhere(
      (request) =>
          request.method == 'PATCH' &&
          request.url.path == '/api/v1/admin/routes/3/status',
    );
    expect(jsonDecode(patchRequest.body), {'status': 'active'});
    expect(
      find.text('Route "College Special Express" activated successfully.'),
      findsOneWidget,
    );
  });

  testWidgets(
    'EditRouteScreen loads route details when opened with only an id',
    (tester) async {
      _useLargeSurface(tester);
      await _saveAdminToken();
      final backend = _FakeRouteBackend();
      final service = _buildService(backend);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: EditRouteScreen(routeId: 1, adminService: service),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Edit Route'), findsOneWidget);
      expect(find.text('Vijayawada to Guntur Express'), findsOneWidget);
      expect(find.text('RTE-VJA-GNT'), findsOneWidget);
      expect(
        backend.requests.any(
          (request) =>
              request.method == 'GET' &&
              request.url.path == '/api/v1/admin/routes/1',
        ),
        isTrue,
      );
    },
  );

  testWidgets(
    'Admin can view ordered route stops, add/edit/reorder and remove stops',
    (tester) async {
      _useLargeSurface(tester);
      await _saveAdminToken();
      final backend = _FakeRouteBackend();
      final service = _buildService(backend);
      final route = BusRoute.fromJson(backend.routes.first);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: StopManagementScreen(route: route, adminService: service),
          routes: {
            AppRoutes.addStop: (_) => AddStopScreen(adminService: service),
            AppRoutes.editStop: (_) => EditStopScreen(adminService: service),
          },
        ),
      );
      await tester.pumpAndSettle();

      // Route name at top and stops displayed in sequence with pickup/drop.
      expect(find.text('Stop Management'), findsOneWidget);
      expect(find.text('Vijayawada to Guntur Express'), findsOneWidget);
      expect(find.text('Route Code: RTE-VJA-GNT'), findsOneWidget);
      expect(find.text('Vijayawada -> Guntur'), findsOneWidget);
      expect(find.text('4 stops in sequence'), findsOneWidget);
      expect(find.text('Vijayawada Bus Stand'), findsOneWidget);
      expect(find.text('Benz Circle'), findsOneWidget);
      expect(find.text('Ramavarappadu'), findsOneWidget);
      expect(find.text('College'), findsOneWidget);
      expect(find.text('Pickup: No'), findsOneWidget);
      expect(find.text('Drop: Yes'), findsNWidgets(4));
      expect(
        find.widgetWithText(FloatingActionButton, 'Add Stop'),
        findsOneWidget,
      );

      final vijayawadaTop = tester.getTopLeft(
        find.text('Vijayawada Bus Stand'),
      );
      final benzTop = tester.getTopLeft(find.text('Benz Circle'));
      final collegeTop = tester.getTopLeft(find.text('College'));
      expect(vijayawadaTop.dy, lessThan(benzTop.dy));
      expect(benzTop.dy, lessThan(collegeTop.dy));

      // Open Add Stop and verify form validation and server error display.
      await tester.tap(find.widgetWithText(FloatingActionButton, 'Add Stop'));
      await tester.pumpAndSettle();
      expect(find.text('Add Stop'), findsOneWidget);
      expect(find.text('Route: Vijayawada to Guntur Express'), findsOneWidget);
      expect(
        find.widgetWithText(SwitchListTile, 'Pickup Point Available'),
        findsOneWidget,
      );
      expect(
        find.widgetWithText(SwitchListTile, 'Drop Point Available'),
        findsOneWidget,
      );

      await tester.ensureVisible(
        find.widgetWithText(ElevatedButton, 'Save Stop'),
      );
      await tester.tap(find.widgetWithText(ElevatedButton, 'Save Stop'));
      await tester.pumpAndSettle();
      expect(find.text('Stop name is required'), findsOneWidget);
      expect(find.text('Stop location or address is required'), findsOneWidget);

      await tester.enterText(
        find.byType(TextFormField).at(0),
        'Mangalagiri Bus Stop',
      );
      await tester.enterText(find.byType(TextFormField).at(1), 'Mangalagiri');
      await tester.enterText(find.byType(TextFormField).at(2), '0');
      await tester.ensureVisible(
        find.widgetWithText(ElevatedButton, 'Save Stop'),
      );
      await tester.tap(find.widgetWithText(ElevatedButton, 'Save Stop'));
      await tester.pumpAndSettle();
      expect(find.text('Stop order must be a positive number'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField).at(2), '1');
      await tester.ensureVisible(
        find.widgetWithText(ElevatedButton, 'Save Stop'),
      );
      await tester.tap(find.widgetWithText(ElevatedButton, 'Save Stop'));
      await tester.pumpAndSettle();
      expect(
        find.text('This stop order is already used in this route.'),
        findsOneWidget,
      );

      await tester.enterText(find.byType(TextFormField).at(2), '5');
      await tester.ensureVisible(
        find.widgetWithText(ElevatedButton, 'Save Stop'),
      );
      await tester.tap(find.widgetWithText(ElevatedButton, 'Save Stop'));
      await tester.pumpAndSettle();

      final addRequest = backend.requests.lastWhere(
        (request) =>
            request.method == 'POST' &&
            request.url.path == '/api/v1/admin/routes/1/stops',
      );
      expect(jsonDecode(addRequest.body), {
        'stop_name': 'Mangalagiri Bus Stop',
        'location': 'Mangalagiri',
        'stop_order': 5,
        'pickup_available': true,
        'drop_available': true,
      });
      expect(find.text('Mangalagiri Bus Stop'), findsOneWidget);
      expect(find.text('5 stops in sequence'), findsOneWidget);
      expect(
        find.text('Stop "Mangalagiri Bus Stop" added successfully.'),
        findsOneWidget,
      );

      // Edit the College stop: rename, move to order 1, enable pickup.
      final collegeCard = find.ancestor(
        of: find.text('College'),
        matching: find.byType(Card),
      );
      await tester.tap(
        find.descendant(of: collegeCard, matching: find.text('Edit')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Edit Stop'), findsOneWidget);

      await tester.enterText(
        find.byType(TextFormField).at(0),
        'College Main Gate',
      );
      await tester.enterText(
        find.byType(TextFormField).at(1),
        'Guntur Main Road',
      );
      await tester.enterText(find.byType(TextFormField).at(2), '1');
      await tester.tap(
        find.widgetWithText(SwitchListTile, 'Pickup Point Available'),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.widgetWithText(ElevatedButton, 'Save Changes'),
      );
      await tester.tap(find.widgetWithText(ElevatedButton, 'Save Changes'));
      await tester.pumpAndSettle();

      final editRequest = backend.requests.lastWhere(
        (request) =>
            request.method == 'PUT' &&
            request.url.path == '/api/v1/admin/routes/1/stops/4',
      );
      expect(jsonDecode(editRequest.body), {
        'stop_name': 'College Main Gate',
        'location': 'Guntur Main Road',
        'stop_order': 1,
        'pickup_available': true,
        'drop_available': true,
      });
      expect(find.text('College Main Gate'), findsOneWidget);
      expect(find.text('Pickup: No'), findsNothing);
      expect(
        find.text('Stop "College Main Gate" updated successfully.'),
        findsOneWidget,
      );

      final orderedAfterEdit =
          backend.routeStops.where((stop) => stop['route_id'] == 1).toList()
            ..sort(
              (a, b) =>
                  (a['stop_order'] as int).compareTo(b['stop_order'] as int),
            );
      expect(orderedAfterEdit.map((stop) => stop['stop_name']).toList(), [
        'College Main Gate',
        'Vijayawada Bus Stand',
        'Benz Circle',
        'Ramavarappadu',
        'Mangalagiri Bus Stop',
      ]);

      // Move the first stop down using the card control.
      final firstCard = find.ancestor(
        of: find.text('College Main Gate'),
        matching: find.byType(Card),
      );
      await tester.tap(
        find.descendant(
          of: firstCard,
          matching: find.byTooltip('Move stop down'),
        ),
      );
      await tester.pumpAndSettle();

      final moveRequest = backend.requests.lastWhere(
        (request) =>
            request.method == 'PUT' &&
            request.url.path == '/api/v1/admin/routes/1/stops/4',
      );
      expect(jsonDecode(moveRequest.body), {'stop_order': 2});
      expect(
        find.text('Stop "College Main Gate" moved to order 2.'),
        findsOneWidget,
      );

      // Remove Benz Circle and confirm automatic renumbering.
      final benzCard = find.ancestor(
        of: find.text('Benz Circle'),
        matching: find.byType(Card),
      );
      await tester.tap(
        find.descendant(of: benzCard, matching: find.text('Remove')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Remove Stop'), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, 'Remove'));
      await tester.pumpAndSettle();

      expect(
        backend.requests.any(
          (request) =>
              request.method == 'DELETE' &&
              request.url.path == '/api/v1/admin/routes/1/stops/2',
        ),
        isTrue,
      );
      expect(find.text('Benz Circle'), findsNothing);
      expect(find.text('4 stops in sequence'), findsOneWidget);
      expect(
        find.text('Stop "Benz Circle" removed successfully.'),
        findsOneWidget,
      );

      final remaining =
          backend.routeStops.where((stop) => stop['route_id'] == 1).toList()
            ..sort(
              (a, b) =>
                  (a['stop_order'] as int).compareTo(b['stop_order'] as int),
            );
      expect(remaining.map((stop) => stop['stop_order']).toList(), [
        1,
        2,
        3,
        4,
      ]);
    },
  );
}
