import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../finance/data/product_catalog.dart';

class InvestmentApplyScreen extends StatefulWidget {
  const InvestmentApplyScreen({super.key});

  @override
  State<InvestmentApplyScreen> createState() => _InvestmentApplyScreenState();
}

class _InvestmentApplyScreenState extends State<InvestmentApplyScreen> {
  final _amount = TextEditingController();
  final _purpose = TextEditingController();
  List<Map<String, dynamic>> _products = [];
  String _product = '';
  DateTime _investmentDate = DateTime.now();
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  Future<void> _loadProducts() async {
    await ProductCatalog.seedDefaults();
    final snapshot = await FirebaseFirestore.instance
        .collection('investmentProducts')
        .where('isActive', isEqualTo: true)
        .get();
    final products = snapshot.docs.map((doc) => doc.data()).toList();
    if (!mounted) return;
    setState(() {
      _products = products;
      if (products.isNotEmpty) {
        _product = products.first['name']?.toString() ?? '';
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args =
        ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    if (args?['duration'] is String) {
      // Duration comes from the catalog and is displayed as product detail.
    }
    if (args?['amount'] is String) _amount.text = args!['amount'] as String;
    if (args?['product'] is String) _product = args!['product'] as String;
  }

  @override
  void dispose() {
    _amount.dispose();
    _purpose.dispose();
    super.dispose();
  }

  Map<String, dynamic> get _selectedData {
    for (final product in _products) {
      if (product['name']?.toString() == _product) return product;
    }
    return {};
  }

  Future<void> _submit() async {
    final amount = num.tryParse(_amount.text) ?? 0;
    if (amount <= 0 || _product.isEmpty) return;
    setState(() => _submitting = true);
    try {
      final data = _selectedData;
      final rate =
          (data['interestRate'] is num ? data['interestRate'] as num : 0) / 100;
      await FirebaseFirestore.instance.collection('investments').add({
        'ownerUid': FirebaseAuth.instance.currentUser?.uid,
        'product': _product,
        'currency': 'GHS',
        'duration': data['duration']?.toString() ?? '',
        'principalPesewas': (amount * 100).round(),
        'interestRate': rate,
        'purpose': _purpose.text.trim(),
        'investmentDate':
            '${_investmentDate.year}-${_investmentDate.month.toString().padLeft(2, '0')}-${_investmentDate.day.toString().padLeft(2, '0')}',
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Investment submitted for approval')),
      );
      Navigator.pushNamedAndRemoveUntil(
        context,
        AppRoutes.myInvestments,
        (_) => false,
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = _selectedData;
    final rate = data['interestRate'] is num
        ? (data['interestRate'] as num).toStringAsFixed(0)
        : '0';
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
            value: _product.isEmpty ? null : _product,
            decoration: const InputDecoration(labelText: 'Investment Product'),
            items: _products
                .map(
                  (product) => DropdownMenuItem(
                    value: product['name']?.toString() ?? '',
                    child: Text(product['name']?.toString() ?? ''),
                  ),
                )
                .toList(),
            onChanged: (value) => setState(() => _product = value ?? ''),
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
                    'Interest Rate: $rate%',
                    style: const TextStyle(
                      color: AppColors.orange,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text('Term: ${data['duration'] ?? ''}'),
                  Text('Interest Type: ${data['interestType'] ?? 'Fixed'}'),
                  Text('Tier: ${data['tier'] ?? 'Active Tier'}'),
                  Text(
                    'Limits: GHS ${(data['minAmount'] is num ? (data['minAmount'] as num).toStringAsFixed(2) : '0.00')} - ${(data['maxAmount'] is num ? (data['maxAmount'] as num).toStringAsFixed(2) : '0.00')}',
                  ),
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
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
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
