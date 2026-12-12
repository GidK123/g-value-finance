import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';

class MyInvestmentsScreen extends StatelessWidget {
  const MyInvestmentsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Investments')),
      body: const Center(
        child: Text(
          'No Active Investment Available',
          style: TextStyle(color: AppColors.grey, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}
