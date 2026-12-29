import '../config/api_config.dart';
import '../models/employee_profile.dart';
import 'api_service.dart';
import 'auth_storage_service.dart';

/// Handles the employee's self-service profile endpoints.
///
/// Only the fields the backend permits (phone, address, department) are sent
/// when updating; read-only identity fields are never transmitted.
class EmployeeService {
  EmployeeService({ApiService? apiService, AuthStorageService? storageService})
    : _api = apiService ?? ApiService(),
      _storageService = storageService ?? AuthStorageService();

  final ApiService _api;
  final AuthStorageService _storageService;

  Future<EmployeeProfile> fetchProfile() async {
    final token = await _requireToken();

    try {
      final response = await _api.get(ApiConfig.employeeProfile, token: token);
      return _parseProfile(response);
    } on ApiException catch (error) {
      await _clearSessionIfRejected(error);
      rethrow;
    }
  }

  Future<EmployeeProfile> updateProfile({
    required String phone,
    String? address,
    String? department,
  }) async {
    final token = await _requireToken();

    final trimmedAddress = address?.trim() ?? '';
    final trimmedDepartment = department?.trim() ?? '';

    try {
      final response = await _api.put(
        ApiConfig.employeeProfile,
        token: token,
        body: {
          'phone': phone.trim(),
          'address': trimmedAddress.isEmpty ? null : trimmedAddress,
          'department': trimmedDepartment.isEmpty ? null : trimmedDepartment,
        },
      );
      return _parseProfile(response);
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

  EmployeeProfile _parseProfile(dynamic response) {
    if (response is Map && response['data'] is Map) {
      return EmployeeProfile.fromJson(
        Map<String, dynamic>.from(response['data'] as Map),
      );
    }

    throw const ApiException(
      'Unexpected response from the server. Please try again.',
    );
  }
}
