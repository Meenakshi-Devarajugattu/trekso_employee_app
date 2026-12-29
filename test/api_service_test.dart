import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:trekso_employee_app/config/api_config.dart';
import 'package:trekso_employee_app/models/user_model.dart';
import 'package:trekso_employee_app/services/api_service.dart';
import 'package:trekso_employee_app/services/auth_service.dart';
import 'package:trekso_employee_app/services/auth_storage_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    FlutterSecureStorage.setMockInitialValues(<String, String>{});
  });

  group('ApiConfig', () {
    test('points to the Laravel v1 API by default', () {
      expect(ApiConfig.baseUrl, 'http://10.0.2.2:8000/api/v1');
      expect(ApiConfig.login, '${ApiConfig.baseUrl}/login');
      expect(ApiConfig.logout, '${ApiConfig.baseUrl}/logout');
      expect(ApiConfig.profile, '${ApiConfig.baseUrl}/profile');
    });
  });

  group('ApiService', () {
    test('sends JSON and Bearer headers to absolute endpoints', () async {
      late http.Request captured;
      final client = MockClient((request) async {
        captured = request;
        return http.Response(
          jsonEncode({'success': true, 'message': 'ok', 'data': null}),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final api = ApiService(client: client);
      final result = await api.post(ApiConfig.logout, token: 'test-token');

      expect(result, isA<Map>());
      expect(captured.url.toString(), ApiConfig.logout);
      expect(captured.headers['accept'], 'application/json');
      expect(captured.headers['content-type'], 'application/json');
      expect(captured.headers['authorization'], 'Bearer test-token');
    });

    test('throws ApiException with the server message on failure', () async {
      final client = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'success': false,
            'message': 'Invalid email or password. Please try again.',
            'errors': null,
            'data': null,
          }),
          401,
          headers: {'content-type': 'application/json'},
        );
      });

      final api = ApiService(client: client);

      await expectLater(
        api.post(ApiConfig.login, body: {'email': 'a@b.com', 'password': 'x'}),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 401)
              .having(
                (e) => e.message,
                'message',
                'Invalid email or password. Please try again.',
              ),
        ),
      );
    });
  });

  group('UserModel', () {
    test('maps Laravel roles list and access_token', () {
      final driver = UserModel.fromJson({
        'id': 2,
        'name': 'Arjun Kumar',
        'email': 'arjun@example.com',
        'roles': ['Driver'],
        'access_token': 'token-abc',
      });

      expect(driver.role, UserRole.driver);
      expect(driver.token, 'token-abc');

      final admin = UserModel.fromJson({
        'id': 3,
        'name': 'Admin User',
        'email': 'admin@example.com',
        'roles': ['Transport Admin'],
      });

      expect(admin.role, UserRole.admin);
    });

    test('maps missing or unrecognized roles to unknown', () {
      final missingRole = UserModel.fromJson({
        'id': 4,
        'name': 'No Role',
        'email': 'norole@example.com',
      });
      expect(missingRole.role, UserRole.unknown);

      final unknownRole = UserModel.fromJson({
        'id': 5,
        'name': 'Guest',
        'email': 'guest@example.com',
        'roles': ['Guest'],
      });
      expect(unknownRole.role, UserRole.unknown);

      final legacyRole = UserModel.fromJson({
        'id': 6,
        'name': 'Legacy Admin',
        'email': 'admin@example.com',
        'role': 'admin',
      });
      expect(legacyRole.role, UserRole.admin);
    });
  });

  group('AuthStorageService', () {
    test('saves, retrieves, and clears the access token securely', () async {
      final storage = AuthStorageService();

      expect(await storage.getToken(), isNull);

      await storage.saveToken('secret-token');
      expect(await storage.getToken(), 'secret-token');

      final rawValues = await const FlutterSecureStorage().readAll();
      expect(rawValues, {AuthStorageService.tokenKey: 'secret-token'});

      await storage.clearToken();
      expect(await storage.getToken(), isNull);
    });
  });

  group('AuthService', () {
    test(
      'logs in, stores token securely, fetches profile, and logs out',
      () async {
        final requests = <http.Request>[];
        final client = MockClient((request) async {
          requests.add(request);
          switch (request.url.path) {
            case '/api/v1/login':
              return http.Response(
                jsonEncode({
                  'success': true,
                  'message': 'Login successful.',
                  'errors': null,
                  'data': {
                    'user': {
                      'id': 1,
                      'name': 'Rahul Kumar',
                      'email': 'rahul@example.com',
                      'roles': ['Employee'],
                    },
                    'access_token': 'plain-text-token',
                    'token_type': 'Bearer',
                  },
                }),
                200,
                headers: {'content-type': 'application/json'},
              );
            case '/api/v1/profile':
              return http.Response(
                jsonEncode({
                  'success': true,
                  'message': 'Profile retrieved successfully.',
                  'errors': null,
                  'data': {
                    'id': 1,
                    'name': 'Rahul Kumar',
                    'email': 'rahul@example.com',
                    'phone': '9876543210',
                    'roles': ['Employee'],
                  },
                }),
                200,
                headers: {'content-type': 'application/json'},
              );
            case '/api/v1/logout':
              return http.Response(
                jsonEncode({
                  'success': true,
                  'message': 'Logout successful.',
                  'errors': null,
                  'data': null,
                }),
                200,
                headers: {'content-type': 'application/json'},
              );
            default:
              return http.Response('Not Found', 404);
          }
        });

        final api = ApiService(client: client);
        final storage = AuthStorageService();
        final auth = AuthService(apiService: api, storageService: storage);

        final user = await auth.login(
          email: 'rahul@example.com',
          password: 'Trekso@123',
        );

        expect(user.name, 'Rahul Kumar');
        expect(user.role, UserRole.employee);
        expect(user.token, 'plain-text-token');
        expect(await storage.getToken(), 'plain-text-token');

        // Only the access token is persisted; the password is never stored.
        final storedValues = await const FlutterSecureStorage().readAll();
        expect(storedValues.keys, [AuthStorageService.tokenKey]);
        expect(storedValues.values, isNot(contains('Trekso@123')));

        final profile = await auth.fetchProfile();
        expect(profile.email, 'rahul@example.com');
        expect(requests[1].headers['accept'], 'application/json');
        expect(requests[1].headers['authorization'], 'Bearer plain-text-token');

        expect(await auth.logout(), isTrue);
        expect(requests[2].headers['authorization'], 'Bearer plain-text-token');
        expect(await storage.getToken(), isNull);
      },
    );

    test('treats a missing token as an unauthenticated state', () async {
      final storage = AuthStorageService();
      final auth = AuthService(
        apiService: ApiService(
          client: MockClient((request) async => http.Response('{}', 200)),
        ),
        storageService: storage,
      );

      await expectLater(
        auth.fetchProfile(),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 401)
              .having(
                (e) => e.message,
                'message',
                'No active session. Please log in again.',
              ),
        ),
      );
    });

    test('clears an invalid token when the server rejects it', () async {
      final storage = AuthStorageService();
      await storage.saveToken('expired-token');

      final auth = AuthService(
        apiService: ApiService(
          client: MockClient((request) async {
            return http.Response(
              jsonEncode({
                'success': false,
                'message': 'Unauthenticated.',
                'errors': null,
                'data': null,
              }),
              401,
              headers: {'content-type': 'application/json'},
            );
          }),
        ),
        storageService: storage,
      );

      await expectLater(
        auth.fetchProfile(),
        throwsA(
          isA<ApiException>().having((e) => e.statusCode, 'statusCode', 401),
        ),
      );
      expect(await storage.getToken(), isNull);
    });

    test('fails login when the response has no access token', () async {
      final storage = AuthStorageService();
      final auth = AuthService(
        apiService: ApiService(
          client: MockClient((request) async {
            return http.Response(
              jsonEncode({
                'success': true,
                'message': 'Login successful.',
                'errors': null,
                'data': {
                  'user': {
                    'id': 1,
                    'name': 'Rahul Kumar',
                    'email': 'rahul@example.com',
                    'roles': ['Employee'],
                  },
                },
              }),
              200,
              headers: {'content-type': 'application/json'},
            );
          }),
        ),
        storageService: storage,
      );

      await expectLater(
        auth.login(email: 'rahul@example.com', password: 'Trekso@123'),
        throwsA(isA<ApiException>()),
      );
      expect(await storage.getToken(), isNull);
    });

    test('rejects login when the backend returns no valid role', () async {
      final storage = AuthStorageService();
      final auth = AuthService(
        apiService: ApiService(
          client: MockClient((request) async {
            return http.Response(
              jsonEncode({
                'success': true,
                'message': 'Login successful.',
                'errors': null,
                'data': {
                  'user': {
                    'id': 9,
                    'name': 'No Role User',
                    'email': 'norole@example.com',
                    'roles': <String>[],
                  },
                  'access_token': 'token-without-role',
                  'token_type': 'Bearer',
                },
              }),
              200,
              headers: {'content-type': 'application/json'},
            );
          }),
        ),
        storageService: storage,
      );

      await expectLater(
        auth.login(email: 'norole@example.com', password: 'Trekso@123'),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 403)
              .having((e) => e.message, 'message', contains('no valid role')),
        ),
      );
      expect(await storage.getToken(), isNull);
    });
  });
}
