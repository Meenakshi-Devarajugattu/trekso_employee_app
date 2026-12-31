/// Ordered stop record attached to a route.
class RouteStop {
  const RouteStop({
    required this.routeStopId,
    required this.routeId,
    required this.stopId,
    required this.stopName,
    this.location,
    this.latitude,
    this.longitude,
    required this.stopOrder,
    this.pickupAvailable = true,
    this.dropAvailable = true,
    this.arrivalTime,
  });

  final int routeStopId;
  final int routeId;
  final int stopId;
  final String stopName;
  final String? location;
  final String? latitude;
  final String? longitude;
  final int stopOrder;
  final bool pickupAvailable;
  final bool dropAvailable;
  final String? arrivalTime;

  String get pickupLabel => pickupAvailable ? 'Yes' : 'No';
  String get dropLabel => dropAvailable ? 'Yes' : 'No';

  String get locationLabel {
    final value = location?.trim();
    return value == null || value.isEmpty ? 'Location not provided' : value;
  }

  factory RouteStop.fromJson(Map<String, dynamic> json) {
    return RouteStop(
      routeStopId: _toInt(json['route_stop_id'] ?? json['id']),
      routeId: _toInt(json['route_id']),
      stopId: _toInt(json['stop_id']),
      stopName: _text(json['stop_name'] ?? json['name']),
      location: _nullableText(json['location'] ?? json['address']),
      latitude: _nullableText(json['latitude']),
      longitude: _nullableText(json['longitude']),
      stopOrder: _toInt(json['stop_order'] ?? json['sequence']),
      pickupAvailable: _toBool(
        json['pickup_available'] ?? json['pickup_point_available'],
        fallback: true,
      ),
      dropAvailable: _toBool(
        json['drop_available'] ?? json['drop_point_available'],
        fallback: true,
      ),
      arrivalTime: _nullableText(json['arrival_time']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'route_stop_id': routeStopId,
      'route_id': routeId,
      'stop_id': stopId,
      'stop_name': stopName,
      'location': location,
      'latitude': latitude,
      'longitude': longitude,
      'stop_order': stopOrder,
      'pickup_available': pickupAvailable,
      'drop_available': dropAvailable,
      'arrival_time': arrivalTime,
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

  static bool _toBool(dynamic value, {bool fallback = false}) {
    if (value is bool) return value;
    if (value is num) return value != 0;
    if (value is String) {
      final normalized = value.trim().toLowerCase();
      if (const ['yes', 'true', '1'].contains(normalized)) return true;
      if (const ['no', 'false', '0'].contains(normalized)) return false;
    }
    return fallback;
  }
}
