import 'package:flutter/material.dart';

import '../utils/app_routes.dart';
import '../widgets/info_card.dart';
import '../widgets/section_heading.dart';

class AdminDashboard extends StatelessWidget {
  const AdminDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Admin Dashboard')),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            SectionHeading(
              title: 'Welcome, Admin!',
              subtitle: 'Overview of the Trekso bus fleet',
            ),

            SizedBox(height: 20),

            InfoCard(
              title: 'Total Employees',
              value: '128',
              icon: Icons.people,
            ),

            InfoCard(
              title: 'Total Buses',
              value: '12',
              icon: Icons.directions_bus,
            ),

            InfoCard(title: 'Active Routes', value: '08', icon: Icons.route),

            InfoCard(title: 'Drivers', value: '14', icon: Icons.badge),

            SizedBox(height: 20),

            // Bus Management Section
            _BusManagementSection(),

            SizedBox(height: 20),

            // Route Management Section
            _RouteManagementSection(),

            SizedBox(height: 20),

            // Driver Management Section
            _DriverManagementSection(),

            SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}

/// Bus Management section inside the Admin Dashboard.
class _BusManagementSection extends StatelessWidget {
  const _BusManagementSection();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.directions_bus,
                  color: theme.colorScheme.primary,
                  size: 28,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Bus Management',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'Register and manage buses',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            Text(
              'View the fleet, register a new bus, update bus details, and '
              'deactivate or remove buses.',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pushNamed(context, AppRoutes.busList);
                },
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.directions_bus_outlined),
                    SizedBox(width: 8),
                    Text('Manage Buses'),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Route Management section inside the Admin Dashboard.
class _RouteManagementSection extends StatelessWidget {
  const _RouteManagementSection();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.route_outlined,
                  color: theme.colorScheme.primary,
                  size: 28,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Route Management',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'Manage routes, stops and pickup/drop points',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            Text(
              'View existing routes, add or edit route details, activate or '
              'deactivate routes, and arrange ordered stops with pickup and '
              'drop availability.',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pushNamed(context, AppRoutes.routeList);
                },
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.route_outlined),
                    SizedBox(width: 8),
                    Text('Manage Routes'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () {
                  Navigator.pushNamed(context, AppRoutes.addRoute);
                },
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.add_road),
                    SizedBox(width: 8),
                    Text('Add New Route'),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Driver Management section inside the Admin Dashboard.
class _DriverManagementSection extends StatelessWidget {
  const _DriverManagementSection();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.badge_outlined,
                  color: theme.colorScheme.primary,
                  size: 28,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Driver Management',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'Manage drivers and bus assignments',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            Text(
              'View driver details, add or edit driver information, '
              'deactivate drivers, and assign available drivers to buses.',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () {
                  Navigator.pushNamed(context, AppRoutes.driverList);
                },
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.badge_outlined),
                    SizedBox(width: 8),
                    Text('Manage Drivers'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () {
                  Navigator.pushNamed(context, AppRoutes.addDriver);
                },
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.person_add_alt_1),
                    SizedBox(width: 8),
                    Text('Add New Driver'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pushNamed(context, AppRoutes.driverAssignment);
                },
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.assignment_ind_outlined),
                    SizedBox(width: 8),
                    Text('Assign Driver'),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
