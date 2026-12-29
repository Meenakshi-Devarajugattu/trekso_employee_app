import 'package:flutter/material.dart';

import 'core/app_theme.dart';
import 'utils/app_routes.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const TreksoEmployeeApp());
}

class TreksoEmployeeApp extends StatelessWidget {
  const TreksoEmployeeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Trekso Employee',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      initialRoute: AppRoutes.sessionCheck,
      routes: AppRoutes.routes,
    );
  }
}
