import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';

class LoanCalculatorScreen extends StatefulWidget {
  const LoanCalculatorScreen({super.key});

  @override
  State<LoanCalculatorScreen> createState() => _LoanCalculatorScreenState();
}

class _LoanCalculatorScreenState extends State<LoanCalculatorScreen> {
  final _amount = TextEditingController(text: '1000');
  String _product = 'Susu Loan';

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final amount = num.tryParse(_amount.text) ?? 0;
    final interest = amount * .10;
    final fee = amount * .06;
    final total = amount + interest + fee;
    final periods = _product == 'Susu Loan' ? 91 : 14;
    final weekly = _product == 'Susu Loan' ? total / 13 : total / 14;
    return Scaffold(
      appBar: AppBar(title: const Text('Loan Calculator')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          TextField(
            controller: _amount,
            keyboardType: TextInputType.number,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Amount',
              prefixText: 'GH₵ ',
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: _product,
            decoration: const InputDecoration(labelText: 'Product'),
            items: const [
              DropdownMenuItem(value: 'Susu Loan', child: Text('Susu Loan')),
              DropdownMenuItem(value: 'Personal Loan', child: Text('Personal Loan')),
              DropdownMenuItem(value: 'Business Loan', child: Text('Business Loan')),
            ],
            onChanged: (value) => setState(() => _product = value!),
          ),
          const SizedBox(height: 16),
          _result('Interest (10%)', interest),
          _result('Processing Fee (6%)', fee),
          _result('Total Repayable', total),
          _result(_product == 'Susu Loan' ? 'Daily Repayment (approx.)' : 'Weekly Repayment', _product == 'Susu Loan' ? total / periods : weekly),
        ],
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
