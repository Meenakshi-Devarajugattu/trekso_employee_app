import '../config/api_config.dart';
import '../models/user_model.dart';
import 'api_service.dart';
import 'auth_storage_service.dart';

/// Handles authentication requests, maps responses to [UserModel], and
/// persists the Sanctum access token in secure storage.
class AuthService {
  AuthService({ApiService? apiService, AuthStorageService? storageService})
    : _api = apiService ?? ApiService(),
      _storageService = storageService ?? AuthStorageService();

  final ApiService _api;
  final AuthStorageService _storageService;

  Future<UserModel> login({
    required String email,
    required String password,
  }) async {
    try {
      final data = await _api.post(
        ApiConfig.login,
        body: {'email': email.trim(), 'password': password},
      );

      final user = _requireValidRole(_parseAuthResponse(data));
      await _persistToken(user.token);
      return user;
    } on ApiException catch (error) {
      if (error.statusCode == 401) {
        await _storageService.clearToken();
      }
      rethrow;
    }
  }

  Future<UserModel> register({
    required String name,
    required String email,
    required String password,
    String role = 'employee',
  }) async {
    final data = await _api.post(
      ApiConfig.register,
      body: {
        'name': name.trim(),
        'email': email.trim(),
        'password': password,
        'role': role,
      },
    );
    final user = _requireValidRole(_parseAuthResponse(data));
    await _persistToken(user.token);
    return user;
  }

  /// Fetches the authenticated user's profile using the securely stored token.
  ///
  /// A missing or server-rejected token is treated as an unauthenticated state.
  Future<UserModel> fetchProfile() async {
    final token = await _storageService.getToken();
    if (token == null || token.isEmpty) {
      throw const ApiException(
        'No active session. Please log in again.',
        statusCode: 401,
      );
    }

    try {
      final data = await _api.get(ApiConfig.profile, token: token);
      return _requireValidRole(_parseAuthResponse(data, token: token));
    } on ApiException catch (error) {
      if (error.statusCode == 401 || error.statusCode == 403) {
        await _storageService.clearToken();
      }
      rethrow;
    }
  }

  /// Revokes the current Sanctum token and always removes it locally.
  ///
  /// Returns true only when the server confirms the logout request.
  Future<bool> logout({String? token}) async {
    final authToken = token ?? await _storageService.getToken();

    try {
      if (authToken == null || authToken.isEmpty) {
        return false;
      }

      await _api.post(ApiConfig.logout, token: authToken);
      return true;
    } on ApiException {
      // Local logout still succeeds when the server cannot be reached.
      return false;
    } finally {
      await _storageService.clearToken();
    }
  }

  /// Rejects authenticated users whose backend role is missing or unknown.
  UserModel _requireValidRole(UserModel user) {
    if (user.role == UserRole.unknown) {
      throw const ApiException(
        'Your account has no valid role assigned. Please contact the administrator.',
        statusCode: 403,
      );
    }
    return user;
  }

  Future<void> _persistToken(String? token) async {
    if (token == null || token.isEmpty) {
      throw const ApiException(
        'Authentication response did not include an access token.',
      );
    }
    await _storageService.saveToken(token);
  }

  UserModel _parseAuthResponse(dynamic data, {String? token}) {
    if (data is! Map) {
      throw const ApiException('Unexpected response from server.');
    }

    final response = Map<String, dynamic>.from(data);

    // Unwrap the Laravel ApiResponse envelope:
    // { success, message, errors, data: { user, access_token, token_type } }
    final payload = response['data'] is Map
        ? Map<String, dynamic>.from(response['data'] as Map)
        : response;

    final userJson = payload['user'] is Map
        ? Map<String, dynamic>.from(payload['user'] as Map)
        : Map<String, dynamic>.from(payload);

    if (userJson['token'] == null) {
      userJson['token'] =
          token ??
          payload['access_token'] ??
          payload['token'] ??
          response['access_token'] ??
          response['token'];
    }

    return UserModel.fromJson(userJson);
  }
}
