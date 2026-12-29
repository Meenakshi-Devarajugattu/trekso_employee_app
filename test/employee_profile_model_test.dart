import 'package:flutter_test/flutter_test.dart';
import 'package:trekso_employee_app/models/employee_profile.dart';

void main() {
  group('EmployeeProfile model (Task 06)', () {
    test('converts the Laravel profile JSON into a structured object', () {
      final profile = EmployeeProfile.fromJson({
        'id': 2,
        'employee_code': 'EMP002',
        'full_name': 'Employee Test 02',
        'email': 'employee02.test@example.com',
        'phone': '9123456789',
        'address': 'Hyderabad, Telangana',
        'department': 'Operations',
        'designation': 'Software Developer',
        'office_location': 'Vijayawada',
        'joining_date': '2025-02-01',
      });

      expect(profile.id, 2);
      expect(profile.employeeCode, 'EMP002');
      expect(profile.fullName, 'Employee Test 02');
      expect(profile.email, 'employee02.test@example.com');
      expect(profile.phone, '9123456789');
      expect(profile.address, 'Hyderabad, Telangana');
      expect(profile.department, 'Operations');
      expect(profile.designation, 'Software Developer');
      expect(profile.officeLocation, 'Vijayawada');
      expect(profile.joiningDate, '2025-02-01');
    });

    test('handles nullable, missing and blank values safely', () {
      final profile = EmployeeProfile.fromJson({
        'id': '7',
        'employee_code': null,
        'full_name': null,
        'email': null,
        'phone': null,
        'address': '   ',
        'department': '',
      });

      expect(profile.id, 7);
      expect(profile.employeeCode, '');
      expect(profile.fullName, '');
      expect(profile.email, '');
      expect(profile.phone, isNull);
      expect(profile.address, isNull);
      expect(profile.department, isNull);
      expect(profile.designation, isNull);
      expect(profile.officeLocation, isNull);
      expect(profile.joiningDate, isNull);
    });

    test('defaults id to 0 and trims whitespace in text values', () {
      final profile = EmployeeProfile.fromJson({
        'employee_code': ' EMP009 ',
        'full_name': '  Priya Sharma  ',
        'email': ' priya@example.com ',
        'phone': ' 9876543210 ',
      });

      expect(profile.id, 0);
      expect(profile.employeeCode, 'EMP009');
      expect(profile.fullName, 'Priya Sharma');
      expect(profile.email, 'priya@example.com');
      expect(profile.phone, '9876543210');
    });

    test('builds placeholder initials from the full name', () {
      const twoNames = EmployeeProfile(
        id: 2,
        employeeCode: 'EMP002',
        fullName: 'Employee Test 02',
        email: 'employee02.test@example.com',
      );
      const singleName = EmployeeProfile(
        id: 3,
        employeeCode: 'EMP003',
        fullName: 'Priya',
        email: 'priya@example.com',
      );
      const emptyName = EmployeeProfile(
        id: 4,
        employeeCode: 'EMP004',
        fullName: '',
        email: 'empty@example.com',
      );

      expect(twoNames.initials, 'ET');
      expect(singleName.initials, 'P');
      expect(emptyName.initials, 'E');
    });

    test('serializes back to the Laravel JSON field names', () {
      final profile = EmployeeProfile.fromJson({
        'id': 2,
        'employee_code': 'EMP002',
        'full_name': 'Employee Test 02',
        'email': 'employee02.test@example.com',
        'phone': '9123456789',
        'address': 'Hyderabad, Telangana',
        'department': 'Operations',
        'designation': 'Software Developer',
        'office_location': 'Vijayawada',
        'joining_date': '2025-02-01',
      });

      expect(profile.toJson(), {
        'id': 2,
        'employee_code': 'EMP002',
        'full_name': 'Employee Test 02',
        'email': 'employee02.test@example.com',
        'phone': '9123456789',
        'address': 'Hyderabad, Telangana',
        'department': 'Operations',
        'designation': 'Software Developer',
        'office_location': 'Vijayawada',
        'joining_date': '2025-02-01',
      });
    });
  });
}
