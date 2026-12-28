import 'package:flutter/material.dart';

class WelcomeWidget extends StatelessWidget {
  const WelcomeWidget({super.key});
  @override
  Widget build(BuildContext context) {
    return const Text(
      'Welcome to Trekso',
      style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
    );
  }
}
