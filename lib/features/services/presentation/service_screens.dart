import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

class SharesScreen extends StatefulWidget {
  const SharesScreen({super.key});

  @override
  State<SharesScreen> createState() => _SharesScreenState();
}

class _SharesScreenState extends State<SharesScreen> {
  final _count = TextEditingController(text: '1');
  static const pricePesewas = 1000;

  @override
  void dispose() {
    _count.dispose();
    super.dispose();
  }

  Future<void> _buy() async {
    final count = int.tryParse(_count.text) ?? 0;
    if (count < 1) return;
    await FirebaseFirestore.instance.collection('shares').add({
      'ownerUid': FirebaseAuth.instance.currentUser?.uid,
      'quantity': count,
      'pricePerSharePesewas': pricePesewas,
      'totalPesewas': count * pricePesewas,
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
    });
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Share purchase submitted')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final count = int.tryParse(_count.text) ?? 0;
    return Scaffold(
      appBar: AppBar(title: const Text('Buy Shares')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          TextField(
            controller: _count,
            onChanged: (_) => setState(() {}),
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Number of Shares'),
          ),
          const SizedBox(height: 16),
          Text('Price per share: GH₵ ${(pricePesewas / 100).toStringAsFixed(2)}'),
          Text('Total: GH₵ ${(count * pricePesewas / 100).toStringAsFixed(2)}'),
          const SizedBox(height: 18),
          ElevatedButton(onPressed: _buy, child: const Text('Buy Shares')),
        ],
      ),
    );
  }
}

class AirtimeDataScreen extends StatefulWidget {
  const AirtimeDataScreen({super.key});

  @override
  State<AirtimeDataScreen> createState() => _AirtimeDataScreenState();
}

class _AirtimeDataScreenState extends State<AirtimeDataScreen> {
  final _phone = TextEditingController();
  final _amount = TextEditingController();
  String _network = 'MTN';
  bool _automatic = false;
  bool _data = false;

  @override
  void dispose() {
    _phone.dispose();
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Airtime & Data')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: false, label: Text('Airtime')),
              ButtonSegment(value: true, label: Text('Data')),
            ],
            selected: {_data},
            onSelectionChanged: (value) => setState(() => _data = value.first),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: _network,
            decoration: const InputDecoration(labelText: 'Network'),
            items: const [
              DropdownMenuItem(value: 'MTN', child: Text('MTN')),
              DropdownMenuItem(value: 'Telecel', child: Text('Telecel')),
              DropdownMenuItem(value: 'AirtelTigo', child: Text('AirtelTigo')),
            ],
            onChanged: (value) => setState(() => _network = value!),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _phone,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              labelText: 'Phone Number',
              prefixIcon: Icon(Icons.phone_android),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _amount,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: _data ? 'Data Bundle' : 'Amount (GH₵)',
            ),
          ),
          SwitchListTile(
            value: _automatic,
            onChanged: (value) => setState(() => _automatic = value),
            title: const Text('Automatic Purchase'),
          ),
          ElevatedButton(
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Purchase request submitted')),
              );
            },
            child: Text(_data ? 'Buy Data' : 'Buy Airtime'),
          ),
        ],
      ),
    );
  }
}

class EcgCreditScreen extends StatefulWidget {
  const EcgCreditScreen({super.key});

  @override
  State<EcgCreditScreen> createState() => _EcgCreditScreenState();
}

class _EcgCreditScreenState extends State<EcgCreditScreen> {
  final _meter = TextEditingController();
  final _amount = TextEditingController();
  String _source = 'Savings';

  @override
  void dispose() {
    _meter.dispose();
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Buy ECG Credit')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          TextField(
            controller: _meter,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Meter Number',
              prefixIcon: Icon(Icons.electric_bolt_outlined),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _amount,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Amount (GH₵)'),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: _source,
            decoration: const InputDecoration(labelText: 'Pay From'),
            items: const [
              DropdownMenuItem(value: 'Savings', child: Text('Savings')),
              DropdownMenuItem(value: 'MoMo', child: Text('Mobile Money')),
            ],
            onChanged: (value) => setState(() => _source = value!),
          ),
          const SizedBox(height: 18),
          ElevatedButton(
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('ECG credit purchase submitted')),
              );
            },
            child: const Text('Buy ECG Credit'),
          ),
        ],
      ),
    );
  }
}

class HirePurchaseScreen extends StatefulWidget {
  const HirePurchaseScreen({super.key});

  @override
  State<HirePurchaseScreen> createState() => _HirePurchaseScreenState();
}

class _HirePurchaseScreenState extends State<HirePurchaseScreen> {
  final _price = TextEditingController();
  final _downPayment = TextEditingController();
  String _category = 'Phone';
  String _duration = '3 Months';

  @override
  void dispose() {
    _price.dispose();
    _downPayment.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    await FirebaseFirestore.instance.collection('hirePurchases').add({
      'ownerUid': FirebaseAuth.instance.currentUser?.uid,
      'category': _category,
      'itemPricePesewas':
          ((num.tryParse(_price.text) ?? 0) * 100).round(),
      'downPaymentPesewas':
          ((num.tryParse(_downPayment.text) ?? 0) * 100).round(),
      'duration': _duration,
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
    });
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Hire purchase request submitted')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Hire Purchase')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          DropdownButtonFormField<String>(
            value: _category,
            decoration: const InputDecoration(labelText: 'Category'),
            items: const [
              DropdownMenuItem(value: 'Phone', child: Text('Phone')),
              DropdownMenuItem(value: 'Fridge', child: Text('Fridge')),
              DropdownMenuItem(value: 'TV', child: Text('TV')),
            ],
            onChanged: (value) => setState(() => _category = value!),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _price,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Item Price (GH₵)'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _downPayment,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Down Payment (GH₵)'),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: _duration,
            decoration: const InputDecoration(labelText: 'Duration'),
            items: const [
              DropdownMenuItem(value: '3 Months', child: Text('3 Months')),
              DropdownMenuItem(value: '6 Months', child: Text('6 Months')),
              DropdownMenuItem(value: '12 Months', child: Text('12 Months')),
            ],
            onChanged: (value) => setState(() => _duration = value!),
          ),
          const SizedBox(height: 18),
          ElevatedButton(onPressed: _submit, child: const Text('Submit Request')),
        ],
      ),
    );
  }
}

class InsuranceScreen extends StatefulWidget {
  const InsuranceScreen({super.key});

  @override
  State<InsuranceScreen> createState() => _InsuranceScreenState();
}

class _InsuranceScreenState extends State<InsuranceScreen> {
  String _type = 'Life';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Insurance')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          DropdownButtonFormField<String>(
            value: _type,
            decoration: const InputDecoration(labelText: 'Insurance Type'),
            items: const [
              DropdownMenuItem(value: 'Life', child: Text('Life')),
              DropdownMenuItem(value: 'Health', child: Text('Health')),
              DropdownMenuItem(value: 'Asset', child: Text('Asset')),
            ],
            onChanged: (value) => setState(() => _type = value!),
          ),
          const SizedBox(height: 18),
          ElevatedButton(
            onPressed: () async {
              await FirebaseFirestore.instance.collection('insurance').add({
                'ownerUid': FirebaseAuth.instance.currentUser?.uid,
                'type': _type,
                'status': 'pending',
                'createdAt': FieldValue.serverTimestamp(),
              });
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Insurance application submitted')),
                );
              }
            },
            child: const Text('Apply'),
          ),
          const SizedBox(height: 20),
          const Text(
            'My Insurance',
            style: TextStyle(
              color: AppColors.blue,
              fontWeight: FontWeight.w800,
            ),
          ),
          const Card(child: ListTile(title: Text('No insurance available'))),
        ],
      ),
    );
  }
}
