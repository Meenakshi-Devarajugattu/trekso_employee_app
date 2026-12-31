import 'package:flutter/material.dart';

import '../../models/bus.dart';
import '../../models/driver.dart';
import '../../models/driver_assignment.dart';
import '../../services/admin_management_service.dart';
import '../../services/api_service.dart';
import '../../utils/app_routes.dart';

class DriverAssignmentScreen extends StatefulWidget {
  const DriverAssignmentScreen({super.key, this.adminService});

  /// Optional injected service (used by tests).
  final AdminManagementService? adminService;

  @override
  State<DriverAssignmentScreen> createState() => _DriverAssignmentScreenState();
}

class _DriverAssignmentScreenState extends State<DriverAssignmentScreen> {
  late final AdminManagementService _service =
      widget.adminService ?? AdminManagementService();

  List<Bus> _buses = const <Bus>[];
  List<Driver> _availableDrivers = const <Driver>[];
  int? _selectedBusId;
  int? _selectedDriverId;
  bool _isLoading = true;
  bool _isAssigning = false;
  String? _loadError;
  String? _errorMessage;
  DriverAssignment? _lastAssignment;
  bool _redirectingToLogin = false;

  @override
  void initState() {
    super.initState();
    _loadData(showLoader: false);
  }

  Bus? get _selectedBus {
    final selectedId = _selectedBusId;
    if (selectedId == null) return null;
    for (final bus in _buses) {
      if (bus.id == selectedId) return bus;
    }
    return null;
  }

  Driver? get _selectedDriver {
    final selectedId = _selectedDriverId;
    if (selectedId == null) return null;
    for (final driver in _availableDrivers) {
      if (driver.id == selectedId) return driver;
    }
    return null;
  }

  bool _isAuthError(ApiException error) {
    return error.statusCode == 401 || error.statusCode == 403;
  }

  void _redirectToLogin() {
    if (!mounted || _redirectingToLogin) return;
    _redirectingToLogin = true;

    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    navigator.pushNamedAndRemoveUntil(AppRoutes.login, (route) => false);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('Session expired. Please log in again.')),
      );
  }

  Future<void> _loadData({
    bool showLoader = true,
    bool refreshSilently = false,
  }) async {
    if (showLoader && mounted) {
      setState(() {
        _isLoading = true;
        _loadError = null;
      });
    }

    try {
      final results = await Future.wait<dynamic>([
        _service.fetchBuses(),
        _service.fetchDrivers(status: 'available'),
      ]);

      final buses = results[0] as List<Bus>;
      final drivers = results[1] as List<Driver>;

      if (!mounted) return;

      var busId = _selectedBusId;
      if (busId == null || !buses.any((bus) => bus.id == busId)) {
        final activeBuses = buses.where((bus) => bus.isActive).toList();
        if (activeBuses.isNotEmpty) {
          busId = activeBuses.first.id;
        } else if (buses.isNotEmpty) {
          busId = buses.first.id;
        } else {
          busId = null;
        }
      }

      var driverId = _selectedDriverId;
      if (driverId == null || !drivers.any((driver) => driver.id == driverId)) {
        driverId = drivers.isNotEmpty ? drivers.first.id : null;
      }

      setState(() {
        _buses = buses;
        _availableDrivers = drivers;
        _selectedBusId = busId;
        _selectedDriverId = driverId;
        _isLoading = false;
        _loadError = null;
      });
    } on ApiException catch (error) {
      if (!mounted) return;

      if (_isAuthError(error)) {
        _redirectToLogin();
        return;
      }

      setState(() {
        _isLoading = false;
        if (refreshSilently) {
          _errorMessage = 'Data refreshed with warnings: ${error.message}';
        } else {
          _loadError = error.message;
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        if (refreshSilently) {
          _errorMessage = 'Unable to refresh bus and driver information.';
        } else {
          _loadError = 'Unable to load buses and drivers. Please try again.';
        }
      });
    }
  }

  Future<void> _assignDriver() async {
    if (_isAssigning) return;

    final bus = _selectedBus;
    final driver = _selectedDriver;

    if (bus == null) {
      setState(() {
        _errorMessage = 'Please select a bus.';
        _lastAssignment = null;
      });
      return;
    }

    if (driver == null) {
      setState(() {
        _errorMessage = 'Please select an available driver.';
        _lastAssignment = null;
      });
      return;
    }

    setState(() {
      _isAssigning = true;
      _errorMessage = null;
      _lastAssignment = null;
    });

    try {
      final assignment = await _service.assignDriver(
        busId: bus.id,
        driverId: driver.id,
      );

      if (!mounted) return;

      setState(() {
        _isAssigning = false;
        _lastAssignment = assignment;
        _errorMessage = null;
      });

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              '${assignment.message} ${assignment.driverName} '
              'assigned to ${assignment.registrationNumber}.',
            ),
          ),
        );

      // Refresh buses and available drivers after a successful assignment.
      await _loadData(showLoader: false, refreshSilently: true);
    } on ApiException catch (error) {
      if (!mounted) return;

      if (_isAuthError(error)) {
        _redirectToLogin();
        return;
      }

      setState(() {
        _isAssigning = false;
        _errorMessage = error.message;
        _lastAssignment = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isAssigning = false;
        _errorMessage = 'Unable to assign driver. Please try again.';
        _lastAssignment = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Driver Assignment'),
        actions: [
          IconButton(
            tooltip: 'Refresh buses and drivers',
            icon: const Icon(Icons.refresh),
            onPressed: _isLoading || _isAssigning
                ? null
                : () => _loadData(showLoader: true),
          ),
        ],
      ),
      body: SafeArea(child: _buildBody(context)),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (_isLoading && _buses.isEmpty && _availableDrivers.isEmpty) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 14),
            Text('Loading buses and available drivers...'),
          ],
        ),
      );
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
                'Unable to Load Assignment Data',
                style: theme.textTheme.titleLarge?.copyWith(fontSize: 20),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
              Text(_loadError!, textAlign: TextAlign.center),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: () => _loadData(showLoader: true),
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    final theme = Theme.of(context);
    final selectedBus = _selectedBus;
    final selectedDriver = _selectedDriver;
    final hasBuses = _buses.isNotEmpty;
    final hasDrivers = _availableDrivers.isNotEmpty;

    return RefreshIndicator(
      onRefresh: () => _loadData(showLoader: false),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Bus and Driver Assignment',
                style: theme.textTheme.titleLarge?.copyWith(fontSize: 20),
              ),
              const SizedBox(height: 4),
              Text(
                'Select a bus and an available driver, then submit the '
                'assignment to the Laravel API.',
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 16),

              if (_errorMessage != null) ...[
                _buildMessageBanner(
                  theme,
                  title: 'Assignment Failed',
                  message: _errorMessage!,
                  isError: true,
                ),
                const SizedBox(height: 16),
              ],

              if (_lastAssignment != null) ...[
                _buildApiResponseCard(theme, _lastAssignment!),
                const SizedBox(height: 16),
              ],

              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Select Bus',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (!hasBuses)
                        Text(
                          'No buses found. Add a bus before assigning a driver.',
                          style: theme.textTheme.bodyMedium,
                        )
                      else
                        DropdownButtonFormField<int>(
                          value: _selectedBusId,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            prefixIcon: Icon(Icons.directions_bus_outlined),
                            border: OutlineInputBorder(),
                          ),
                          hint: const Text('Select Bus'),
                          items: _buses
                              .map(
                                (bus) => DropdownMenuItem<int>(
                                  value: bus.id,
                                  child: Text(
                                    '${bus.registrationNumber} '
                                    '(${bus.statusLabel})',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              )
                              .toList(growable: false),
                          onChanged: _isAssigning
                              ? null
                              : (value) {
                                  setState(() {
                                    _selectedBusId = value;
                                    _errorMessage = null;
                                  });
                                },
                        ),
                      const SizedBox(height: 12),
                      _buildValueBox(
                        theme,
                        label: 'Bus Capacity',
                        value: selectedBus == null
                            ? 'No bus selected'
                            : '${selectedBus.capacity} Seats',
                        icon: Icons.people_outline,
                      ),
                      if (selectedBus != null && !selectedBus.isActive) ...[
                        const SizedBox(height: 8),
                        Text(
                          'Only active buses can receive a driver assignment.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: Colors.orange.shade800,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],

                      const SizedBox(height: 20),

                      Text(
                        'Select Available Driver',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (!hasDrivers)
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Text('No available drivers found.'),
                        )
                      else
                        DropdownButtonFormField<int>(
                          value: _selectedDriverId,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            prefixIcon: Icon(Icons.person_outline),
                            border: OutlineInputBorder(),
                          ),
                          hint: const Text('Select Driver'),
                          items: _availableDrivers
                              .map(
                                (driver) => DropdownMenuItem<int>(
                                  value: driver.id,
                                  child: Text(
                                    driver.name.isEmpty
                                        ? 'Unnamed driver'
                                        : driver.name,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              )
                              .toList(growable: false),
                          onChanged: _isAssigning
                              ? null
                              : (value) {
                                  setState(() {
                                    _selectedDriverId = value;
                                    _errorMessage = null;
                                  });
                                },
                        ),
                      const SizedBox(height: 12),
                      _buildValueBox(
                        theme,
                        label: 'Current Status',
                        value: selectedDriver?.statusLabel ?? 'Select a driver',
                        icon: Icons.verified_user_outlined,
                      ),

                      const SizedBox(height: 20),
                      _buildCurrentAssignment(
                        theme,
                        selectedBus,
                        selectedDriver,
                      ),

                      const SizedBox(height: 20),
                      SizedBox(
                        height: 52,
                        child: ElevatedButton(
                          onPressed: (_isAssigning || !hasBuses || !hasDrivers)
                              ? null
                              : _assignDriver,
                          child: _isAssigning
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    valueColor: AlwaysStoppedAnimation(
                                      Colors.white,
                                    ),
                                  ),
                                )
                              : const Text('Assign Driver'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildValueBox(
    ThemeData theme, {
    required String label,
    required String value,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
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
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCurrentAssignment(
    ThemeData theme,
    Bus? selectedBus,
    Driver? selectedDriver,
  ) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Current Assignment',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          if (selectedBus == null)
            const Text('Select a bus to view its current assignment.')
          else ...[
            _buildSummaryRow(
              'Bus',
              '${selectedBus.registrationNumber} • ${selectedBus.statusLabel}',
            ),
            _buildSummaryRow('Assigned Driver', selectedBus.displayDriverName),
            _buildSummaryRow(
              'Selected Driver Status',
              selectedDriver?.statusLabel ?? 'No available driver selected',
            ),
            _buildSummaryRow(
              'Selected Driver Current Bus',
              selectedDriver?.assignedBusLabel ?? 'No bus assigned',
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSummaryRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 150,
            child: Text(label, style: Theme.of(context).textTheme.bodySmall),
          ),
          Expanded(
            child: Text(
              value,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildApiResponseCard(ThemeData theme, DriverAssignment assignment) {
    final color = const Color(0xFF2E7D32);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.check_circle_outline, color: color),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'API Response',
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: color,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            assignment.message,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Bus: ${assignment.registrationNumber} '
            '(${assignment.busStatus})',
          ),
          Text(
            'Driver: ${assignment.driverName} '
            '(${assignment.driverStatus})',
          ),
        ],
      ),
    );
  }

  Widget _buildMessageBanner(
    ThemeData theme, {
    required String title,
    required String message,
    required bool isError,
  }) {
    final color = isError ? theme.colorScheme.error : const Color(0xFF2E7D32);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isError ? Icons.error_outline : Icons.check_circle_outline,
            color: color,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: color,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  message,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: color,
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
