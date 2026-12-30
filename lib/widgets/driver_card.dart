import 'package:flutter/material.dart';

import '../models/driver.dart';

enum _DriverMenuAction { toggleStatus, delete }

/// Card widget displaying a single driver with key information and actions.
class DriverCard extends StatelessWidget {
  final Driver driver;
  final VoidCallback? onView;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final VoidCallback? onToggleStatus;
  final bool isBusy;

  const DriverCard({
    super.key,
    required this.driver,
    this.onView,
    this.onEdit,
    this.onDelete,
    this.onToggleStatus,
    this.isBusy = false,
  });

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

  void _handleMenuAction(_DriverMenuAction action) {
    switch (action) {
      case _DriverMenuAction.toggleStatus:
        onToggleStatus?.call();
        break;
      case _DriverMenuAction.delete:
        onDelete?.call();
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = _statusColor(driver.status);
    final isInactive = driver.status == 'inactive';
    final hasMenuActions = onToggleStatus != null || onDelete != null;
    final hasButtons = onView != null || onEdit != null;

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
                CircleAvatar(
                  radius: 21,
                  backgroundColor: color.withValues(alpha: 0.14),
                  child: Icon(Icons.badge_outlined, color: color),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        driver.name.isEmpty ? 'Unnamed driver' : driver.name,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (driver.driverCode.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          driver.driverCode,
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
                  child: Text(
                    driver.statusLabel,
                    style: TextStyle(
                      color: color,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _InfoRow(
              icon: Icons.phone_outlined,
              text: 'Phone: ${driver.phone ?? 'Not provided'}',
            ),
            if (driver.email != null) ...[
              const SizedBox(height: 6),
              _InfoRow(
                icon: Icons.email_outlined,
                text: 'Email: ${driver.email}',
              ),
            ],
            const SizedBox(height: 6),
            _InfoRow(
              icon: Icons.credit_card_outlined,
              text: 'License: ${driver.licenseNumber}',
            ),
            const SizedBox(height: 6),
            _InfoRow(
              icon: Icons.workspace_premium_outlined,
              text: 'Experience: ${driver.experienceYears} years',
            ),
            if (driver.hasAssignedBus) ...[
              const SizedBox(height: 6),
              _InfoRow(
                icon: Icons.directions_bus_outlined,
                text: 'Assigned Bus: ${driver.assignedBusLabel}',
              ),
            ],
            if (hasButtons || hasMenuActions) ...[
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
                    if (onView != null)
                      Expanded(
                        child: OutlinedButton(
                          onPressed: onView,
                          style: _compactButtonStyle(theme),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.visibility_outlined, size: 18),
                              SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  'View Details',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    if (onView != null && onEdit != null)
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
                              SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  'Edit',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    if (hasButtons && hasMenuActions) const SizedBox(width: 4),
                    if (hasMenuActions)
                      PopupMenuButton<_DriverMenuAction>(
                        tooltip: 'More driver actions',
                        onSelected: _handleMenuAction,
                        itemBuilder: (context) => [
                          if (onToggleStatus != null)
                            PopupMenuItem<_DriverMenuAction>(
                              value: _DriverMenuAction.toggleStatus,
                              child: Row(
                                children: [
                                  Icon(
                                    isInactive
                                        ? Icons.check_circle_outline
                                        : Icons.block,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 10),
                                  Text(isInactive ? 'Activate' : 'Deactivate'),
                                ],
                              ),
                            ),
                          if (onDelete != null)
                            const PopupMenuItem<_DriverMenuAction>(
                              value: _DriverMenuAction.delete,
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
                ),
            ],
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
