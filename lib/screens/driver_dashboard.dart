import 'package:flutter/material.dart';

import '../widgets/info_card.dart';
import '../widgets/section_heading.dart';

class DriverDashboard extends StatelessWidget {
  const DriverDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Driver Dashboard')),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            SectionHeading(
              title: 'Welcome, Driver!',
              subtitle: 'Your trips and schedule at a glance',
            ),

            SizedBox(height: 20),

            InfoCard(
              title: 'Assigned Bus',
              value: 'Bus 04',
              icon: Icons.directions_bus,
            ),

            InfoCard(title: "Today's Trips", value: '04', icon: Icons.route),

            InfoCard(
              title: 'Assigned Employees',
              value: '32',
              icon: Icons.groups,
            ),

            InfoCard(
              title: 'Next Departure',
              value: '08:30 AM',
              icon: Icons.schedule,
            ),
          ],
        ),
      ),
    );
  }
}
