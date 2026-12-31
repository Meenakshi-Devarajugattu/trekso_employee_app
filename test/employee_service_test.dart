import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:trekso_employee_app/config/api_config.dart';
import 'package:trekso_employee_app/services/api_service.dart';
import 'package:trekso_employee_app/services/auth_storage_service.dart';
import 'package:trekso_employee_app/services/employee_service.dart';

Map<String, dynamic> _profilePayload({
  String phone = '9123456789',
  String address = 'Hyderabad, Telangana',
  String department = 'Technology',
}) {
  return {
    'success': true,
    'message': 'Employee profile retrieved successfully.',
    'errors': null,
    'data': {
      'id': 2,
      'employee_code': 'EMP002',
      'full_name': 'Employee Test 02',
      'email': 'employee02.test@example.com',
      'phone': phone,
      'address': address,
      'department': department,
      'designation': 'Software Developer',
      'office_location': 'Vijayawada',
      'joining_date': '2025-02-01',
    },
  };
}

EmployeeService _buildService(
  MockClient client, {
  AuthStorageService? storage,
}) {
  return EmployeeService(
    apiService: ApiService(client: client),
    storageService: storage ?? AuthStorageService(),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    FlutterSecureStorage.setMockInitialValues(<String, String>{});
  });

  group('EmployeeService (Task 05)', () {
    test(
      'uses stored token and existing API base URL for GET profile',
      () async {
        final storage = AuthStorageService();
        await storage.saveToken('stored-sanctum-token');

        late http.Request captured;
        final service = _buildService(
          MockClient((request) async {
            captured = request;
            return http.Response(
              jsonEncode(_profilePayload()),
              200,
              headers: {'content-type': 'application/json'},
            );
          }),
          storage: storage,
        );

        final profile = await service.fetchProfile();

        expect(captured.method, 'GET');
        expect(
          captured.url.toString(),
          '${ApiConfig.baseUrl}/employee/profile',
        );
        expect(captured.headers['accept'], 'application/json');
        expect(
          captured.headers['authorization'],
          'Bearer stored-sanctum-token',
        );

        expect(profile.employeeCode, 'EMP002');
        expect(profile.fullName, 'Employee Test 02');
        expect(profile.email, 'employee02.test@example.com');
        expect(profile.phone, '9123456789');
        expect(profile.address, 'Hyderabad, Telangana');
        expect(profile.department, 'Technology');
        expect(profile.designation, 'Software Developer');
      },
    );

    test('rejects with 401 when no stored token exists', () async {
      var requestCount = 0;
      final service = _buildService(
        MockClient((request) async {
          requestCount++;
          return http.Response('{}', 200);
        }),
      );

      await expectLater(
        service.fetchProfile(),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 401)
              .having(
                (e) => e.message,
                'message',
                contains('No active session'),
              ),
        ),
      );
      expect(requestCount, 0);
    });

    test('PUT update sends only permitted fields with stored token', () async {
      final storage = AuthStorageService();
      await storage.saveToken('stored-sanctum-token');

      late http.Request captured;
      final service = _buildService(
        MockClient((request) async {
          captured = request;
          return http.Response(
            jsonEncode(
              _profilePayload(
                phone: '9876543210',
                address: 'Vijayawada, Andhra Pradesh',
                department: 'Operations',
              ),
            ),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
        storage: storage,
      );

      final profile = await service.updateProfile(
        phone: ' 9876543210 ',
        address: ' Vijayawada, Andhra Pradesh ',
        department: ' Operations ',
      );

      expect(captured.method, 'PUT');
      expect(captured.url.toString(), '${ApiConfig.baseUrl}/employee/profile');
      expect(captured.headers['authorization'], 'Bearer stored-sanctum-token');

      final sentBody = jsonDecode(captured.body) as Map<String, dynamic>;
      expect(sentBody.keys.toSet(), {'phone', 'address', 'department'});
      expect(sentBody['phone'], '9876543210');
      expect(sentBody['address'], 'Vijayawada, Andhra Pradesh');
      expect(sentBody['department'], 'Operations');

      expect(profile.phone, '9876543210');
      expect(profile.address, 'Vijayawada, Andhra Pradesh');
      expect(profile.department, 'Operations');
    });

    test('throws ApiException for network errors', () async {
      final storage = AuthStorageService();
      await storage.saveToken('stored-sanctum-token');

      final service = _buildService(
        MockClient((request) async {
          throw http.ClientException('Connection refused');
        }),
        storage: storage,
      );

      await expectLater(
        service.fetchProfile(),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', isNull)
              .having(
                (e) => e.message,
                'message',
                'Unable to reach the server. Please check your internet connection.',
              ),
        ),
      );
    });

    test('throws ApiException for invalid JSON success response', () async {
      final storage = AuthStorageService();
      await storage.saveToken('stored-sanctum-token');

      final service = _buildService(
        MockClient((request) async {
          return http.Response('<html>not json</html>', 200);
        }),
        storage: storage,
      );

      await expectLater(
        service.fetchProfile(),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            'Unexpected response from the server. Please try again.',
          ),
        ),
      );
    });

    test('handles non-JSON error body with status fallback message', () async {
      final storage = AuthStorageService();
      await storage.saveToken('stored-sanctum-token');

      final service = _buildService(
        MockClient((request) async {
          return http.Response('Internal Server Error', 500);
        }),
        storage: storage,
      );

      await expectLater(
        service.updateProfile(phone: '9876543210'),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 500)
              .having(
                (e) => e.message,
                'message',
                'Server error. Please try again later.',
              ),
        ),
      );
    });

    test('surfaces Laravel 422 validation errors per field', () async {
      final storage = AuthStorageService();
      await storage.saveToken('stored-sanctum-token');

      final service = _buildService(
        MockClient((request) async {
          return http.Response(
            jsonEncode({
              'success': false,
              'message': 'Validation failed.',
              'errors': {
                'phone': [
                  'The phone field must not be greater than 15 characters.',
                ],
              },
              'data': null,
            }),
            422,
            headers: {'content-type': 'application/json'},
          );
        }),
        storage: storage,
      );

      await expectLater(
        service.updateProfile(phone: '1234567890123456'),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 422)
              .having((e) => e.message, 'message', 'Validation failed.')
              .having((e) => e.fieldErrors['phone'], 'fieldErrors.phone', [
                'The phone field must not be greater than 15 characters.',
              ]),
        ),
      );
    });

    test('surfaces 422 error for restricted fields', () async {
      final storage = AuthStorageService();
      await storage.saveToken('stored-sanctum-token');

      final service = _buildService(
        MockClient((request) async {
          return http.Response(
            jsonEncode({
              'success': false,
              'message': 'Only permitted profile fields can be updated.',
              'errors': {
                'unsupported_fields': ['full_name', 'designation'],
              },
              'data': null,
            }),
            422,
            headers: {'content-type': 'application/json'},
          );
        }),
        storage: storage,
      );

      await expectLater(
        service.updateProfile(phone: '9876543210'),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 422)
              .having(
                (e) => e.message,
                'message',
                'Only permitted profile fields can be updated.',
              )
              .having(
                (e) => e.fieldErrors['unsupported_fields'],
                'fieldErrors.unsupported_fields',
                ['full_name', 'designation'],
              ),
        ),
      );
    });

    test('clears stored token when server rejects it with 401', () async {
      final storage = AuthStorageService();
      await storage.saveToken('expired-token');

      final service = _buildService(
        MockClient((request) async {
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
        storage: storage,
      );

      await expectLater(
        service.fetchProfile(),
        throwsA(
          isA<ApiException>().having((e) => e.statusCode, 'statusCode', 401),
        ),
      );
      expect(await storage.getToken(), isNull);
    });
  });
}
