import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Securely stores the Sanctum access token using platform-backed secure
/// storage (Android Keystore / iOS Keychain).
///
/// Only the authentication token is stored here; the user's password is never
/// persisted, logged, or hardcoded.
class AuthStorageService {
  AuthStorageService({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  static const String tokenKey = 'access_token';

  final FlutterSecureStorage _storage;

  /// Saves the access token securely after a successful login.
  Future<void> saveToken(String token) async {
    await _storage.write(key: tokenKey, value: token);
  }

  /// Returns the stored access token, or `null` when unauthenticated.
  Future<String?> getToken() async {
    return _storage.read(key: tokenKey);
  }

  /// Removes the stored token during logout or when the token is invalid.
  Future<void> clearToken() async {
    await _storage.delete(key: tokenKey);
  }
}
