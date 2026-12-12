import 'package:flutter/material.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_theme.dart';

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
  void dispose() {
    _principal.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final principal = num.tryParse(_principal.text) ?? 0;
    final rate = switch (_duration) {
      '3 Months' => .06,
      '6 Months' => .13,
      '9 Months' => .20,
      '12 Months' => .28,
      _ => .06,
    };
    final interest = principal * rate;
    final monthlyInterest = principal *
        rate /
        (switch (_duration) {
          '3 Months' => 3,
          '6 Months' => 6,
          '9 Months' => 9,
          '12 Months' => 12,
          _ => 12,
        });
    final maturity = principal + interest;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Investment Calculator')),
      body: ListView(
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
          DropdownButtonFormField<String>(
            value: _duration,
            decoration: const InputDecoration(labelText: 'Duration'),
            items: const [
              DropdownMenuItem(value: '3 Months', child: Text('3 Months - 6%')),
              DropdownMenuItem(
                  value: '6 Months', child: Text('6 Months - 13%')),
              DropdownMenuItem(
                  value: '9 Months', child: Text('9 Months - 20%')),
              DropdownMenuItem(
                  value: '12 Months', child: Text('12 Months - 28%')),
            ],
            onChanged: (value) => setState(() => _duration = value!),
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
