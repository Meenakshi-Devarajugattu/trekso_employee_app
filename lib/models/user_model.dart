/// Roles supported by the Trekso Employee app.
///
/// [unknown] represents a missing or unrecognized backend role and must never
/// be routed to a dashboard.
enum UserRole { employee, driver, admin, unknown }

/// Data model representing an authenticated Trekso user.
class UserModel {
  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.employeeId,
    this.department,
    this.token,
  });

  final String id;
  final String name;
  final String email;
  final UserRole role;
  final String? employeeId;
  final String? department;
  final String? token;

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: (json['id'] ?? json['_id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      role: _parseRole(json),
      employeeId: json['employeeId']?.toString(),
      department: json['department']?.toString(),
      token: (json['token'] ?? json['access_token'])?.toString(),
    );
  }

  static UserRole _parseRole(Map<String, dynamic> json) {
    final role = json['role']?.toString();
    if (role != null) {
      final parsed = _roleFromName(role);
      if (parsed != null) {
        return parsed;
      }
    }

    // Laravel backend returns roles as a list, e.g. ["Employee"].
    final roles = json['roles'];
    if (roles is List) {
      for (final item in roles) {
        final name = item is Map ? item['name']?.toString() : item?.toString();
        if (name == null) {
          continue;
        }
        final parsed = _roleFromName(name);
        if (parsed != null) {
          return parsed;
        }
      }
    }

    return UserRole.unknown;
  }

  static UserRole? _roleFromName(String value) {
    final normalized = value.trim().toLowerCase();
    if (normalized.contains('admin')) {
      return UserRole.admin;
    }
    if (normalized.contains('driver')) {
      return UserRole.driver;
    }
    if (normalized.contains('employee')) {
      return UserRole.employee;
    }
    return null;
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'role': role.name,
      'employeeId': employeeId,
      'department': department,
      'token': token,
    };
  }
}
