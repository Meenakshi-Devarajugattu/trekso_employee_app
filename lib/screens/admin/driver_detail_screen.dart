import 'package:flutter/material.dart';

import '../../models/driver.dart';
import '../../services/admin_management_service.dart';
import '../../services/api_service.dart';
import '../../utils/app_routes.dart';

class DriverDetailScreen extends StatefulWidget {
  const DriverDetailScreen({
    super.key,
    this.driverId,
    this.driver,
    this.adminService,
  });

  final int? driverId;
  final Driver? driver;

  /// Optional injected service (used by tests).
  final AdminManagementService? adminService;

  @override
  State<DriverDetailScreen> createState() => _DriverDetailScreenState();
}

class _DriverDetailScreenState extends State<DriverDetailScreen> {
  late final AdminManagementService _service =
      widget.adminService ?? AdminManagementService();

  Driver? _driver;
  int? _resolvedDriverId;
  bool _didInitialize = false;
  bool _isLoading = false;
  bool _isUpdatingStatus = false;
  String? _loadError;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didInitialize) return;
    _didInitialize = true;

    var driver = widget.driver;
    int? driverId = widget.driverId;

    if (driver == null && driverId == null) {
      final arguments = ModalRoute.of(context)?.settings.arguments;

      if (arguments is Driver) {
        driver = arguments;
      } else if (arguments is int) {
        driverId = arguments;
      } else if (arguments is String) {
        driverId = int.tryParse(arguments);
      } else if (arguments is Map) {
        final argDriver = arguments['driver'];
        if (argDriver is Driver) {
          driver = argDriver;
        }
        final rawId = arguments['driverId'] ?? arguments['id'];
        if (rawId is int) {
          driverId = rawId;
        } else if (rawId is String) {
          driverId = int.tryParse(rawId);
        }
      }
    }

    if (driver != null) {
      _driver = driver;
      _resolvedDriverId = driver.id;
      return;
    }

    if (driverId != null && driverId > 0) {
      _resolvedDriverId = driverId;
      _isLoading = true;
      _fetchDriver(driverId);
      return;
    }

    _loadError =
        'No driver selected. Please return to the driver list and try again.';
  }

  Future<void> _fetchDriver(int id, {bool showLoader = false}) async {
    if (showLoader && mounted) {
      setState(() {
        _isLoading = true;
        _loadError = null;
      });
    }

    try {
      final driver = await _service.fetchDriver(id);
      if (!mounted) return;

      setState(() {
        _driver = driver;
        _isLoading = false;
        _loadError = null;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      if (error.statusCode == 401 || error.statusCode == 403) {
        _redirectToLogin();
        return;
      }
      setState(() {
        _isLoading = false;
        _loadError = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _loadError = 'Unable to load driver details. Please try again.';
      });
    }
  }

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

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? Colors.red.shade700 : null,
        ),
      );
  }

  Future<void> _openEditDriver() async {
    final driver = _driver;
    if (driver == null) return;

    final updated = await Navigator.pushNamed(
      context,
      AppRoutes.editDriver,
      arguments: driver,
    );

    if (!mounted || updated != true) return;
    await _fetchDriver(driver.id, showLoader: true);
  }

  Future<void> _toggleDriverStatus() async {
    final driver = _driver;
    if (driver == null || _isUpdatingStatus) return;

    final newStatus = driver.status == 'inactive' ? 'available' : 'inactive';
    setState(() {
      _isUpdatingStatus = true;
    });

    try {
      final updated = await _service.updateDriverStatus(driver.id, newStatus);
      if (!mounted) return;

      setState(() {
        _driver = updated;
        _isUpdatingStatus = false;
      });

      final action = newStatus == 'inactive' ? 'deactivated' : 'activated';
      _showMessage('Driver "${updated.name}" $action successfully.');
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _isUpdatingStatus = false;
      });

      if (error.statusCode == 401 || error.statusCode == 403) {
        _redirectToLogin();
        return;
      }
      _showMessage(error.message, isError: true);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isUpdatingStatus = false;
      });
      _showMessage(
        'Unable to update driver status. Please try again.',
        isError: true,
      );
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'available':
        return Colors.green;
      case 'assigned':
        return Colors.blue;
      case 'inactive':
        return Colors.grey;
      case 'unavailable':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Driver Details'),
        actions: [
          IconButton(
            tooltip: 'Refresh driver',
            icon: const Icon(Icons.refresh),
            onPressed: (_isLoading || _resolvedDriverId == null)
                ? null
                : () => _fetchDriver(_resolvedDriverId!, showLoader: true),
          ),
        ],
      ),
      body: SafeArea(child: _buildBody(context)),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_loadError != null) {
      final theme = Theme.of(context);
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.error_outline,
                size: 56,
                color: theme.colorScheme.error,
              ),
              const SizedBox(height: 16),
              Text(
                'Unable to Load Driver',
                style: theme.textTheme.titleLarge?.copyWith(fontSize: 20),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
              Text(_loadError!, textAlign: TextAlign.center),
              const SizedBox(height: 20),
              if (_resolvedDriverId != null)
                ElevatedButton.icon(
                  onPressed: () =>
                      _fetchDriver(_resolvedDriverId!, showLoader: true),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Retry'),
                ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => Navigator.maybePop(context),
                child: const Text('Back to Driver List'),
              ),
            ],
          ),
        ),
      );
    }

    final driver = _driver;
    if (driver == null) {
      return const Center(child: Text('Driver not found.'));
    }

    final theme = Theme.of(context);
    final statusColor = _statusColor(driver.status);
    final isInactive = driver.status == 'inactive';

    return RefreshIndicator(
      onRefresh: () => _fetchDriver(driver.id),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 34,
                      backgroundColor: statusColor.withValues(alpha: 0.15),
                      child: Icon(
                        Icons.person_outline,
                        size: 36,
                        color: statusColor,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      driver.name.isEmpty ? 'Unnamed driver' : driver.name,
                      style: theme.textTheme.titleLarge,
                      textAlign: TextAlign.center,
                    ),
                    if (driver.driverCode.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        driver.driverCode,
                        style: theme.textTheme.bodyMedium,
                      ),
                    ],
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        driver.statusLabel,
                        style: TextStyle(
                          color: statusColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Driver Information',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _DetailRow(
                      label: 'Phone Number',
                      value: driver.phone ?? 'Not provided',
                      icon: Icons.phone_outlined,
                    ),
                    _DetailRow(
                      label: 'Email Address',
                      value: driver.email ?? 'Not provided',
                      icon: Icons.email_outlined,
                    ),
                    _DetailRow(
                      label: 'License Number',
                      value: driver.licenseNumber,
                      icon: Icons.credit_card_outlined,
                    ),
                    _DetailRow(
                      label: 'License Expiry',
                      value: driver.licenseExpiry ?? 'Not provided',
                      icon: Icons.event_outlined,
                    ),
                    _DetailRow(
                      label: 'Experience',
                      value: '${driver.experienceYears} years',
                      icon: Icons.workspace_premium_outlined,
                    ),
                    _DetailRow(
                      label: 'Assigned Bus',
                      value: driver.hasAssignedBus
                          ? driver.assignedBusLabel
                          : 'No bus assigned',
                      icon: Icons.directions_bus_outlined,
                    ),
                    _DetailRow(
                      label: 'Status',
                      value: driver.statusLabel,
                      icon: Icons.verified_user_outlined,
                      isLast: true,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 50,
              child: ElevatedButton(
                onPressed: _openEditDriver,
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.edit_outlined),
                    SizedBox(width: 8),
                    Text('Edit Driver'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 50,
              child: OutlinedButton(
                onPressed: _isUpdatingStatus ? null : _toggleDriverStatus,
                style: OutlinedButton.styleFrom(
                  foregroundColor: isInactive
                      ? theme.colorScheme.primary
                      : theme.colorScheme.error,
                  side: BorderSide(
                    color: isInactive
                        ? theme.colorScheme.primary
                        : theme.colorScheme.error,
                  ),
                ),
                child: _isUpdatingStatus
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.5),
                      )
                    : Text(
                        isInactive ? 'Activate Driver' : 'Deactivate Driver',
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    required this.icon,
    this.isLast = false,
  });

  final String label;
  final String value;
  final IconData icon;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: theme.colorScheme.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
