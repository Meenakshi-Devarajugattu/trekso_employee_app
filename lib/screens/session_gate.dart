import 'package:flutter/material.dart';

import '../models/user_model.dart';
import '../screens/admin_dashboard.dart';
import '../screens/driver_dashboard.dart';
import '../screens/employee_dashboard.dart';
import '../screens/login_screen.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';

class SessionGate extends StatefulWidget {
  const SessionGate({super.key});

  @override
  State<SessionGate> createState() => _SessionGateState();
}

class _SessionGateState extends State<SessionGate> {
  late Future<UserModel> _sessionFuture;

  @override
  void initState() {
    super.initState();
    _checkSession();
  }

  void _checkSession() {
    _sessionFuture = AuthService().fetchProfile();
  }

  void _retry() {
    setState(_checkSession);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<UserModel>(
      future: _sessionFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Checking your session...'),
                ],
              ),
            ),
          );
        }

        if (snapshot.hasData) {
          switch (snapshot.data!.role) {
            case UserRole.employee:
              return const EmployeeDashboard();
            case UserRole.driver:
              return const DriverDashboard();
            case UserRole.admin:
              return const AdminDashboard();
            case UserRole.unknown:
              return const LoginScreen();
          }
        }

        final error = snapshot.error;

        if (error is ApiException &&
            (error.statusCode == 401 || error.statusCode == 403)) {
          return const LoginScreen();
        }

        return Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.wifi_off, size: 48),
                  const SizedBox(height: 16),
                  const Text(
                    'Unable to verify your session.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Check your internet connection and try again.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(onPressed: _retry, child: const Text('Retry')),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
