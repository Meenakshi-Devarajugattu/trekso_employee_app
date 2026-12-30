import 'package:flutter/material.dart';

import '../models/user_model.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import 'login_screen.dart';

class AuthGuard extends StatefulWidget {
  const AuthGuard({
    super.key,
    required this.child,
    this.requiredRole,
    this.authService,
  });

  final Widget child;
  final UserRole? requiredRole;
  final AuthService? authService;

  @override
  State<AuthGuard> createState() => _AuthGuardState();
}

class _AuthGuardState extends State<AuthGuard> {
  late final AuthService _authService;
  late Future<UserModel> _profileFuture;

  @override
  void initState() {
    super.initState();
    _authService = widget.authService ?? AuthService();
    _checkSession();
  }

  void _checkSession() {
    _profileFuture = _authService.fetchProfile();
  }

  void _retry() {
    setState(_checkSession);
  }

  Widget _loginScreen() {
    return const PopScope(canPop: false, child: LoginScreen());
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<UserModel>(
      future: _profileFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasData) {
          final user = snapshot.data!;

          if (widget.requiredRole == null || user.role == widget.requiredRole) {
            return widget.child;
          }

          return _loginScreen();
        }

        final error = snapshot.error;

        if (error is ApiException &&
            (error.statusCode == 401 || error.statusCode == 403)) {
          return _loginScreen();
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
