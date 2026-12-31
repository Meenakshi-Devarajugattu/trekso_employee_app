/// Employee profile data returned by `GET /api/v1/employee/profile`.
class EmployeeProfile {
  const EmployeeProfile({
    required this.id,
    required this.employeeCode,
    required this.fullName,
    required this.email,
    this.phone,
    this.address,
    this.department,
    this.designation,
    this.officeLocation,
    this.joiningDate,
  });

  final int id;
  final String employeeCode;
  final String fullName;
  final String email;
  final String? phone;
  final String? address;
  final String? department;
  final String? designation;
  final String? officeLocation;
  final String? joiningDate;

  factory EmployeeProfile.fromJson(Map<String, dynamic> json) {
    int parseId(dynamic value) {
      if (value is int) return value;
      if (value is num) return value.toInt();
      return int.tryParse(value?.toString() ?? '') ?? 0;
    }

    String requiredText(dynamic value) {
      return value == null ? '' : value.toString().trim();
    }

    String? optionalText(dynamic value) {
      if (value == null) return null;
      final text = value.toString().trim();
      return text.isEmpty ? null : text;
    }

    return EmployeeProfile(
      id: parseId(json['id']),
      employeeCode: requiredText(json['employee_code']),
      fullName: requiredText(json['full_name']),
      email: requiredText(json['email']),
      phone: optionalText(json['phone']),
      address: optionalText(json['address']),
      department: optionalText(json['department']),
      designation: optionalText(json['designation']),
      officeLocation: optionalText(json['office_location']),
      joiningDate: optionalText(json['joining_date']),
    );
  }

  /// Up to two initials used for the profile placeholder avatar.
  String get initials {
    final parts = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();

    if (parts.isEmpty) return 'E';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'employee_code': employeeCode,
      'full_name': fullName,
      'email': email,
      'phone': phone,
      'address': address,
      'department': department,
      'designation': designation,
      'office_location': officeLocation,
      'joining_date': joiningDate,
    };
  }
}
