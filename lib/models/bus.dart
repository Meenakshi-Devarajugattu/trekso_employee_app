/// Bus record returned by the admin management API.
class Bus {
  const Bus({
    required this.id,
    this.busNumber,
    required this.registrationNumber,
    this.busModel,
    required this.capacity,
    required this.status,
    this.driverId,
    this.driverName,
    this.driverCode,
  });

  final int id;
  final String? busNumber;
  final String registrationNumber;
  final String? busModel;
  final int capacity;

  /// Normalized lowercase status: active, inactive or maintenance.
  final String status;
  final int? driverId;
  final String? driverName;
  final String? driverCode;

  bool get isActive => status == 'active';
  bool get isInactive => status == 'inactive';

  String get statusLabel {
    switch (status) {
      case 'active':
        return 'Active';
      case 'inactive':
        return 'Inactive';
      case 'maintenance':
        return 'Maintenance';
      default:
        return status.isEmpty
            ? 'Unknown'
            : '${status[0].toUpperCase()}${status.substring(1)}';
    }
  }

  String get displayDriverName {
    final name = driverName?.trim();
    return name == null || name.isEmpty ? 'Not assigned' : name;
  }

  factory Bus.fromJson(Map<String, dynamic> json) {
    final rawDriver = json['driver'];
    Map<String, dynamic>? driverMap;
    String? driverNameFallback;

    if (rawDriver is Map) {
      driverMap = Map<String, dynamic>.from(rawDriver);
    } else if (rawDriver is String && rawDriver.trim().isNotEmpty) {
      driverNameFallback = rawDriver.trim();
    }

    final rawCapacity = json['capacity'] ?? json['seating_capacity'];
    final rawStatus = json['status'] ?? json['bus_status'] ?? 'inactive';

    return Bus(
      id: _toInt(json['id']),
      busNumber: _nullableText(json['bus_number']),
      registrationNumber: _text(json['registration_number']),
      busModel: _nullableText(json['bus_model']),
      capacity: _toInt(rawCapacity),
      status: _text(rawStatus).toLowerCase(),
      driverId: _toNullableInt(json['driver_id'] ?? driverMap?['id']),
      driverName:
          _nullableText(json['driver_name'] ?? driverMap?['name']) ??
          driverNameFallback,
      driverCode: _nullableText(
        json['driver_code'] ?? driverMap?['driver_code'],
      ),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'bus_number': busNumber,
      'registration_number': registrationNumber,
      'bus_model': busModel,
      'capacity': capacity,
      'status': status,
      'driver_id': driverId,
      'driver_name': driverName,
      'driver_code': driverCode,
    };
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
