import 'package:flutter/material.dart';

import '../../models/bus.dart';
import '../../services/admin_management_service.dart';
import '../../services/api_service.dart';
import '../../utils/app_routes.dart';
import '../../widgets/bus_card.dart';

class BusListScreen extends StatefulWidget {
  const BusListScreen({super.key, this.adminService});

  /// Optional injected service (used by tests).
  final AdminManagementService? adminService;

  @override
  State<BusListScreen> createState() => _BusListScreenState();
}

class _BusListScreenState extends State<BusListScreen> {
  late final AdminManagementService _service =
      widget.adminService ?? AdminManagementService();

  late Future<List<Bus>> _busFuture;
  String? _selectedStatusFilter;
  final TextEditingController _searchController = TextEditingController();
  final Set<int> _busyBusIds = <int>{};
  bool _redirectingToLogin = false;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
    _busFuture = _requestBuses();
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

  Future<List<Bus>> _requestBuses() async {
    try {
      return await _service.fetchBuses(status: _selectedStatusFilter);
    } on ApiException catch (error) {
      if (_isAuthError(error) && mounted) {
        _redirectToLogin();
      }
      rethrow;
    }
  }

  Future<void> _reload() async {
    final future = _requestBuses();
    if (mounted) {
      setState(() {
        _busFuture = future;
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

  Future<void> _openAddBus() async {
    final added = await Navigator.pushNamed(context, AppRoutes.addBus);
    if (!mounted || added != true) return;
    await _reload();
  }

  Future<void> _openEditBus(Bus bus) async {
    final updated = await Navigator.pushNamed(
      context,
      AppRoutes.editBus,
      arguments: bus,
    );
    if (!mounted || updated != true) return;
    await _reload();
  }

  Future<void> _toggleBusStatus(Bus bus) async {
    await _setBusStatus(bus, bus.isInactive ? 'active' : 'inactive');
  }

  Future<void> _setBusStatus(Bus bus, String status) async {
    if (_busyBusIds.contains(bus.id) || bus.status == status) return;

    setState(() {
      _busyBusIds.add(bus.id);
    });

    try {
      await _service.updateBus(bus.id, status: status);
      if (!mounted) return;

      await _reload();
      if (!mounted) return;

      final action = status == 'inactive' ? 'deactivated' : 'activated';
      _showMessage('Bus "${bus.registrationNumber}" $action successfully.');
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
          'Unable to update bus status. Please try again.',
          isError: true,
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _busyBusIds.remove(bus.id);
        });
      }
    }
  }

  Future<void> _confirmDeleteBus(Bus bus) async {
    if (_busyBusIds.contains(bus.id)) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Bus'),
          content: Text(
            'Are you sure you want to delete bus ${bus.registrationNumber}? '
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
    await _deleteBus(bus);
  }

  Future<void> _deleteBus(Bus bus) async {
    if (_busyBusIds.contains(bus.id)) return;

    setState(() {
      _busyBusIds.add(bus.id);
    });

    Bus? busToDeactivate;

    try {
      await _service.deleteBus(bus.id);
      if (!mounted) return;

      await _reload();
      if (!mounted) return;

      _showMessage('Bus "${bus.registrationNumber}" deleted successfully.');
    } on ApiException catch (error) {
      if (!mounted) return;
      if (_isAuthError(error)) {
        _redirectToLogin();
        return;
      }

      if (error.statusCode == 409) {
        final shouldDeactivate = await _showDeactivateInsteadDialog(
          bus,
          error.message,
        );
        if (shouldDeactivate == true) {
          busToDeactivate = bus;
        }
      } else {
        _showMessage(error.message, isError: true);
      }
    } catch (_) {
      if (mounted) {
        _showMessage('Unable to delete bus. Please try again.', isError: true);
      }
    } finally {
      if (mounted) {
        setState(() {
          _busyBusIds.remove(bus.id);
        });
      }
    }

    if (busToDeactivate != null && mounted) {
      await _setBusStatus(busToDeactivate, 'inactive');
    }
  }

  Future<bool?> _showDeactivateInsteadDialog(Bus bus, String message) {
    final canDeactivate = !bus.isInactive;

    return showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Cannot Delete Bus'),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(canDeactivate ? 'Cancel' : 'OK'),
            ),
            if (canDeactivate)
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text('Deactivate Bus'),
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
                    _buildStatusFilterChip(sheetContext, 'Active', 'active'),
                    _buildStatusFilterChip(
                      sheetContext,
                      'Inactive',
                      'inactive',
                    ),
                    _buildStatusFilterChip(
                      sheetContext,
                      'Maintenance',
                      'maintenance',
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
    switch (status) {
      case 'active':
        return 'Active';
      case 'inactive':
        return 'Inactive';
      case 'maintenance':
        return 'Maintenance';
      default:
        return status;
    }
  }

  List<Bus> _applySearch(List<Bus> buses) {
    final query = _searchController.text.trim().toLowerCase();
    if (query.isEmpty) return buses;

    return buses
        .where((bus) {
          return bus.registrationNumber.toLowerCase().contains(query) ||
              (bus.busNumber?.toLowerCase().contains(query) ?? false) ||
              bus.displayDriverName.toLowerCase().contains(query);
        })
        .toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bus Management'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh buses',
            onPressed: _reload,
          ),
          IconButton(
            icon: const Icon(Icons.filter_list),
            tooltip: 'Filter buses by status',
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
                labelText: 'Search buses',
                hintText: 'Registration number or driver name',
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
        onPressed: _openAddBus,
        tooltip: 'Add Bus',
        icon: const Icon(Icons.add),
        label: const Text('Add Bus'),
      ),
    );
  }

  Widget _buildBody() {
    return FutureBuilder<List<Bus>>(
      future: _busFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          final error = snapshot.error;
          final message = error is ApiException
              ? error.message
              : 'Unable to load buses. Please try again.';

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
                  'Unable to Load Buses',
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

        final allBuses = snapshot.data ?? const <Bus>[];
        final buses = _applySearch(allBuses);

        if (allBuses.isEmpty) {
          return RefreshIndicator(
            onRefresh: _reload,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(24),
              children: [
                const SizedBox(height: 64),
                const Icon(Icons.directions_bus_outlined, size: 64),
                const SizedBox(height: 16),
                const Text(
                  'No buses found.\nAdd a new bus to get started.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                Center(
                  child: ElevatedButton.icon(
                    onPressed: _openAddBus,
                    icon: const Icon(Icons.add),
                    label: const Text('Add Bus'),
                  ),
                ),
              ],
            ),
          );
        }

        if (buses.isEmpty) {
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
                  'No buses match your search.',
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
            itemCount: buses.length,
            itemBuilder: (context, index) {
              final bus = buses[index];
              return BusCard(
                bus: bus,
                isBusy: _busyBusIds.contains(bus.id),
                onEdit: () => _openEditBus(bus),
                onToggleStatus: () => _toggleBusStatus(bus),
                onDelete: () => _confirmDeleteBus(bus),
              );
            },
          ),
        );
      },
    );
  }
}
