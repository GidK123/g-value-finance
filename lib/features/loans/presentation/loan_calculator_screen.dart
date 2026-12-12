import 'package:flutter/material.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_theme.dart';

class LoanCalculatorScreen extends StatefulWidget {
  const LoanCalculatorScreen({super.key});

  @override
  State<LoanCalculatorScreen> createState() => _LoanCalculatorScreenState();
}

class _LoanCalculatorScreenState extends State<LoanCalculatorScreen> {
  final _amount = TextEditingController(text: '1000');
  final _term = TextEditingController(text: '13');
  final _rate = TextEditingController(text: '10');
  String _product = 'Susu Loan';

  @override
  void dispose() {
    _amount.dispose();
    _term.dispose();
    _rate.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final amount = num.tryParse(_amount.text) ?? 0;
    final term = num.tryParse(_term.text) ?? 0;
    final rate = (num.tryParse(_rate.text) ?? 0) / 100;
    final interest = amount * rate * term / 12;
    final total = amount + interest;
    final monthly = term == 0 ? 0 : total / term;
    return Scaffold(
      backgroundColor: AppColors.background,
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
              DropdownMenuItem(
                  value: 'Personal Loan', child: Text('Personal Loan')),
              DropdownMenuItem(
                  value: 'Business Loan', child: Text('Business Loan')),
            ],
            onChanged: (value) => setState(() => _product = value!),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _term,
            keyboardType: TextInputType.number,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Loan Term Months',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _rate,
            keyboardType: TextInputType.number,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Interest Rate %',
            ),
          ),
          const SizedBox(height: 12),
          const TextField(
            readOnly: true,
            decoration: InputDecoration(
              labelText: 'Currency',
              hintText: 'GHS',
            ),
          ),
          const SizedBox(height: 12),
          const TextField(
            readOnly: true,
            decoration: InputDecoration(
              labelText: 'Interest Type',
              hintText: 'Flat',
            ),
          ),
          const SizedBox(height: 16),
          _result('Monthly Payment', monthly),
          _result('Total Interest', interest),
          _result('Total Repayment', total),
          const SizedBox(height: 8),
          ElevatedButton(
            onPressed: () => Navigator.pushNamed(
              context,
              AppRoutes.loanApply,
              arguments: {
                'product': _product,
                'amount': _amount.text,
                'term': _term.text,
                'rate': _rate.text,
              },
            ),
            child: const Text('Apply For This Loan'),
          ),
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
