import 'package:flutter/material.dart';

class LoanPaymentScreen extends StatefulWidget {
  const LoanPaymentScreen({super.key});

  @override
  State<LoanPaymentScreen> createState() => _LoanPaymentScreenState();
}

class _LoanPaymentScreenState extends State<LoanPaymentScreen> {
  final _amount = TextEditingController();
  String _source = 'Savings';
  String _loan = 'No active loan';

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Loan Payment')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'Loan payments are temporarily unavailable while a secure '
            'payment service is being set up.',
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            value: _loan,
            decoration: const InputDecoration(labelText: 'Select Loan'),
            items: const [
              DropdownMenuItem(
                  value: 'No active loan', child: Text('No active loan')),
            ],
            onChanged: (value) => setState(() => _loan = value!),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _amount,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Amount',
              prefixText: 'GH₵ ',
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: _source,
            decoration: const InputDecoration(labelText: 'Pay From'),
            items: const [
              DropdownMenuItem(
                  value: 'Savings', child: Text('Savings Account')),
              DropdownMenuItem(
                  value: 'MoMo', child: Text('Mobile Money via Paystack')),
            ],
            onChanged: (value) => setState(() => _source = value!),
          ),
          const SizedBox(height: 18),
          const ElevatedButton(
            onPressed: null,
            child: Text('Loan payments unavailable'),
          ),
        ],
      ),
    );
  }
}
