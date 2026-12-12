import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../finance/data/product_catalog.dart';

class InvestmentCalculatorScreen extends StatefulWidget {
  const InvestmentCalculatorScreen({super.key});

  @override
  State<InvestmentCalculatorScreen> createState() =>
      _InvestmentCalculatorScreenState();
}

class _InvestmentCalculatorScreenState
    extends State<InvestmentCalculatorScreen> {
  final _principal = TextEditingController(text: '10000');
  String _duration = '12 Months';

  @override
  void initState() {
    super.initState();
    ProductCatalog.seedDefaults();
  }

  @override
  void dispose() {
    _principal.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Investment Calculator')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: ProductCatalog.activeInvestmentProducts(),
        builder: (context, snapshot) {
          final products = snapshot.data?.docs ?? [];
          final productData = products.isNotEmpty
              ? products.first.data()
              : <String, dynamic>{
                  'name': '',
                  'interestRate': 0,
                  'duration': '',
                };
          final rate =
              ((productData['interestRate'] as num?)?.toDouble() ?? 12) / 100;
          final principal = num.tryParse(_principal.text) ?? 0;
          final interest = principal * rate;
          final termMonths = int.tryParse(RegExp(r'\d+').stringMatch(
                      productData['duration']?.toString() ?? '12') ??
                  '12') ??
              12;
          final monthlyInterest =
              termMonths == 0 ? 0 : principal * rate / termMonths;
          final maturity = principal + interest;
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              TextField(
                controller: _principal,
                keyboardType: TextInputType.number,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'Principal',
                  prefixText: 'GH₵ ',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                readOnly: true,
                decoration: InputDecoration(
                  labelText: 'Duration',
                  hintText: productData['duration']?.toString() ?? '12 months',
                ),
              ),
              const SizedBox(height: 16),
              _result('Monthly Interest', monthlyInterest),
              _result('Total Interest', interest),
              _result('Total Maturity', maturity),
              const SizedBox(height: 8),
              ElevatedButton(
                onPressed: () => Navigator.pushNamed(
                  context,
                  AppRoutes.investmentApply,
                  arguments: {
                    'duration': _duration,
                    'amount': _principal.text,
                    'rate': (rate * 100).toStringAsFixed(0),
                  },
                ),
                child: const Text('Invest Now'),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _result(String label, num amount) {
    return Card(
      child: ListTile(
        title: Text(label),
        trailing: Text(
          'GH₵ ${amount.toStringAsFixed(2)}',
          style: const TextStyle(
              color: AppColors.blue, fontWeight: FontWeight.w800),
        ),
      ),
    );
  }
}
