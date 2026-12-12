import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_theme.dart';

class MoveMoneyScreen extends StatefulWidget {
  const MoveMoneyScreen({super.key});

  @override
  State<MoveMoneyScreen> createState() => _MoveMoneyScreenState();
}

class _MoveMoneyScreenState extends State<MoveMoneyScreen> {
  String _category = 'Pay Bills';

  @override
  Widget build(BuildContext context) {
    final actions = <(String, IconData, String)>[
      ('Request Money', Icons.call_received, AppRoutes.ecg),
      ('Pay Bill', Icons.receipt_long, AppRoutes.ecg),
      ('Send Money', Icons.send, AppRoutes.withdraw),
      ('Transfer Money', Icons.swap_horiz, AppRoutes.withdraw),
      ('Buy Airtime', Icons.phone_android, AppRoutes.airtime),
      ('Deposit', Icons.add, AppRoutes.deposit),
      ('Withdraw', Icons.remove, AppRoutes.withdraw),
    ];
    final billers = [
      'MTN Momo',
      'Telecel Cash',
      'AirtelTigo Money',
      'ECG',
      'Ghana Water',
      'DStv',
      'GOtv',
      'Startimes',
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Move Money')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                'Pay Bills',
                'Airtime/Data',
                'Transfers',
                'Loans',
                'Investments'
              ]
                  .map(
                    (category) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(category),
                        selected: _category == category,
                        selectedColor: AppColors.navy,
                        labelStyle: TextStyle(
                          color: _category == category
                              ? Colors.white
                              : AppColors.navy,
                          fontWeight: FontWeight.w700,
                        ),
                        onSelected: (_) => setState(() => _category = category),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
          const SizedBox(height: 14),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: actions.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.7,
            ),
            itemBuilder: (_, index) {
              final action = actions[index];
              return _ActionCard(
                label: action.$1,
                icon: action.$2,
                onTap: () => Navigator.pushNamed(context, action.$3),
              );
            },
          ),
          const SizedBox(height: 18),
          const Text(
            'Bank Accounts',
            style: TextStyle(
              color: AppColors.navy,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          for (final account in const [
            ('Daily Savings', 'GHS 0.00'),
            ('Fixed deposit savings', 'GHS 0.00'),
            ('Regular savings', 'GHS 0.00'),
            ('My Loans', 'GHS 0.00'),
            ('My Investments', 'GHS 0.00'),
          ])
            Card(
              child: ListTile(
                title: Text(account.$1),
                trailing: Text(
                  account.$2,
                  style: const TextStyle(
                    color: AppColors.navy,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                onTap: () {
                  if (account.$1 == 'My Loans') {
                    Navigator.pushNamed(context, AppRoutes.myLoans);
                  } else if (account.$1 == 'My Investments') {
                    Navigator.pushNamed(context, AppRoutes.myInvestments);
                  }
                },
              ),
            ),
          const SizedBox(height: 12),
          const Text(
            'Pay Bills',
            style: TextStyle(
              color: AppColors.navy,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          for (final biller in billers)
            Card(
              child: ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFE8EEFF),
                  child: Icon(Icons.receipt_long, color: AppColors.navy),
                ),
                title: Text(biller),
                trailing: IconButton(
                  icon: const Icon(Icons.arrow_forward, color: AppColors.red),
                  onPressed: () => _openBiller(context, biller),
                ),
                onTap: () => _openBiller(context, biller),
              ),
            ),
        ],
      ),
    );
  }

  void _openBiller(BuildContext context, String biller) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _BillForm(biller: biller),
    );
  }
}

class _ActionCard extends StatelessWidget {
  const _ActionCard({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.navy),
                ),
                child: Icon(icon, color: AppColors.red),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    color: AppColors.navy,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BillForm extends StatefulWidget {
  const _BillForm({required this.biller});
  final String biller;

  @override
  State<_BillForm> createState() => _BillFormState();
}

class _BillFormState extends State<_BillForm> {
  final _account = TextEditingController();
  final _amount = TextEditingController();

  @override
  void dispose() {
    _account.dispose();
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.viewInsetsOf(context).bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Pay ${widget.biller}',
            style: const TextStyle(
              color: AppColors.navy,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Biller integration coming soon - your request will be saved '
            'for admin follow-up',
            style: TextStyle(color: AppColors.grey),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _account,
            decoration: const InputDecoration(
              labelText: 'Account / Meter Number',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _amount,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Amount',
              prefixText: 'GHS ',
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () async {
              final amount = num.tryParse(_amount.text) ?? 0;
              if (_account.text.trim().isEmpty || amount <= 0) return;
              await FirebaseFirestore.instance
                  .collection('billPaymentRequests')
                  .add({
                'ownerUid': FirebaseAuth.instance.currentUser?.uid,
                'biller': widget.biller,
                'accountOrMeter': _account.text.trim(),
                'amount': amount,
                'amountPesewas': (amount * 100).round(),
                'status': 'Pending',
                'createdAt': FieldValue.serverTimestamp(),
              });
              if (!mounted) return;
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'Bill payment request saved for admin follow-up.',
                  ),
                ),
              );
            },
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
  }
}
