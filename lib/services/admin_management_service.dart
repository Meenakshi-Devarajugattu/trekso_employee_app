import '../config/api_config.dart';
import '../models/bus.dart';
import '../models/bus_route.dart';
import '../models/driver.dart';
import '../models/driver_assignment.dart';
import '../models/route_stop.dart';
import 'api_service.dart';
import 'auth_storage_service.dart';

/// Handles protected administrator bus, driver, route and stop endpoints.
class AdminManagementService {
  AdminManagementService({
    ApiService? apiService,
    AuthStorageService? storageService,
  }) : _api = apiService ?? ApiService(),
       _storageService = storageService ?? AuthStorageService();

  final ApiService _api;
  final AuthStorageService _storageService;

  Future<List<Bus>> fetchBuses({String? status}) async {
    final token = await _requireToken();

    try {
      final response = await _api.get(
        ApiConfig.adminBuses,
        queryParameters: status == null || status.isEmpty
            ? null
            : {'status': status},
        token: token,
      );

      return _parseList(
        response,
      ).map((item) => Bus.fromJson(item)).toList(growable: false);
    } on ApiException catch (error) {
      await _clearSessionIfRejected(error);
      rethrow;
    }
  }

  Future<Bus> fetchBus(int id) async {
    final token = await _requireToken();

    try {
      final response = await _api.get(
        '${ApiConfig.adminBuses}/$id',
        token: token,
      );
      return Bus.fromJson(_parseObject(response));
    } on ApiException catch (error) {
      await _clearSessionIfRejected(error);
      rethrow;
    }
  }

  Future<Bus> createBus({
    required String registrationNumber,
    required int capacity,
    required String status,
  }) async {
    final token = await _requireToken();

    try {
      final response = await _api.post(
        ApiConfig.adminBuses,
        token: token,
        body: {
          'registration_number': registrationNumber.trim(),
          'capacity': capacity,
          'status': status.trim().toLowerCase(),
        },
      );
      return Bus.fromJson(_parseObject(response));
    } on ApiException catch (error) {
      await _clearSessionIfRejected(error);
      rethrow;
    }
  }

  Future<Bus> updateBus(
    int id, {
    String? registrationNumber,
    int? capacity,
    String? status,
  }) async {
    final token = await _requireToken();

    final body = <String, dynamic>{};
    if (registrationNumber != null) {
      body['registration_number'] = registrationNumber.trim();
    }
    if (capacity != null) {
      body['capacity'] = capacity;
    }
    if (status != null) {
      body['status'] = status.trim().toLowerCase();
    }

    try {
      final response = await _api.put(
        '${ApiConfig.adminBuses}/$id',
        token: token,
        body: body,
      );
      return Bus.fromJson(_parseObject(response));
    } on ApiException catch (error) {
      await _clearSessionIfRejected(error);
      rethrow;
    }
  }

  Future<void> deleteBus(int id) async {
    final token = await _requireToken();

    try {
      await _api.delete('${ApiConfig.adminBuses}/$id', token: token);
    } on ApiException catch (error) {
      await _clearSessionIfRejected(error);
      rethrow;
    }
  }

  Future<DriverAssignment> assignDriver({
    required int busId,
    required int driverId,
  }) async {
    final token = await _requireToken();

    try {
      final response = await _api.post(
        '${ApiConfig.adminBuses}/$busId/assign-driver',
        token: token,
        body: {'driver_id': driverId},
      );
      final message = response is Map && response['message'] is String
          ? (response['message'] as String).trim()
          : 'Driver assigned successfully.';

      return DriverAssignment.fromJson(
        _parseObject(response),
        message: message.isEmpty ? 'Driver assigned successfully.' : message,
      );
    } on ApiException catch (error) {
      await _clearSessionIfRejected(error);
      rethrow;
    }
  }

  Future<List<Driver>> fetchDrivers({String? status}) async {
    final token = await _requireToken();

    try {
      final response = await _api.get(
        ApiConfig.adminDrivers,
        queryParameters: status == null || status.isEmpty
            ? null
            : {'status': status},
        token: token,
      );

      return _parseList(
        response,
      ).map((item) => Driver.fromJson(item)).toList(growable: false);
    } on ApiException catch (error) {
      await _clearSessionIfRejected(error);
      rethrow;
    }
  }

  Future<Driver> fetchDriver(int id) async {
    final token = await _requireToken();

    try {
      final response = await _api.get(
        '${ApiConfig.adminDrivers}/$id',
        token: token,
      );
      return Driver.fromJson(_parseObject(response));
    } on ApiException catch (error) {
      await _clearSessionIfRejected(error);
      rethrow;
    }
  }

  Future<Driver> createDriver({
    required String name,
    required String phone,
    required String email,
    required String licenseNumber,
    required String licenseExpiry,
    required int experienceYears,
    required String status,
    String? password,
    String? driverCode,
  }) async {
    final token = await _requireToken();

    final body = <String, dynamic>{
      'name': name.trim(),
      'phone': phone.trim(),
      'email': email.trim().toLowerCase(),
      'license_number': licenseNumber.trim(),
      'license_expiry': licenseExpiry.trim(),
      'experience_years': experienceYears,
      'status': status.trim().toLowerCase(),
    };
    if (password != null && password.isNotEmpty) {
      body['password'] = password;
    }
    if (driverCode != null && driverCode.trim().isNotEmpty) {
      body['driver_code'] = driverCode.trim();
    }

    try {
      final response = await _api.post(
        ApiConfig.adminDrivers,
        token: token,
        body: body,
      );
      return Driver.fromJson(_parseObject(response));
    } on ApiException catch (error) {
      await _clearSessionIfRejected(error);
      rethrow;
    }
  }

  Future<Driver> updateDriver(
    int id, {
    String? name,
    String? phone,
    String? email,
    String? licenseNumber,
    String? licenseExpiry,
    int? experienceYears,
    String? status,
  }) async {
    final token = await _requireToken();

    final body = <String, dynamic>{};
    if (name != null) {
      body['name'] = name.trim();
    }
    if (phone != null) {
      body['phone'] = phone.trim();
    }
    if (email != null) {
      body['email'] = email.trim().toLowerCase();
    }
    if (licenseNumber != null) {
      body['license_number'] = licenseNumber.trim();
    }
    if (licenseExpiry != null) {
      body['license_expiry'] = licenseExpiry.trim();
    }
    if (experienceYears != null) {
      body['experience_years'] = experienceYears;
    }
    if (status != null) {
      body['status'] = status.trim().toLowerCase();
    }

    try {
      final response = await _api.put(
        '${ApiConfig.adminDrivers}/$id',
        token: token,
        body: body,
      );
      return Driver.fromJson(_parseObject(response));
    } on ApiException catch (error) {
      await _clearSessionIfRejected(error);
      rethrow;
    }
  }

  Future<Driver> updateDriverStatus(int id, String status) {
    return updateDriver(id, status: status);
  }

  Future<void> deleteDriver(int id) async {
    final token = await _requireToken();

    try {
      await _api.delete('${ApiConfig.adminDrivers}/$id', token: token);
    } on ApiException catch (error) {
      await _clearSessionIfRejected(error);
      rethrow;
    }
  }

  Future<List<BusRoute>> fetchRoutes({String? status}) async {
    final token = await _requireToken();

    try {
      final response = await _api.get(
        ApiConfig.adminRoutes,
        queryParameters: status == null || status.isEmpty
            ? null
            : {'status': status},
        token: token,
      );

      return _parseList(
        response,
      ).map((item) => BusRoute.fromJson(item)).toList(growable: false);
    } on ApiException catch (error) {
      await _clearSessionIfRejected(error);
      rethrow;
    }
  }

  Future<BusRoute> fetchRoute(int id) async {
    final token = await _requireToken();

    try {
      final response = await _api.get(
        '${ApiConfig.adminRoutes}/$id',
        token: token,
      );
      return BusRoute.fromJson(_parseObject(response));
    } on ApiException catch (error) {
      await _clearSessionIfRejected(error);
      rethrow;
    }
  }

  Future<BusRoute> createRoute({
    required String routeName,
    required String routeCode,
    required String startLocation,
    required String endLocation,
    String? description,
    String status = 'active',
  }) async {
    final token = await _requireToken();
    final body = <String, dynamic>{
      'route_name': routeName.trim(),
      'route_code': routeCode.trim().toUpperCase(),
      'start_location': startLocation.trim(),
      'end_location': endLocation.trim(),
      'status': status.trim().toLowerCase(),
    };
    final trimmedDescription = description?.trim();
    if (trimmedDescription != null && trimmedDescription.isNotEmpty) {
      body['description'] = trimmedDescription;
    }

    try {
      final response = await _api.post(
        ApiConfig.adminRoutes,
        token: token,
        body: body,
      );
      return BusRoute.fromJson(_parseObject(response));
    } on ApiException catch (error) {
      await _clearSessionIfRejected(error);
      rethrow;
    }
  }

  Future<BusRoute> updateRoute(
    int id, {
    String? routeName,
    String? routeCode,
    String? startLocation,
    String? endLocation,
    String? description,
    String? status,
  }) async {
    final token = await _requireToken();
    final body = <String, dynamic>{};

    if (routeName != null) {
      body['route_name'] = routeName.trim();
    }
    if (routeCode != null) {
      body['route_code'] = routeCode.trim().toUpperCase();
    }
    if (startLocation != null) {
      body['start_location'] = startLocation.trim();
    }
    if (endLocation != null) {
      body['end_location'] = endLocation.trim();
    }
    if (description != null) {
      final trimmed = description.trim();
      body['description'] = trimmed.isEmpty ? null : trimmed;
    }
    if (status != null) {
      body['status'] = status.trim().toLowerCase();
    }

    try {
      final response = await _api.put(
        '${ApiConfig.adminRoutes}/$id',
        token: token,
        body: body,
      );
      return BusRoute.fromJson(_parseObject(response));
    } on ApiException catch (error) {
      await _clearSessionIfRejected(error);
      rethrow;
    }
  }

  Future<BusRoute> updateRouteStatus(int id, String status) async {
    final token = await _requireToken();

    try {
      final response = await _api.patch(
        '${ApiConfig.adminRoutes}/$id/status',
        token: token,
        body: {'status': status.trim().toLowerCase()},
      );
      return BusRoute.fromJson(_parseObject(response));
    } on ApiException catch (error) {
      await _clearSessionIfRejected(error);
      rethrow;
    }
  }

  Future<List<RouteStop>> fetchRouteStops(int routeId) async {
    final token = await _requireToken();

    try {
      final response = await _api.get(
        '${ApiConfig.adminRoutes}/$routeId/stops',
        token: token,
      );

      return _parseList(
        response,
      ).map((item) => RouteStop.fromJson(item)).toList(growable: false);
    } on ApiException catch (error) {
      await _clearSessionIfRejected(error);
      rethrow;
    }
  }

  Future<RouteStop> createRouteStop(
    int routeId, {
    required String stopName,
    required String location,
    required int stopOrder,
    required bool pickupAvailable,
    required bool dropAvailable,
    String? arrivalTime,
  }) async {
    final token = await _requireToken();
    final body = <String, dynamic>{
      'stop_name': stopName.trim(),
      'location': location.trim(),
      'stop_order': stopOrder,
      'pickup_available': pickupAvailable,
      'drop_available': dropAvailable,
    };
    final trimmedArrival = arrivalTime?.trim();
    if (trimmedArrival != null && trimmedArrival.isNotEmpty) {
      body['arrival_time'] = trimmedArrival;
    }

    try {
      final response = await _api.post(
        '${ApiConfig.adminRoutes}/$routeId/stops',
        token: token,
        body: body,
      );
      return RouteStop.fromJson(_parseObject(response));
    } on ApiException catch (error) {
      await _clearSessionIfRejected(error);
      rethrow;
    }
  }

  Future<RouteStop> updateRouteStop(
    int routeId,
    int stopId, {
    String? stopName,
    String? location,
    int? stopOrder,
    bool? pickupAvailable,
    bool? dropAvailable,
    String? arrivalTime,
  }) async {
    final token = await _requireToken();
    final body = <String, dynamic>{};

    if (stopName != null) {
      body['stop_name'] = stopName.trim();
    }
    if (location != null) {
      body['location'] = location.trim();
    }
    if (stopOrder != null) {
      body['stop_order'] = stopOrder;
    }
    if (pickupAvailable != null) {
      body['pickup_available'] = pickupAvailable;
    }
    if (dropAvailable != null) {
      body['drop_available'] = dropAvailable;
    }
    if (arrivalTime != null) {
      final trimmed = arrivalTime.trim();
      body['arrival_time'] = trimmed.isEmpty ? null : trimmed;
    }

    try {
      final response = await _api.put(
        '${ApiConfig.adminRoutes}/$routeId/stops/$stopId',
        token: token,
        body: body,
      );
      return RouteStop.fromJson(_parseObject(response));
    } on ApiException catch (error) {
      await _clearSessionIfRejected(error);
      rethrow;
    }
  }

  Future<void> deleteRouteStop(int routeId, int stopId) async {
    final token = await _requireToken();

    try {
      await _api.delete(
        '${ApiConfig.adminRoutes}/$routeId/stops/$stopId',
        token: token,
      );
    } on ApiException catch (error) {
      await _clearSessionIfRejected(error);
      rethrow;
    }
  }

  Future<String> _requireToken() async {
    final token = await _storageService.getToken();
    if (token == null || token.isEmpty) {
      throw const ApiException(
        'No active session. Please log in again.',
        statusCode: 401,
      );
    }
    return token;
  }

  Future<void> _clearSessionIfRejected(ApiException error) async {
    if (error.statusCode == 401 || error.statusCode == 403) {
      await _storageService.clearToken();
    }
  }

  List<Map<String, dynamic>> _parseList(dynamic response) {
    final dynamic payload = response is Map && response.containsKey('data')
        ? response['data']
        : response;

    if (payload is List) {
      return payload
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList(growable: false);
    }

    throw const ApiException(
      'Unexpected response from the server. Please try again.',
    );
  }

  Map<String, dynamic> _parseObject(dynamic response) {
    if (response is Map && response['data'] is Map) {
      return Map<String, dynamic>.from(response['data'] as Map);
    }

    throw const ApiException(
      'Unexpected response from the server. Please try again.',
    );
  }
}
