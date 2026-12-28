import 'package:flutter/material.dart';

class EmployeeInfoCard extends StatelessWidget {
  const EmployeeInfoCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            Text(
              'Employee Information',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 12),
            Text('Employee Name: Meenakshi'),
            Text('Employee ID: 262905004'),
            Text('Department: Tech'),
            Text('Company: TREKSO PRIVATE LIMITED'),
          ],
        ),
      ),
    );
  }
}
