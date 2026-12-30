import 'package:flutter/material.dart';

import '../../models/driver.dart';
import '../../services/admin_management_service.dart';
import '../../services/api_service.dart';
import '../../utils/app_routes.dart';
import '../../widgets/driver_card.dart';

class DriverListScreen extends StatefulWidget {
  const DriverListScreen({super.key, this.adminService});

  /// Optional injected service (used by tests).
  final AdminManagementService? adminService;

  @override
  State<DriverListScreen> createState() => _DriverListScreenState();
}

class _DriverListScreenState extends State<DriverListScreen> {
  late final AdminManagementService _service =
      widget.adminService ?? AdminManagementService();

  late Future<List<Driver>> _driverFuture;
  String? _selectedStatusFilter;
  final TextEditingController _searchController = TextEditingController();
  final Set<int> _busyDriverIds = <int>{};
  bool _redirectingToLogin = false;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
    _driverFuture = _requestDrivers();
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  bool _isAuthError(ApiException error) {
    return error.statusCode == 401 || error.statusCode == 403;
  }

  Future<List<Driver>> _requestDrivers() async {
    try {
      return await _service.fetchDrivers(status: _selectedStatusFilter);
    } on ApiException catch (error) {
      if (_isAuthError(error) && mounted) {
        _redirectToLogin();
      }
      rethrow;
    }
  }

  Future<void> _reload() async {
    final future = _requestDrivers();
    if (mounted) {
      setState(() {
        _driverFuture = future;
      });
    }
    try {
      await future;
    } catch (_) {
      // The FutureBuilder renders the error state for failed requests.
    }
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

  Future<void> _openAddDriver() async {
    final added = await Navigator.pushNamed(context, AppRoutes.addDriver);
    if (!mounted || added != true) return;
    await _reload();
  }

  Future<void> _openDriverDetails(Driver driver) async {
    await Navigator.pushNamed(
      context,
      AppRoutes.driverDetail,
      arguments: driver,
    );
    if (!mounted) return;
    await _reload();
  }

  Future<void> _openEditDriver(Driver driver) async {
    final updated = await Navigator.pushNamed(
      context,
      AppRoutes.editDriver,
      arguments: driver,
    );
    if (!mounted || updated != true) return;
    await _reload();
  }

  Future<void> _toggleDriverStatus(Driver driver) async {
    final newStatus = driver.status == 'inactive' ? 'available' : 'inactive';
    await _setDriverStatus(driver, newStatus);
  }

  Future<void> _setDriverStatus(Driver driver, String status) async {
    if (_busyDriverIds.contains(driver.id) || driver.status == status) return;

    setState(() {
      _busyDriverIds.add(driver.id);
    });

    try {
      await _service.updateDriverStatus(driver.id, status);
      if (!mounted) return;

      await _reload();
      if (!mounted) return;

      final action = status == 'inactive' ? 'deactivated' : 'activated';
      _showMessage('Driver "${driver.name}" $action successfully.');
    } on ApiException catch (error) {
      if (!mounted) return;
      if (_isAuthError(error)) {
        _redirectToLogin();
        return;
      }
      _showMessage(error.message, isError: true);
    } catch (_) {
      if (mounted) {
        _showMessage(
          'Unable to update driver status. Please try again.',
          isError: true,
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _busyDriverIds.remove(driver.id);
        });
      }
    }
  }

  Future<void> _confirmDeleteDriver(Driver driver) async {
    if (_busyDriverIds.contains(driver.id)) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Driver'),
          content: Text(
            'Are you sure you want to delete driver "${driver.name}"? '
            'This action cannot be undone.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.error,
              ),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;
    await _deleteDriver(driver);
  }

  Future<void> _deleteDriver(Driver driver) async {
    if (_busyDriverIds.contains(driver.id)) return;

    setState(() {
      _busyDriverIds.add(driver.id);
    });

    Driver? driverToDeactivate;

    try {
      await _service.deleteDriver(driver.id);
      if (!mounted) return;

      await _reload();
      if (!mounted) return;

      _showMessage('Driver "${driver.name}" deleted successfully.');
    } on ApiException catch (error) {
      if (!mounted) return;
      if (_isAuthError(error)) {
        _redirectToLogin();
        return;
      }

      if (error.statusCode == 409) {
        final shouldDeactivate = await _showDeactivateInsteadDialog(
          driver,
          error.message,
        );
        if (shouldDeactivate == true) {
          driverToDeactivate = driver;
        }
      } else {
        _showMessage(error.message, isError: true);
      }
    } catch (_) {
      if (mounted) {
        _showMessage(
          'Unable to delete driver. Please try again.',
          isError: true,
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _busyDriverIds.remove(driver.id);
        });
      }
    }

    if (driverToDeactivate != null && mounted) {
      await _setDriverStatus(driverToDeactivate, 'inactive');
    }
  }

  Future<bool?> _showDeactivateInsteadDialog(Driver driver, String message) {
    final canDeactivate = driver.status != 'inactive';

    return showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Cannot Delete Driver'),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(canDeactivate ? 'Cancel' : 'OK'),
            ),
            if (canDeactivate)
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text('Deactivate Driver'),
              ),
          ],
        );
      },
    );
  }

  void _showStatusFilterBottomSheet() {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Filter by Status',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _buildStatusFilterChip(sheetContext, 'All', null),
                    _buildStatusFilterChip(
                      sheetContext,
                      'Available',
                      'available',
                    ),
                    _buildStatusFilterChip(
                      sheetContext,
                      'Assigned',
                      'assigned',
                    ),
                    _buildStatusFilterChip(
                      sheetContext,
                      'Inactive',
                      'inactive',
                    ),
                    _buildStatusFilterChip(
                      sheetContext,
                      'Unavailable',
                      'unavailable',
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => Navigator.pop(sheetContext),
                    child: const Text('Close'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildStatusFilterChip(
    BuildContext sheetContext,
    String label,
    String? status,
  ) {
    final isSelected = _selectedStatusFilter == status;

    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) {
        Navigator.pop(sheetContext);
        if (_selectedStatusFilter == status) return;
        setState(() {
          _selectedStatusFilter = status;
        });
        _reload();
      },
      selectedColor: Theme.of(context).colorScheme.primaryContainer,
      checkmarkColor: Theme.of(context).colorScheme.onPrimaryContainer,
    );
  }

  String _statusFilterLabel(String status) {
    if (status.isEmpty) return 'Unknown';
    return '${status[0].toUpperCase()}${status.substring(1)}';
  }

  List<Driver> _applySearch(List<Driver> drivers) {
    final query = _searchController.text.trim().toLowerCase();
    if (query.isEmpty) return drivers;

    return drivers
        .where((driver) {
          return driver.name.toLowerCase().contains(query) ||
              driver.driverCode.toLowerCase().contains(query) ||
              driver.licenseNumber.toLowerCase().contains(query) ||
              (driver.phone?.toLowerCase().contains(query) ?? false) ||
              (driver.email?.toLowerCase().contains(query) ?? false) ||
              driver.assignedBusLabel.toLowerCase().contains(query);
        })
        .toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Driver Management'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh drivers',
            onPressed: _reload,
          ),
          IconButton(
            icon: const Icon(Icons.filter_list),
            tooltip: 'Filter drivers by status',
            onPressed: _showStatusFilterBottomSheet,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
            child: TextField(
              controller: _searchController,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                labelText: 'Search drivers',
                hintText: 'Name, phone, email, code or bus',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        icon: const Icon(Icons.clear),
                        onPressed: _searchController.clear,
                      ),
                border: const OutlineInputBorder(),
              ),
            ),
          ),
          if (_selectedStatusFilter != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Align(
                alignment: Alignment.centerLeft,
                child: InputChip(
                  label: Text(
                    'Status: ${_statusFilterLabel(_selectedStatusFilter!)}',
                  ),
                  onDeleted: () {
                    setState(() {
                      _selectedStatusFilter = null;
                    });
                    _reload();
                  },
                ),
              ),
            ),
          Expanded(child: _buildBody()),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAddDriver,
        tooltip: 'Add Driver',
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Add Driver'),
      ),
    );
  }

  Widget _buildBody() {
    return FutureBuilder<List<Driver>>(
      future: _driverFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          final error = snapshot.error;
          final message = error is ApiException
              ? error.message
              : 'Unable to load drivers. Please try again.';

          return RefreshIndicator(
            onRefresh: _reload,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(24),
              children: [
                const SizedBox(height: 64),
                Icon(
                  Icons.error_outline,
                  size: 56,
                  color: Theme.of(context).colorScheme.error,
                ),
                const SizedBox(height: 16),
                const Text(
                  'Unable to Load Drivers',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(message, textAlign: TextAlign.center),
                const SizedBox(height: 20),
                Center(
                  child: ElevatedButton.icon(
                    onPressed: _reload,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Retry'),
                  ),
                ),
              ],
            ),
          );
        }

        final allDrivers = snapshot.data ?? const <Driver>[];
        final drivers = _applySearch(allDrivers);

        if (allDrivers.isEmpty) {
          return RefreshIndicator(
            onRefresh: _reload,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(24),
              children: [
                const SizedBox(height: 64),
                const Icon(Icons.badge_outlined, size: 64),
                const SizedBox(height: 16),
                const Text(
                  'No drivers found.\nAdd a new driver to get started.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                Center(
                  child: ElevatedButton.icon(
                    onPressed: _openAddDriver,
                    icon: const Icon(Icons.person_add_alt_1),
                    label: const Text('Add Driver'),
                  ),
                ),
              ],
            ),
          );
        }

        if (drivers.isEmpty) {
          return RefreshIndicator(
            onRefresh: _reload,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(24),
              children: [
                const SizedBox(height: 64),
                const Icon(Icons.search_off, size: 64),
                const SizedBox(height: 16),
                const Text(
                  'No drivers match your search.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                Center(
                  child: OutlinedButton(
                    onPressed: _searchController.clear,
                    child: const Text('Clear Search'),
                  ),
                ),
              ],
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: _reload,
          child: ListView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 88),
            itemCount: drivers.length,
            itemBuilder: (context, index) {
              final driver = drivers[index];
              return DriverCard(
                driver: driver,
                isBusy: _busyDriverIds.contains(driver.id),
                onView: () => _openDriverDetails(driver),
                onEdit: () => _openEditDriver(driver),
                onToggleStatus: () => _toggleDriverStatus(driver),
                onDelete: () => _confirmDeleteDriver(driver),
              );
            },
          ),
        );
      },
    );
  }
}
