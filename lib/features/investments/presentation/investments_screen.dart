import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../finance/data/product_catalog.dart';

class InvestmentsScreen extends StatelessWidget {
  const InvestmentsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    ProductCatalog.seedDefaults();
    return Scaffold(
      appBar: AppBar(title: const Text('Cash Plus Fixed Deposit')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: ProductCatalog.activeInvestmentProducts(),
        builder: (context, snapshot) {
          final docs = snapshot.data?.docs ?? [];
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          if (docs.isEmpty) {
            return const Center(child: Text('No active investment products'));
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              for (final doc in docs)
                _term(
                  context,
                  doc.data()['duration']?.toString() ?? '',
                  '${doc.data()['interestRate'] ?? 0}%',
                  productName: doc.data()['name']?.toString() ??
                      'Fixed Deposit Investment',
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _term(
    BuildContext context,
    String duration,
    String rate, {
    required String productName,
  }) {
    return Card(
      child: ListTile(
        leading: const Icon(Icons.savings_outlined, color: AppColors.blue),
        title: Text(duration,
            style: const TextStyle(
                color: AppColors.blue, fontWeight: FontWeight.w800)),
        subtitle: Text('Interest rate: $rate'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () =>
            Navigator.pushNamed(context, AppRoutes.investmentApply, arguments: {
          'duration': duration,
          'rate': rate,
          'product': productName,
        }),
      ),
    );
  }
}
