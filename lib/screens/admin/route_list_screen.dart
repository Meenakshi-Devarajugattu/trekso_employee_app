import 'package:flutter/material.dart';

import '../../models/bus_route.dart';
import '../../services/admin_management_service.dart';
import '../../services/api_service.dart';
import '../../utils/app_routes.dart';
import '../../widgets/route_card.dart';

class RouteListScreen extends StatefulWidget {
  const RouteListScreen({super.key, this.adminService});

  /// Optional injected service (used by tests).
  final AdminManagementService? adminService;

  @override
  State<RouteListScreen> createState() => _RouteListScreenState();
}

class _RouteListScreenState extends State<RouteListScreen> {
  late final AdminManagementService _service =
      widget.adminService ?? AdminManagementService();

  late Future<List<BusRoute>> _routeFuture;
  final Set<int> _busyRouteIds = <int>{};
  bool _redirectingToLogin = false;

  @override
  void initState() {
    super.initState();
    _routeFuture = _requestRoutes();
  }

  bool _isAuthError(ApiException error) {
    return error.statusCode == 401 || error.statusCode == 403;
  }

  Future<List<BusRoute>> _requestRoutes() async {
    try {
      return await _service.fetchRoutes();
    } on ApiException catch (error) {
      if (_isAuthError(error) && mounted) {
        _redirectToLogin();
      }
      rethrow;
    }
  }

  Future<void> _reload() async {
    final future = _requestRoutes();
    if (mounted) {
      setState(() {
        _routeFuture = future;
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

  Future<void> _openAddRoute() async {
    final added = await Navigator.pushNamed(context, AppRoutes.addRoute);
    if (!mounted || added != true) return;
    await _reload();
  }

  Future<void> _openEditRoute(BusRoute route) async {
    final updated = await Navigator.pushNamed(
      context,
      AppRoutes.editRoute,
      arguments: route,
    );
    if (!mounted || updated != true) return;
    await _reload();
  }

  Future<void> _openManageStops(BusRoute route) async {
    await Navigator.pushNamed(
      context,
      AppRoutes.stopManagement,
      arguments: route,
    );
    if (!mounted) return;
    await _reload();
  }

  Future<void> _toggleRouteStatus(BusRoute route) async {
    final newStatus = route.isActive ? 'inactive' : 'active';
    if (_busyRouteIds.contains(route.id) || route.status == newStatus) return;

    setState(() {
      _busyRouteIds.add(route.id);
    });

    try {
      final updated = await _service.updateRouteStatus(route.id, newStatus);
      if (!mounted) return;

      await _reload();
      if (!mounted) return;

      final action = newStatus == 'inactive' ? 'deactivated' : 'activated';
      _showMessage('Route "${updated.routeLabel}" $action successfully.');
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
          'Unable to update route status. Please try again.',
          isError: true,
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _busyRouteIds.remove(route.id);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Route Management'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh routes',
            onPressed: _reload,
          ),
        ],
      ),
      body: _buildBody(),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAddRoute,
        tooltip: 'Add Route',
        icon: const Icon(Icons.add),
        label: const Text('Add Route'),
      ),
    );
  }

  Widget _buildBody() {
    return FutureBuilder<List<BusRoute>>(
      future: _routeFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          final error = snapshot.error;
          final message = error is ApiException
              ? error.message
              : 'Unable to load routes. Please try again.';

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
                  'Unable to Load Routes',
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

        final routes = snapshot.data ?? const <BusRoute>[];

        if (routes.isEmpty) {
          return RefreshIndicator(
            onRefresh: _reload,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(24),
              children: [
                const SizedBox(height: 64),
                const Icon(Icons.route_outlined, size: 64),
                const SizedBox(height: 16),
                const Text(
                  'No routes found.\nAdd a new route to get started.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                Center(
                  child: ElevatedButton.icon(
                    onPressed: _openAddRoute,
                    icon: const Icon(Icons.add),
                    label: const Text('Add Route'),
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
            itemCount: routes.length,
            itemBuilder: (context, index) {
              final route = routes[index];
              return RouteCard(
                route: route,
                isBusy: _busyRouteIds.contains(route.id),
                onManageStops: () => _openManageStops(route),
                onEdit: () => _openEditRoute(route),
                onToggleStatus: () => _toggleRouteStatus(route),
              );
            },
          ),
        );
      },
    );
  }
}
