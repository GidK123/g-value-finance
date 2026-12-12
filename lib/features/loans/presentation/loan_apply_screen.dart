import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';

class LoanApplyScreen extends StatefulWidget {
  const LoanApplyScreen({super.key});

  @override
  State<LoanApplyScreen> createState() => _LoanApplyScreenState();
}

class _LoanApplyScreenState extends State<LoanApplyScreen> {
  final _amount = TextEditingController();
  final _purpose = TextEditingController();
  String _product = 'Susu Loan';
  DateTime _firstPayment = DateTime.now().add(const Duration(days: 30));
  String _currency = 'GHS';
  bool _submitting = false;

  @override
  void dispose() {
    _amount.dispose();
    _purpose.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args =
        ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    if (args?['product'] is String) _product = args!['product'] as String;
    if (args?['amount'] is String) _amount.text = args!['amount'] as String;
  }

  Future<void> _submit() async {
    final amount = num.tryParse(_amount.text) ?? 0;
    if (amount <= 0 || _purpose.text.trim().isEmpty) return;
    setState(() => _submitting = true);
    await FirebaseFirestore.instance.collection('loans').add({
      'ownerUid': FirebaseAuth.instance.currentUser?.uid,
      'product': _product,
      'principalPesewas': (amount * 100).round(),
      'interestPesewas': (amount * 0.10 * 100).round(),
      'feePesewas': (amount * 0.06 * 100).round(),
      'purpose': _purpose.text.trim(),
      'currency': _currency,
      'firstPaymentDate':
          '${_firstPayment.year}-${_firstPayment.month.toString().padLeft(2, '0')}-${_firstPayment.day.toString().padLeft(2, '0')}',
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
    });
    if (!mounted) return;
    setState(() => _submitting = false);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Loan submitted for approval')),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final highlights = switch (_product) {
      'Business Loan' => (
          '10.00%',
          '14 weeks',
          'GHS 1000 - 10000',
        ),
      'Personal Loan' => (
          '10.00%',
          '14 weeks',
          'GHS 500 - 5000',
        ),
      _ => (
          '10.00%',
          '13 weeks',
          'GHS 500 - 5000',
        ),
    };
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Apply for Loan')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.navy, AppColors.navyGradientEnd],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Apply For New Loan',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    _OrangePill(text: 'Loan'),
                  ],
                ),
                SizedBox(height: 6),
                Text(
                  'Choose a product and submit your application.',
                  style: TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: _product,
            decoration: const InputDecoration(labelText: 'Loan Product'),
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
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'PRODUCT HIGHLIGHTS',
                    style: TextStyle(
                      color: AppColors.navy,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text('Interest Rate: ${highlights.$1}',
                      style: const TextStyle(
                        color: AppColors.orange,
                        fontWeight: FontWeight.w800,
                      )),
                  Text('Interest Type: Flat'),
                  Text('Duration: ${highlights.$2}'),
                  const Text('Security Deposit: 0%'),
                  const Text('Processing Fee: 6%'),
                  Text('Limits: ${highlights.$3}'),
                  const SizedBox(height: 8),
                  const _OrangePill(text: 'Active Tier'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: _currency,
            decoration: const InputDecoration(labelText: 'Currency'),
            items: const [
              DropdownMenuItem(value: 'GHS', child: Text('GHS')),
            ],
            onChanged: (value) => setState(() => _currency = value!),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _amount,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              prefixText: 'GH₵ ',
              labelText: 'Loan Amount',
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () async {
              final date = await showDatePicker(
                context: context,
                initialDate: _firstPayment,
                firstDate: DateTime.now(),
                lastDate: DateTime.now().add(const Duration(days: 365 * 3)),
              );
              if (date != null) setState(() => _firstPayment = date);
            },
            icon: const Icon(Icons.calendar_today),
            label: Text(
              'First Payment: ${_firstPayment.year}-${_firstPayment.month.toString().padLeft(2, '0')}-${_firstPayment.day.toString().padLeft(2, '0')}',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _purpose,
            maxLines: 3,
            decoration: const InputDecoration(labelText: 'Loan Purpose'),
          ),
          const SizedBox(height: 18),
          ElevatedButton(
            onPressed: _submitting ? null : _submit,
            child: _submitting
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white))
                : const Text('Submit for Approval'),
          ),
        ],
      ),
    );
  }
}

class _OrangePill extends StatelessWidget {
  const _OrangePill({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.orange,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w800,
          fontSize: 12,
        ),
      ),
    );
  }
}
