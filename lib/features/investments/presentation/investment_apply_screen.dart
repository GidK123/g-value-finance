import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';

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
  DateTime _investmentDate = DateTime.now();
  bool _submitting = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args =
        ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    if (args?['duration'] is String) _duration = args!['duration'] as String;
    if (args?['amount'] is String) _amount.text = args!['amount'] as String;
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
      'investmentDate':
          '${_investmentDate.year}-${_investmentDate.month.toString().padLeft(2, '0')}-${_investmentDate.day.toString().padLeft(2, '0')}',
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
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Apply for Investment')),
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
                        'Make New Investment',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    _OrangePill(text: 'Investment'),
                  ],
                ),
                SizedBox(height: 6),
                Text(
                  'Grow your capital securely.',
                  style: TextStyle(color: Colors.white70),
                ),
              ],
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
                  Text(
                    'Interest Rate: ${(_rate * 100).toStringAsFixed(0)}%',
                    style: const TextStyle(
                      color: AppColors.orange,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text('Term: $_duration'),
                  const Text('Interest Type: Fixed'),
                  const Text('Active Tier'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () async {
              final date = await showDatePicker(
                context: context,
                initialDate: _investmentDate,
                firstDate: DateTime.now(),
                lastDate: DateTime.now().add(const Duration(days: 365 * 3)),
              );
              if (date != null) setState(() => _investmentDate = date);
            },
            icon: const Icon(Icons.calendar_today),
            label: Text(
              'Investment Date: ${_investmentDate.year}-${_investmentDate.month.toString().padLeft(2, '0')}-${_investmentDate.day.toString().padLeft(2, '0')}',
            ),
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
