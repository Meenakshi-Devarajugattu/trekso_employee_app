import 'package:flutter/material.dart';

import '../../models/bus_route.dart';
import '../../models/route_stop.dart';
import '../../services/admin_management_service.dart';
import '../../services/api_service.dart';
import '../../utils/app_routes.dart';
import '../../widgets/stop_card.dart';

class StopManagementScreen extends StatefulWidget {
  const StopManagementScreen({
    super.key,
    this.routeId,
    this.route,
    this.adminService,
  });

  final int? routeId;
  final BusRoute? route;

  /// Optional injected service (used by tests).
  final AdminManagementService? adminService;

  @override
  State<StopManagementScreen> createState() => _StopManagementScreenState();
}

class _StopManagementScreenState extends State<StopManagementScreen> {
  late final AdminManagementService _service =
      widget.adminService ?? AdminManagementService();

  BusRoute? _route;
  int? _resolvedRouteId;
  List<RouteStop> _stops = const <RouteStop>[];
  final Set<int> _busyStopIds = <int>{};
  bool _didInitialize = false;
  bool _isLoadingRoute = false;
  bool _isLoadingStops = false;
  String? _loadError;
  bool _redirectingToLogin = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didInitialize) return;
    _didInitialize = true;

    var route = widget.route;
    int? routeId = widget.routeId;

    if (route == null && routeId == null) {
      final arguments = ModalRoute.of(context)?.settings.arguments;

      if (arguments is BusRoute) {
        route = arguments;
      } else if (arguments is int) {
        routeId = arguments;
      } else if (arguments is String) {
        routeId = int.tryParse(arguments);
      } else if (arguments is Map) {
        final argRoute = arguments['route'];
        if (argRoute is BusRoute) {
          route = argRoute;
        }
        final rawId = arguments['routeId'] ?? arguments['id'];
        if (rawId is int) {
          routeId = rawId;
        } else if (rawId is String) {
          routeId = int.tryParse(rawId);
        }
      }
    }

    if (route != null) {
      _route = route;
      _resolvedRouteId = route.id;
      _isLoadingStops = true;
      _loadData(showLoader: false);
      return;
    }

    if (routeId != null && routeId > 0) {
      _resolvedRouteId = routeId;
      _isLoadingRoute = true;
      _isLoadingStops = true;
      _loadData(showLoader: false);
      return;
    }

    _loadError =
        'No route selected. Please return to the route list and try again.';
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

  Future<void> _loadData({bool showLoader = true}) async {
    final routeId = _resolvedRouteId;
    if (routeId == null) return;

    if (showLoader && mounted) {
      setState(() {
        _isLoadingRoute = _route == null;
        _isLoadingStops = true;
        _loadError = null;
      });
    }

    try {
      BusRoute? route = _route;
      route ??= await _service.fetchRoute(routeId);
      final stops = await _service.fetchRouteStops(routeId);
      final sortedStops = List<RouteStop>.from(stops)
        ..sort((a, b) {
          final orderCompare = a.stopOrder.compareTo(b.stopOrder);
          return orderCompare != 0
              ? orderCompare
              : a.routeStopId.compareTo(b.routeStopId);
        });

      if (!mounted) return;

      setState(() {
        _route = route;
        _stops = List<RouteStop>.unmodifiable(sortedStops);
        _isLoadingRoute = false;
        _isLoadingStops = false;
        _loadError = null;
      });
    } on ApiException catch (error) {
      if (!mounted) return;

      if (_isAuthError(error)) {
        _redirectToLogin();
        return;
      }

      setState(() {
        _isLoadingRoute = false;
        _isLoadingStops = false;
        _loadError = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoadingRoute = false;
        _isLoadingStops = false;
        _loadError = 'Unable to load route stops. Please try again.';
      });
    }
  }

  Future<void> _openAddStop() async {
    final route = _route;
    if (route == null) return;

    final added = await Navigator.pushNamed(
      context,
      AppRoutes.addStop,
      arguments: {'route': route, 'nextOrder': _stops.length + 1},
    );

    if (!mounted || added != true) return;
    await _loadData(showLoader: false);
  }

  Future<void> _openEditStop(RouteStop stop) async {
    final route = _route;
    if (route == null) return;

    final updated = await Navigator.pushNamed(
      context,
      AppRoutes.editStop,
      arguments: {'route': route, 'stop': stop},
    );

    if (!mounted || updated != true) return;
    await _loadData(showLoader: false);
  }

  Future<void> _moveStop(RouteStop stop, int newOrder) async {
    final route = _route;
    if (route == null || _busyStopIds.contains(stop.stopId)) return;
    if (newOrder < 1) return;

    setState(() {
      _busyStopIds.add(stop.stopId);
    });

    try {
      await _service.updateRouteStop(
        route.id,
        stop.stopId,
        stopOrder: newOrder,
      );
      if (!mounted) return;

      await _loadData(showLoader: false);
      if (!mounted) return;

      _showMessage('Stop "${stop.stopName}" moved to order $newOrder.');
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
          'Unable to update stop order. Please try again.',
          isError: true,
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _busyStopIds.remove(stop.stopId);
        });
      }
    }
  }

  Future<void> _confirmRemoveStop(RouteStop stop) async {
    final route = _route;
    if (route == null || _busyStopIds.contains(stop.stopId)) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Remove Stop'),
          content: Text(
            'Remove "${stop.stopName}" from ${route.routeLabel}? '
            'Remaining stops will be reordered automatically.',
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
              child: const Text('Remove'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;
    await _removeStop(stop);
  }

  Future<void> _removeStop(RouteStop stop) async {
    final route = _route;
    if (route == null || _busyStopIds.contains(stop.stopId)) return;

    setState(() {
      _busyStopIds.add(stop.stopId);
    });

    try {
      await _service.deleteRouteStop(route.id, stop.stopId);
      if (!mounted) return;

      await _loadData(showLoader: false);
      if (!mounted) return;

      _showMessage('Stop "${stop.stopName}" removed successfully.');
    } on ApiException catch (error) {
      if (!mounted) return;
      if (_isAuthError(error)) {
        _redirectToLogin();
        return;
      }
      _showMessage(error.message, isError: true);
    } catch (_) {
      if (mounted) {
        _showMessage('Unable to remove stop. Please try again.', isError: true);
      }
    } finally {
      if (mounted) {
        setState(() {
          _busyStopIds.remove(stop.stopId);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasRoute = _route != null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Stop Management'),
        actions: [
          IconButton(
            tooltip: 'Refresh route stops',
            icon: const Icon(Icons.refresh),
            onPressed: _isLoadingStops ? null : () => _loadData(),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (hasRoute) _buildRouteHeader(context, _route!),
            Expanded(child: _buildStopsBody(context)),
          ],
        ),
      ),
      floatingActionButton: hasRoute && !_isLoadingRoute && _loadError == null
          ? FloatingActionButton.extended(
              onPressed: _openAddStop,
              tooltip: 'Add Stop',
              icon: const Icon(Icons.add_location_alt_outlined),
              label: const Text('Add Stop'),
            )
          : null,
    );
  }

  Widget _buildRouteHeader(BuildContext context, BusRoute route) {
    final theme = Theme.of(context);
    final statusColor = route.isActive ? Colors.green : Colors.grey;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(12, 12, 12, 4),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: theme.colorScheme.primary.withValues(alpha: 0.25),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.route_outlined, color: theme.colorScheme.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      route.routeLabel,
                      style: theme.textTheme.titleLarge?.copyWith(fontSize: 20),
                    ),
                    if (route.routeCode.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        'Route Code: ${route.routeCode}',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  route.statusLabel,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(
                Icons.alt_route,
                size: 18,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '${route.startLocation} -> ${route.endLocation}',
                  style: theme.textTheme.bodyMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${_stops.length} ${_stops.length == 1 ? 'stop' : 'stops'} in sequence',
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  Widget _buildStopsBody(BuildContext context) {
    if (_isLoadingRoute || _isLoadingStops) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 14),
            Text('Loading route stops...'),
          ],
        ),
      );
    }

    if (_loadError != null) {
      final theme = Theme.of(context);

      return ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 48),
          Icon(Icons.error_outline, size: 56, color: theme.colorScheme.error),
          const SizedBox(height: 16),
          Text(
            'Unable to Load Route Stops',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleLarge?.copyWith(fontSize: 20),
          ),
          const SizedBox(height: 10),
          Text(_loadError!, textAlign: TextAlign.center),
          const SizedBox(height: 20),
          Center(
            child: ElevatedButton.icon(
              onPressed: () => _loadData(),
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ),
          if (_route == null) ...[
            const SizedBox(height: 8),
            Center(
              child: TextButton(
                onPressed: () => Navigator.maybePop(context),
                child: const Text('Back to Route List'),
              ),
            ),
          ],
        ],
      );
    }

    if (_stops.isEmpty) {
      return RefreshIndicator(
        onRefresh: () => _loadData(showLoader: false),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(24),
          children: [
            const SizedBox(height: 56),
            const Icon(Icons.format_list_numbered, size: 64),
            const SizedBox(height: 16),
            const Text(
              'No stops added yet.\nAdd the first stop to build the route sequence.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            Center(
              child: ElevatedButton.icon(
                onPressed: _openAddStop,
                icon: const Icon(Icons.add_location_alt_outlined),
                label: const Text('Add Stop'),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => _loadData(showLoader: false),
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 96),
        itemCount: _stops.length,
        itemBuilder: (context, index) {
          final stop = _stops[index];
          return StopCard(
            stop: stop,
            isBusy: _busyStopIds.contains(stop.stopId),
            canMoveUp: index > 0,
            canMoveDown: index < _stops.length - 1,
            onMoveUp: () => _moveStop(stop, stop.stopOrder - 1),
            onMoveDown: () => _moveStop(stop, stop.stopOrder + 1),
            onEdit: () => _openEditStop(stop),
            onRemove: () => _confirmRemoveStop(stop),
          );
        },
      ),
    );
  }
}
