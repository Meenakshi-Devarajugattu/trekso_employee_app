import 'package:flutter/material.dart';

import '../models/bus_route.dart';

enum _RouteMenuAction { toggleStatus }

/// Card widget displaying a single route with key information and actions.
class RouteCard extends StatelessWidget {
  final BusRoute route;
  final VoidCallback? onEdit;
  final VoidCallback? onManageStops;
  final VoidCallback? onToggleStatus;
  final bool isBusy;

  const RouteCard({
    super.key,
    required this.route,
    this.onEdit,
    this.onManageStops,
    this.onToggleStatus,
    this.isBusy = false,
  });

  Color _statusColor() {
    return route.isActive ? Colors.green : Colors.grey;
  }

  void _handleMenuAction(_RouteMenuAction action) {
    switch (action) {
      case _RouteMenuAction.toggleStatus:
        onToggleStatus?.call();
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = _statusColor();
    final hasMenuAction = onToggleStatus != null;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(Icons.route_outlined, color: color, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        route.routeLabel,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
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
                    color: color.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        route.statusLabel,
                        style: TextStyle(
                          color: color,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _InfoRow(
              icon: Icons.trip_origin,
              text: 'Starting Point: ${route.startLocation}',
            ),
            const SizedBox(height: 6),
            _InfoRow(
              icon: Icons.location_on_outlined,
              text: 'Destination: ${route.endLocation}',
            ),
            if (route.stopsCount != null || route.tripsCount != null) ...[
              const SizedBox(height: 6),
              _InfoRow(
                icon: Icons.list_alt_outlined,
                text:
                    'Stops: ${route.stopsCount ?? 0}  |  '
                    'Trips: ${route.tripsCount ?? 0}',
              ),
            ],
            if (route.description != null) ...[
              const SizedBox(height: 6),
              _InfoRow(icon: Icons.notes_outlined, text: route.description!),
            ],
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 8),
            if (isBusy)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    SizedBox(width: 8),
                    Text('Updating...'),
                  ],
                ),
              )
            else
              Row(
                children: [
                  if (onManageStops != null)
                    Expanded(
                      child: OutlinedButton(
                        onPressed: onManageStops,
                        style: _compactButtonStyle(theme),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.format_list_numbered, size: 18),
                            SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                'Manage Stops',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  if (onManageStops != null && onEdit != null)
                    const SizedBox(width: 8),
                  if (onEdit != null)
                    Expanded(
                      child: OutlinedButton(
                        onPressed: onEdit,
                        style: _compactButtonStyle(theme),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.edit_outlined, size: 18),
                            SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                'Edit Route',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  if (hasMenuAction) ...[
                    const SizedBox(width: 4),
                    PopupMenuButton<_RouteMenuAction>(
                      tooltip: 'More route actions',
                      onSelected: _handleMenuAction,
                      itemBuilder: (context) => [
                        PopupMenuItem<_RouteMenuAction>(
                          value: _RouteMenuAction.toggleStatus,
                          child: Row(
                            children: [
                              Icon(
                                route.isActive
                                    ? Icons.block
                                    : Icons.check_circle_outline,
                                size: 20,
                              ),
                              const SizedBox(width: 10),
                              Text(route.isActive ? 'Deactivate' : 'Activate'),
                            ],
                          ),
                        ),
                      ],
                      icon: const Icon(Icons.more_vert),
                    ),
                  ],
                ],
              ),
          ],
        ),
      ),
    );
  }

  ButtonStyle _compactButtonStyle(ThemeData theme) {
    return OutlinedButton.styleFrom(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      minimumSize: const Size(0, 40),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      children: [
        Icon(icon, size: 18, color: theme.colorScheme.onSurfaceVariant),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: theme.textTheme.bodyMedium,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
