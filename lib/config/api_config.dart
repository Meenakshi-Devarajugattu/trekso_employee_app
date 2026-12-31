/// Central configuration for all backend API communication.
///
/// The default host `10.0.2.2` is the Android emulator alias for the
/// development machine's `localhost`, where the Laravel backend runs with
/// `php artisan serve` on port 8000.
///
/// Override the base URL for other environments without editing screen or
/// service code:
///
///   Physical Android device on the same Wi-Fi:
///     flutter run --dart-define=API_BASE_URL=http://192.168.1.25:8000/api/v1
///
///   Deployed HTTPS API:
///     flutter run --dart-define=API_BASE_URL=https://api.example.com/api/v1
class ApiConfig {
  ApiConfig._();

  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8000/api/v1',
  );

  static const Duration timeout = Duration(seconds: 15);

  // Authentication endpoints (Laravel routes/api.php -> v1 group)
  static const String login = '$baseUrl/login';
  static const String logout = '$baseUrl/logout';
  static const String profile = '$baseUrl/profile';

  /// Reserved for a future backend registration endpoint.
  static const String register = '$baseUrl/register';

  // Role-protected dashboard endpoints
  static const String employeeDashboard = '$baseUrl/employee/dashboard';

  /// Employee self-service profile (view + permitted-field update).
  static const String employeeProfile = '$baseUrl/employee/profile';
  static const String driverDashboard = '$baseUrl/driver/dashboard';
  static const String adminDashboard = '$baseUrl/admin/dashboard';

  // Admin resources
  static const String adminEmployees = '$baseUrl/admin/employees';
  static const String adminBuses = '$baseUrl/admin/buses';
  static const String adminDrivers = '$baseUrl/admin/drivers';
  static const String adminRoutes = '$baseUrl/admin/routes';
  static const String adminTrips = '$baseUrl/admin/trips';
}
