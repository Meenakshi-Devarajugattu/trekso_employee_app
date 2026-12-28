import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';

/// Error thrown when an API request fails.
class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() {
    return statusCode == null
        ? 'ApiException: $message'
        : 'ApiException($statusCode): $message';
  }
}

/// Low-level HTTP client used by all feature services.
///
/// UI code must never call this class directly; screens should depend on
/// feature services such as [AuthService].
class ApiService {
  ApiService({http.Client? client, String? baseUrl})
    : _client = client ?? http.Client(),
      _baseUrl = (baseUrl ?? ApiConfig.baseUrl).replaceAll(RegExp(r'/+$'), '');

  final http.Client _client;
  final String _baseUrl;

  Uri _buildUri(String path, [Map<String, String>? queryParameters]) {
    // Endpoints from ApiConfig are already absolute URLs; relative paths are
    // resolved against the configured base URL.
    final isAbsolute =
        path.startsWith('http://') || path.startsWith('https://');
    final uri = isAbsolute
        ? Uri.parse(path)
        : Uri.parse('$_baseUrl${path.startsWith('/') ? '' : '/'}$path');
    if (queryParameters == null || queryParameters.isEmpty) {
      return uri;
    }
    return uri.replace(queryParameters: queryParameters);
  }

  Map<String, String> _headers({String? token}) {
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  Future<dynamic> get(
    String path, {
    Map<String, String>? queryParameters,
    String? token,
  }) {
    return _send(
      () => _client.get(
        _buildUri(path, queryParameters),
        headers: _headers(token: token),
      ),
    );
  }

  Future<dynamic> post(
    String path, {
    Map<String, dynamic>? body,
    String? token,
  }) {
    return _send(
      () => _client.post(
        _buildUri(path),
        headers: _headers(token: token),
        body: jsonEncode(body ?? const <String, dynamic>{}),
      ),
    );
  }

  Future<dynamic> put(
    String path, {
    Map<String, dynamic>? body,
    String? token,
  }) {
    return _send(
      () => _client.put(
        _buildUri(path),
        headers: _headers(token: token),
        body: jsonEncode(body ?? const <String, dynamic>{}),
      ),
    );
  }

  Future<dynamic> delete(String path, {String? token}) {
    return _send(
      () => _client.delete(_buildUri(path), headers: _headers(token: token)),
    );
  }

  Future<dynamic> _send(Future<http.Response> Function() request) async {
    try {
      final response = await request().timeout(ApiConfig.timeout);
      return _handleResponse(response);
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw const ApiException(
        'Request timed out. Please check your connection and try again.',
      );
    } catch (_) {
      throw const ApiException(
        'Unable to reach the server. Please check your internet connection.',
      );
    }
  }

  dynamic _handleResponse(http.Response response) {
    dynamic decoded;
    if (response.body.isNotEmpty) {
      try {
        decoded = jsonDecode(response.body);
      } on FormatException {
        decoded = response.body;
      }
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return decoded;
    }

    String message;

    switch (response.statusCode) {
      case 401:
        message = 'Invalid email or password. Please try again.';
        break;
      case 403:
        message = 'You are not authorized to access this resource.';
        break;
      case 404:
        message = 'The requested service is unavailable.';
        break;
      case 422:
        message = 'Please check your details and try again.';
        break;
      case 429:
        message = 'Too many attempts. Please wait and try again.';
        break;
      default:
        message = response.statusCode >= 500
            ? 'Server error. Please try again later.'
            : 'Unable to complete your request. Please try again.';
    }

    throw ApiException(message, statusCode: response.statusCode);
  }

  /// Releases the underlying HTTP client resources.
  void dispose() {
    _client.close();
  }
}
