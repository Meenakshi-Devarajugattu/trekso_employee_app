/// Bus route record returned by the admin route management API.
class BusRoute {
  const BusRoute({
    required this.id,
    required this.routeCode,
    required this.routeName,
    this.description,
    required this.startLocation,
    required this.endLocation,
    required this.status,
    this.stopsCount,
    this.tripsCount,
  });

  final int id;
  final String routeCode;
  final String routeName;
  final String? description;
  final String startLocation;
  final String endLocation;

  /// Normalized lowercase status: active or inactive.
  final String status;
  final int? stopsCount;
  final int? tripsCount;

  bool get isActive => status == 'active';

  String get statusLabel {
    switch (status) {
      case 'active':
        return 'Active';
      case 'inactive':
        return 'Inactive';
      default:
        return status.isEmpty
            ? 'Unknown'
            : '${status[0].toUpperCase()}${status.substring(1)}';
    }
  }

  String get routeLabel {
    final name = routeName.trim();
    return name.isEmpty ? 'Unnamed route' : name;
  }

  String get startToEndLabel => '$startLocation -> $endLocation';

  factory BusRoute.fromJson(Map<String, dynamic> json) {
    final rawStatus = json['status'] ?? json['route_status'] ?? 'inactive';

    return BusRoute(
      id: _toInt(json['id']),
      routeCode: _text(json['route_code']),
      routeName: _text(json['route_name']),
      description: _nullableText(json['description']),
      startLocation: _text(json['start_location'] ?? json['starting_point']),
      endLocation: _text(json['end_location'] ?? json['destination']),
      status: _text(rawStatus).toLowerCase(),
      stopsCount: _toNullableInt(json['stops_count']),
      tripsCount: _toNullableInt(json['trips_count']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'route_code': routeCode,
      'route_name': routeName,
      'description': description,
      'start_location': startLocation,
      'end_location': endLocation,
      'starting_point': startLocation,
      'destination': endLocation,
      'status': status,
      'stops_count': stopsCount,
      'trips_count': tripsCount,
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
