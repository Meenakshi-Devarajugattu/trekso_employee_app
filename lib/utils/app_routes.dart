import 'package:flutter/material.dart';

import '../models/user_model.dart';
import '../screens/admin_dashboard.dart';
import '../screens/auth_guard.dart';
import '../screens/driver_dashboard.dart';
import '../screens/employee/employee_profile_screen.dart';
import '../screens/employee_dashboard.dart';
import '../screens/login_screen.dart';
import '../screens/profile_screen.dart';
import '../screens/register_screen.dart';
import '../screens/session_gate.dart';

class AppRoutes {
  AppRoutes._();

  static const String login = '/';
  static const String sessionCheck = '/session-check';
  static const String register = '/register';
  static const String employeeDashboard = '/employee-dashboard';
  static const String employeeProfile = '/employee-profile';
  static const String driverDashboard = '/driver-dashboard';
  static const String adminDashboard = '/admin-dashboard';
  static const String profile = '/profile';

  static Map<String, WidgetBuilder> get routes => {
    login: (_) => const LoginScreen(),
    sessionCheck: (_) => const SessionGate(),
    register: (_) => const RegisterScreen(),
    employeeDashboard: (_) => const AuthGuard(
      requiredRole: UserRole.employee,
      child: EmployeeDashboard(),
    ),
    employeeProfile: (_) => const AuthGuard(
      requiredRole: UserRole.employee,
      child: EmployeeProfileScreen(),
    ),
    driverDashboard: (_) => const AuthGuard(
      requiredRole: UserRole.driver,
      child: DriverDashboard(),
    ),
    adminDashboard: (_) =>
        const AuthGuard(requiredRole: UserRole.admin, child: AdminDashboard()),
    profile: (_) => const AuthGuard(child: ProfileScreen()),
  };

  static bool navigateByRole(BuildContext context, UserRole role) {
    switch (role) {
      case UserRole.employee:
        Navigator.pushNamedAndRemoveUntil(
          context,
          employeeDashboard,
          (route) => false,
        );
        return true;
      case UserRole.driver:
        Navigator.pushNamedAndRemoveUntil(
          context,
          driverDashboard,
          (route) => false,
        );
        return true;
      case UserRole.admin:
        Navigator.pushNamedAndRemoveUntil(
          context,
          adminDashboard,
          (route) => false,
        );
        return true;
      case UserRole.unknown:
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Invalid user role')));
        return false;
    }
  }
}
