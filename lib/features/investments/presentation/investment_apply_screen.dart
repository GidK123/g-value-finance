import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class InvestmentApplyScreen extends StatefulWidget {
  const InvestmentApplyScreen({super.key});

  @override
  State<InvestmentApplyScreen> createState() => _InvestmentApplyScreenState();
}

class _InvestmentApplyScreenState extends State<InvestmentApplyScreen> {
  final _amount = TextEditingController();
  final _purpose = TextEditingController();
  String _duration = '3 Months';
  double _rate = .06;
  bool _submitting = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args =
        ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    if (args?['duration'] is String) _duration = args!['duration'] as String;
  }

  @override
  void dispose() {
    _amount.dispose();
    _purpose.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final amount = num.tryParse(_amount.text) ?? 0;
    if (amount <= 0) return;
    setState(() => _submitting = true);
    await FirebaseFirestore.instance.collection('investments').add({
      'ownerUid': FirebaseAuth.instance.currentUser?.uid,
      'product': 'Cash Plus Fixed Deposit',
      'currency': 'GHS',
      'duration': _duration,
      'principalPesewas': (amount * 100).round(),
      'interestRate': _rate,
      'purpose': _purpose.text.trim(),
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
    });
    if (!mounted) return;
    setState(() => _submitting = false);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Investment submitted for approval')),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Apply for Investment')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          DropdownButtonFormField<String>(
            value: _duration,
            decoration: const InputDecoration(labelText: 'Duration'),
            items: const [
              DropdownMenuItem(value: '3 Months', child: Text('3 Months - 6%')),
              DropdownMenuItem(value: '6 Months', child: Text('6 Months - 13%')),
              DropdownMenuItem(value: '9 Months', child: Text('9 Months - 20%')),
              DropdownMenuItem(value: '12 Months', child: Text('12 Months - 28%')),
            ],
            onChanged: (value) {
              setState(() {
                _duration = value!;
                _rate = switch (_duration) {
                  '3 Months' => .06,
                  '6 Months' => .13,
                  '9 Months' => .20,
                  '12 Months' => .28,
                  _ => .06,
                };
              });
            },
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
          TextField(
            controller: _purpose,
            decoration: const InputDecoration(labelText: 'Purpose'),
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
                : const Text('Submit Investment'),
          ),
        ],
      ),
    );
  }
}
