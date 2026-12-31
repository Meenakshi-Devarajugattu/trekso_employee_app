import 'package:flutter/material.dart';

import '../models/user_model.dart';
import '../screens/admin/bus_list_screen.dart';
import '../screens/admin/add_bus_screen.dart';
import '../screens/admin/add_driver_screen.dart';
import '../screens/admin/add_route_screen.dart';
import '../screens/admin/add_stop_screen.dart';
import '../screens/admin/edit_bus_screen.dart';
import '../screens/admin/edit_driver_screen.dart';
import '../screens/admin/edit_route_screen.dart';
import '../screens/admin/edit_stop_screen.dart';
import '../screens/admin/driver_assignment_screen.dart';
import '../screens/admin/driver_detail_screen.dart';
import '../screens/admin/driver_list_screen.dart';
import '../screens/admin/route_list_screen.dart';
import '../screens/admin/stop_management_screen.dart';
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
  static const String busList = '/admin/bus/list';
  static const String addBus = '/admin/bus/add';
  static const String editBus = '/admin/bus/edit';
  static const String driverList = '/admin/driver/list';
  static const String addDriver = '/admin/driver/add';
  static const String editDriver = '/admin/driver/edit';
  static const String driverDetail = '/admin/driver/detail';
  static const String driverAssignment = '/admin/driver/assignment';
  static const String routeList = '/admin/route/list';
  static const String addRoute = '/admin/route/add';
  static const String editRoute = '/admin/route/edit';
  static const String stopManagement = '/admin/route/stops';
  static const String addStop = '/admin/route/stop/add';
  static const String editStop = '/admin/route/stop/edit';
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
    busList: (_) =>
        const AuthGuard(requiredRole: UserRole.admin, child: BusListScreen()),
    addBus: (_) =>
        const AuthGuard(requiredRole: UserRole.admin, child: AddBusScreen()),
    editBus: (_) =>
        const AuthGuard(requiredRole: UserRole.admin, child: EditBusScreen()),
    driverList: (_) => const AuthGuard(
      requiredRole: UserRole.admin,
      child: DriverListScreen(),
    ),
    addDriver: (_) =>
        const AuthGuard(requiredRole: UserRole.admin, child: AddDriverScreen()),
    editDriver: (_) => const AuthGuard(
      requiredRole: UserRole.admin,
      child: EditDriverScreen(),
    ),
    driverDetail: (_) => const AuthGuard(
      requiredRole: UserRole.admin,
      child: DriverDetailScreen(),
    ),
    driverAssignment: (_) => const AuthGuard(
      requiredRole: UserRole.admin,
      child: DriverAssignmentScreen(),
    ),
    routeList: (_) =>
        const AuthGuard(requiredRole: UserRole.admin, child: RouteListScreen()),
    addRoute: (_) =>
        const AuthGuard(requiredRole: UserRole.admin, child: AddRouteScreen()),
    editRoute: (_) =>
        const AuthGuard(requiredRole: UserRole.admin, child: EditRouteScreen()),
    stopManagement: (_) => const AuthGuard(
      requiredRole: UserRole.admin,
      child: StopManagementScreen(),
    ),
    addStop: (_) =>
        const AuthGuard(requiredRole: UserRole.admin, child: AddStopScreen()),
    editStop: (_) =>
        const AuthGuard(requiredRole: UserRole.admin, child: EditStopScreen()),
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
