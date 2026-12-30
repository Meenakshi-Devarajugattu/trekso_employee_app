import 'package:flutter/material.dart';

import '../models/bus.dart';

enum _BusMenuAction { toggleStatus, delete }

/// Card widget displaying a single bus with key information and actions.
class BusCard extends StatelessWidget {
  final Bus bus;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final VoidCallback? onToggleStatus;
  final bool isBusy;

  const BusCard({
    super.key,
    required this.bus,
    this.onEdit,
    this.onDelete,
    this.onToggleStatus,
    this.isBusy = false,
  });

  Color _statusColor() {
    switch (bus.status) {
      case 'active':
        return Colors.green;
      case 'inactive':
        return Colors.grey;
      case 'maintenance':
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  void _handleMenuAction(_BusMenuAction action) {
    switch (action) {
      case _BusMenuAction.toggleStatus:
        onToggleStatus?.call();
        break;
      case _BusMenuAction.delete:
        onDelete?.call();
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = _statusColor();
    final label = bus.statusLabel;
    final hasMenuActions = onToggleStatus != null || onDelete != null;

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
                  child: Icon(
                    Icons.directions_bus_outlined,
                    color: color,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        bus.registrationNumber,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (bus.busNumber != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          'Bus No: ${bus.busNumber}',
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
                        label,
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
              icon: Icons.people_outline,
              text: 'Capacity: ${bus.capacity} seats',
            ),
            const SizedBox(height: 6),
            _InfoRow(
              icon: Icons.person_outline,
              text: 'Driver: ${bus.displayDriverName}',
            ),
            if (bus.busModel != null) ...[
              const SizedBox(height: 6),
              _InfoRow(
                icon: Icons.info_outline,
                text: 'Model: ${bus.busModel}',
              ),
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
                  Expanded(
                    child: OutlinedButton(
                      onPressed: onEdit,
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.edit_outlined, size: 18),
                          SizedBox(width: 6),
                          Text('Edit'),
                        ],
                      ),
                    ),
                  ),
                  if (hasMenuActions) ...[
                    const SizedBox(width: 8),
                    PopupMenuButton<_BusMenuAction>(
                      tooltip: 'More bus actions',
                      onSelected: _handleMenuAction,
                      itemBuilder: (context) => [
                        if (onToggleStatus != null)
                          PopupMenuItem<_BusMenuAction>(
                            value: _BusMenuAction.toggleStatus,
                            child: Row(
                              children: [
                                Icon(
                                  bus.isInactive
                                      ? Icons.check_circle_outline
                                      : Icons.block,
                                  size: 20,
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  bus.isInactive ? 'Activate' : 'Deactivate',
                                ),
                              ],
                            ),
                          ),
                        if (onDelete != null)
                          const PopupMenuItem<_BusMenuAction>(
                            value: _BusMenuAction.delete,
                            child: Row(
                              children: [
                                Icon(
                                  Icons.delete_outline,
                                  size: 20,
                                  color: Colors.red,
                                ),
                                SizedBox(width: 10),
                                Text(
                                  'Delete',
                                  style: TextStyle(color: Colors.red),
                                ),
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
