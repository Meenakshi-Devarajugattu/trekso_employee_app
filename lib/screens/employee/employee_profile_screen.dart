import 'package:flutter/material.dart';

import '../../models/employee_profile.dart';
import '../../services/api_service.dart';
import '../../services/auth_service.dart';
import '../../services/employee_service.dart';
import '../../utils/app_routes.dart';
import '../../widgets/profile_info_card.dart';
import 'edit_employee_profile_screen.dart';

/// Displays the authenticated employee's profile details and opens the
/// dedicated edit screen for permitted fields.
class EmployeeProfileScreen extends StatefulWidget {
  const EmployeeProfileScreen({super.key, this.employeeService});

  /// Optional injected service (used by tests).
  final EmployeeService? employeeService;

  @override
  State<EmployeeProfileScreen> createState() => _EmployeeProfileScreenState();
}

class _EmployeeProfileScreenState extends State<EmployeeProfileScreen> {
  late final EmployeeService _employeeService =
      widget.employeeService ?? EmployeeService();

  EmployeeProfile? _profile;
  bool _isLoading = true;
  bool _isLoggingOut = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadProfile(showLoader: false);
  }

  Future<void> _loadProfile({bool showLoader = true}) async {
    if (showLoader && mounted) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final profile = await _employeeService.fetchProfile();
      if (!mounted) return;
      setState(() {
        _profile = profile;
        _isLoading = false;
        _errorMessage = null;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      if (error.statusCode == 401 || error.statusCode == 403) {
        _redirectToLogin();
        return;
      }
      setState(() {
        _isLoading = false;
        _errorMessage = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Unable to load profile. Please try again.';
      });
    }
  }

  Future<void> _openEditProfile(EmployeeProfile profile) async {
    final updatedProfile = await Navigator.push<EmployeeProfile>(
      context,
      MaterialPageRoute(
        builder: (_) => EditEmployeeProfileScreen(
          profile: profile,
          employeeService: _employeeService,
        ),
      ),
    );

    if (!mounted || updatedProfile == null) return;

    // Show the freshly returned profile immediately, then keep it in sync.
    setState(() {
      _profile = updatedProfile;
      _errorMessage = null;
    });
  }

  /// Clears the invalid session state and returns to Login with a clear
  /// explanation when the backend rejects the stored token (401/403).
  void _redirectToLogin() {
    if (!mounted) return;
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    navigator.pushNamedAndRemoveUntil(AppRoutes.login, (route) => false);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('Session expired. Please log in again.')),
      );
  }

  Future<void> _logout() async {
    if (_isLoggingOut) return;

    setState(() => _isLoggingOut = true);

    var serverRevoked = false;
    try {
      serverRevoked = await AuthService().logout();
    } catch (_) {
      // Local logout still proceeds when the server cannot be reached.
    }

    if (!mounted) return;

    Navigator.pushNamedAndRemoveUntil(
      context,
      AppRoutes.login,
      (route) => false,
    );

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          serverRevoked
              ? 'Logged out. Your server session was revoked.'
              : 'Logged out locally. Server revocation could not be confirmed.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Employee Profile'),
        actions: [
          IconButton(
            tooltip: 'Refresh profile',
            onPressed: _isLoading ? null : () => _loadProfile(),
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            tooltip: 'Logout',
            onPressed: _isLoggingOut ? null : _logout,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: _buildBody(context),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (_isLoading && _profile == null) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 14),
            Text('Loading profile...'),
          ],
        ),
      );
    }

    if (_profile == null) {
      return _buildErrorState(context);
    }

    final profile = _profile!;

    return RefreshIndicator(
      onRefresh: () => _loadProfile(),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildHeader(context, profile),
            const SizedBox(height: 20),
            Text(
              'Profile Information',
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontSize: 18),
            ),
            const SizedBox(height: 8),
            ProfileInfoCard(
              label: 'Employee Code',
              value: profile.employeeCode,
              icon: Icons.badge_outlined,
            ),
            ProfileInfoCard(
              label: 'Email Address',
              value: profile.email,
              icon: Icons.email_outlined,
            ),
            ProfileInfoCard(
              label: 'Phone Number',
              value: profile.phone,
              icon: Icons.phone_outlined,
            ),
            ProfileInfoCard(
              label: 'Department',
              value: profile.department,
              icon: Icons.apartment_outlined,
            ),
            ProfileInfoCard(
              label: 'Designation',
              value: profile.designation,
              icon: Icons.work_outline,
            ),
            ProfileInfoCard(
              label: 'Address',
              value: profile.address,
              icon: Icons.location_on_outlined,
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 52,
              child: ElevatedButton.icon(
                onPressed: _isLoading ? null : () => _openEditProfile(profile),
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Edit Profile'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, EmployeeProfile profile) {
    final theme = Theme.of(context);
    final subtitleParts = [
      profile.designation,
      profile.department,
    ].whereType<String>().where((part) => part.isNotEmpty).toList();

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.7),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Column(
          children: [
            CircleAvatar(
              radius: 46,
              backgroundColor: theme.colorScheme.primary,
              child: Text(
                profile.initials,
                style: theme.textTheme.headlineMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              profile.fullName.isEmpty ? 'Employee' : profile.fullName,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge,
            ),
            if (subtitleParts.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                subtitleParts.join(' • '),
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium,
              ),
            ],
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.badge_outlined,
                    size: 16,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    profile.employeeCode.isEmpty
                        ? 'No employee code'
                        : profile.employeeCode,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.4,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 56, color: theme.colorScheme.error),
            const SizedBox(height: 16),
            Text(
              'Unable to Load Profile',
              style: theme.textTheme.titleLarge?.copyWith(fontSize: 20),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 10),
            Text(
              _errorMessage ?? 'Something went wrong. Please try again.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _isLoading ? null : () => _loadProfile(),
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}
