/// Result returned by the Laravel driver assignment endpoint.
class DriverAssignment {
  const DriverAssignment({
    required this.message,
    required this.busId,
    this.busNumber,
    required this.registrationNumber,
    required this.busStatus,
    required this.driverId,
    required this.driverName,
    required this.driverStatus,
  });

  final String message;
  final int busId;
  final String? busNumber;
  final String registrationNumber;
  final String busStatus;
  final int driverId;
  final String driverName;
  final String driverStatus;

  factory DriverAssignment.fromJson(
    Map<String, dynamic> json, {
    String message = 'Driver assigned successfully.',
  }) {
    return DriverAssignment(
      message: message,
      busId: _toInt(json['bus_id']),
      busNumber: _nullableText(json['bus_number']),
      registrationNumber: _text(json['registration_number']),
      busStatus: _text(json['bus_status']).toLowerCase(),
      driverId: _toInt(json['driver_id']),
      driverName: _text(json['driver_name']),
      driverStatus: _text(json['driver_status']).toLowerCase(),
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
}
