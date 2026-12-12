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
    final args = ModalRoute.of(context)?.settings.arguments
        as Map<String, dynamic>?;
    if (args?['product'] is String) _product = args!['product'] as String;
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
    return Scaffold(
      appBar: AppBar(title: const Text('Apply for Loan')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          DropdownButtonFormField<String>(
            value: _product,
            decoration: const InputDecoration(labelText: 'Loan Product'),
            items: const [
              DropdownMenuItem(value: 'Susu Loan', child: Text('Susu Loan')),
              DropdownMenuItem(value: 'Personal Loan', child: Text('Personal Loan')),
              DropdownMenuItem(value: 'Business Loan', child: Text('Business Loan')),
            ],
            onChanged: (value) => setState(() => _product = value!),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.orange.withOpacity(.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text(
              '10% flat interest  •  6% processing fee\n'
              'Susu: 91 days  •  Personal/Business: 14 weeks',
            ),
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
