import 'package:flutter/material.dart';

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
          ],
        ),
      ),
    );
  }
}
