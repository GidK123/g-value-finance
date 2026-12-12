import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../finance/data/product_catalog.dart';

class LoansScreen extends StatelessWidget {
  const LoansScreen({super.key});

  @override
  Widget build(BuildContext context) {
    ProductCatalog.seedDefaults();
    return Scaffold(
      appBar: AppBar(title: const Text('Loans')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: ProductCatalog.activeLoanProducts(),
        builder: (context, snapshot) {
          final docs = snapshot.data?.docs ?? [];
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          if (docs.isEmpty) {
            return const Center(child: Text('No active loan products'));
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              for (final doc in docs)
                _item(
                  context,
                  doc.data()['name']?.toString() ?? 'Loan',
                  'GHS ${doc.data()['minAmount'] ?? 0} - ${doc.data()['maxAmount'] ?? 0}',
                  '${doc.data()['interestRate'] ?? 0}% ${doc.data()['interestType'] ?? ''}',
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _item(
      BuildContext context, String title, String limit, String detail) {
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
