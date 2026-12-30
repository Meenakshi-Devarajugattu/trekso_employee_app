/// Driver record returned by the admin management API.
class Driver {
  const Driver({
    required this.id,
    required this.driverCode,
    required this.name,
    this.phone,
    this.email,
    required this.licenseNumber,
    this.licenseExpiry,
    this.experienceYears = 0,
    required this.status,
    this.assignedBusId,
    this.assignedBusRegistrationNumber,
    this.assignedBusNumber,
  });

  final int id;
  final String driverCode;
  final String name;
  final String? phone;
  final String? email;
  final String licenseNumber;
  final String? licenseExpiry;
  final int experienceYears;

  /// Normalized lowercase status: available, assigned, inactive or unavailable.
  final String status;
  final int? assignedBusId;
  final String? assignedBusRegistrationNumber;
  final String? assignedBusNumber;

  String get statusLabel {
    switch (status) {
      case 'available':
        return 'Available';
      case 'assigned':
        return 'Assigned';
      case 'inactive':
        return 'Inactive';
      case 'unavailable':
        return 'Unavailable';
      default:
        return status.isEmpty
            ? 'Unknown'
            : '${status[0].toUpperCase()}${status.substring(1)}';
    }
  }

  bool get hasAssignedBus {
    return assignedBusId != null ||
        (assignedBusRegistrationNumber?.trim().isNotEmpty ?? false) ||
        (assignedBusNumber?.trim().isNotEmpty ?? false);
  }

  String get assignedBusLabel {
    final registration = assignedBusRegistrationNumber?.trim();
    if (registration != null && registration.isNotEmpty) {
      return registration;
    }
    final number = assignedBusNumber?.trim();
    if (number != null && number.isNotEmpty) {
      return number;
    }
    return 'No bus assigned';
  }

  factory Driver.fromJson(Map<String, dynamic> json) {
    final rawBus = json['assigned_bus'];
    final busMap = rawBus is Map
        ? Map<String, dynamic>.from(rawBus)
        : const <String, dynamic>{};

    final rawStatus =
        json['status'] ?? json['availability_status'] ?? 'inactive';

    return Driver(
      id: _toInt(json['id']),
      driverCode: _text(json['driver_code']),
      name: _text(json['name']),
      phone: _nullableText(json['phone']),
      email: _nullableText(json['email']),
      licenseNumber: _text(json['license_number']),
      licenseExpiry: _nullableText(json['license_expiry']),
      experienceYears: _toInt(json['experience_years']),
      status: _text(rawStatus).toLowerCase(),
      assignedBusId: _toNullableInt(json['assigned_bus_id'] ?? busMap['id']),
      assignedBusRegistrationNumber: _nullableText(
        json['assigned_bus_registration_number'] ??
            busMap['registration_number'],
      ),
      assignedBusNumber: _nullableText(
        json['assigned_bus_number'] ?? busMap['bus_number'],
      ),
    );
  }

  static String _text(dynamic value) {
    return value == null ? '' : value.toString().trim();
  }

  static String? _nullableText(dynamic value) {
    final text = _text(value);
    return text.isEmpty ? null : text;
  }

  static int _toInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString().trim() ?? '') ?? 0;
  }

  static int? _toNullableInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString().trim());
  }
}
