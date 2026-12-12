import 'package:flutter/material.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_theme.dart';

class InvestmentsScreen extends StatelessWidget {
  const InvestmentsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Cash Plus Fixed Deposit')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _term(context, '3 Months', '6%'),
          _term(context, '6 Months', '13%'),
          _term(context, '9 Months', '20%'),
          _term(context, '12 Months', '28%'),
        ],
      ),
    );
  }

  Widget _term(BuildContext context, String duration, String rate) {
    return Card(
      child: ListTile(
        leading: const Icon(Icons.savings_outlined, color: AppColors.blue),
        title: Text(duration,
            style: const TextStyle(
                color: AppColors.blue, fontWeight: FontWeight.w800)),
        subtitle: Text('Interest rate: $rate'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.pushNamed(context, AppRoutes.investmentApply,
            arguments: {'duration': duration, 'rate': rate}),
      ),
    );
  }
}
