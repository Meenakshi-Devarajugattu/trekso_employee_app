/// Reusable validation rules for route and route-stop forms.
class RouteValidators {
  RouteValidators._();

  static String? validateRouteName(String? value) {
    final name = value?.trim() ?? '';
    if (name.isEmpty) {
      return 'Route name is required';
    }
    if (name.length > 150) {
      return 'Route name must not exceed 150 characters';
    }
    return null;
  }

  static String? validateRouteCode(String? value) {
    final code = value?.trim() ?? '';
    if (code.isEmpty) {
      return 'Route code is required';
    }
    if (code.length > 50) {
      return 'Route code must not exceed 50 characters';
    }
    return null;
  }

  static String? validateRouteLocation(
    String? value, {
    String fieldName = 'Location',
  }) {
    final location = value?.trim() ?? '';
    if (location.isEmpty) {
      return '$fieldName is required';
    }
    if (location.length > 150) {
      return '$fieldName must not exceed 150 characters';
    }
    return null;
  }

  static String? validateRouteDescription(String? value) {
    final description = value?.trim() ?? '';
    if (description.length > 1000) {
      return 'Description must not exceed 1000 characters';
    }
    return null;
  }

  static String? validateStopName(String? value) {
    final name = value?.trim() ?? '';
    if (name.isEmpty) {
      return 'Stop name is required';
    }
    if (name.length > 150) {
      return 'Stop name must not exceed 150 characters';
    }
    return null;
  }

  static String? validateStopLocation(String? value) {
    final location = value?.trim() ?? '';
    if (location.isEmpty) {
      return 'Stop location or address is required';
    }
    if (location.length > 255) {
      return 'Stop location must not exceed 255 characters';
    }
    return null;
  }

  static String? validateStopOrder(String? value) {
    final rawOrder = value?.trim() ?? '';
    if (rawOrder.isEmpty) {
      return 'Stop order is required';
    }

    final order = int.tryParse(rawOrder);
    if (order == null) {
      return 'Stop order must be a whole number';
    }
    if (order < 1) {
      return 'Stop order must be a positive number';
    }
    return null;
  }
}
