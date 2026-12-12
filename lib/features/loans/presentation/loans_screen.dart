import 'package:flutter/material.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_theme.dart';

class LoansScreen extends StatelessWidget {
  const LoansScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Loans')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _item(context, 'Susu Loan', 'GH₵500 - GH₵5,000', '10% flat interest'),
          _item(context, 'Personal Loan', 'GH₵500 - GH₵5,000', '14 weeks'),
          _item(context, 'Business Loan', 'GH₵1,000 - GH₵10,000', '14 weeks'),
        ],
      ),
    );
  }

  Widget _item(BuildContext context, String title, String limit, String detail) {
    return Card(
      child: ListTile(
        leading: const Icon(Icons.request_page_outlined, color: AppColors.blue),
        title: Text(title,
            style: const TextStyle(
                color: AppColors.blue, fontWeight: FontWeight.w800)),
        subtitle: Text('$limit\n$detail'),
        isThreeLine: true,
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.pushNamed(context, AppRoutes.loanApply,
            arguments: {'product': title}),
      ),
    );
  }
}
