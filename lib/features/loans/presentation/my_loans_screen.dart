import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_theme.dart';

class MyLoansScreen extends StatelessWidget {
  const MyLoansScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      return const Scaffold(
        body: Center(child: Text('Sign in to view loans.')),
      );
    }
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('My Loans')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('loans')
            .where('ownerUid', isEqualTo: uid)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
                child: Text('Could not load loans: ${snapshot.error}'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final loans = snapshot.data!.docs;
          if (loans.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('No loans available'),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () =>
                        Navigator.pushNamed(context, AppRoutes.loanApply),
                    child: const Text('Apply'),
                  ),
                ],
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: loans.length,
            itemBuilder: (_, index) {
              final loan = loans[index];
              final data = loan.data();
              final status = data['status']?.toString() ?? 'pending';
              final amountPesewas = (data['principalPesewas'] is num
                      ? data['principalPesewas'] as num
                      : 0) /
                  100;
              return Card(
                child: ListTile(
                  title: Text(
                    'Loan #${loan.id.length > 8 ? loan.id.substring(0, 8).toUpperCase() : loan.id.toUpperCase()}',
                    style: const TextStyle(
                      color: AppColors.navy,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  subtitle: Text(
                    '${data['product'] ?? 'Loan'}\n'
                    'GHS ${amountPesewas.toStringAsFixed(2)}',
                  ),
                  isThreeLine: true,
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: status == 'approved' || status == 'active'
                          ? const Color(0xFFE6F4EA)
                          : status == 'rejected'
                              ? const Color(0xFFFFEBEE)
                              : const Color(0xFFFFF3E0),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      status.toUpperCase(),
                      style: TextStyle(
                        color: status == 'approved' || status == 'active'
                            ? AppColors.green
                            : status == 'rejected'
                                ? AppColors.red
                                : AppColors.orange,
                        fontWeight: FontWeight.w800,
                        fontSize: 11,
                      ),
                    ),
                  ),
                  onTap: () => _showDetails(context, data, loan.id, uid),
                ),
              );
            },
          );
        },
      ),
    );
  }

  void _showDetails(
    BuildContext context,
    Map<String, dynamic> data,
    String loanId,
    String uid,
  ) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              data['product']?.toString() ?? 'Loan Details',
              style: const TextStyle(
                color: AppColors.navy,
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 12),
            LinearProgressIndicator(
              value: data['status'] == 'active' ? .5 : .2,
              color: AppColors.navy,
              backgroundColor: const Color(0xFFE8EEFF),
            ),
            const SizedBox(height: 12),
            Text('Purpose: ${data['purpose'] ?? 'Not specified'}'),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () =>
                  Navigator.pushNamed(context, AppRoutes.loanPayment),
              child: const Text('Pay Now'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => _openWithdrawal(context, loanId, uid),
              child: const Text('Request Withdrawal'),
            ),
          ],
        ),
      ),
    );
  }

  void _openWithdrawal(
    BuildContext context,
    String loanId,
    String uid,
  ) {
    final amount = TextEditingController();
    final destination = TextEditingController();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: MediaQuery.viewInsetsOf(sheetContext).bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Request Loan Withdrawal',
              style: TextStyle(
                color: AppColors.navy,
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Withdrawal requests are reviewed by admin.',
              style: TextStyle(color: AppColors.grey),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: amount,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Amount',
                prefixText: 'GHS ',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: destination,
              decoration: const InputDecoration(
                labelText: 'Account / Mobile Money',
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () async {
                final value = num.tryParse(amount.text) ?? 0;
                if (value <= 0 || destination.text.trim().isEmpty) return;
                await FirebaseFirestore.instance
                    .collection('loanWithdrawals')
                    .add({
                  'ownerUid': uid,
                  'loanId': loanId,
                  'amount': value,
                  'amountPesewas': (value * 100).round(),
                  'destination': destination.text.trim(),
                  'status': 'Pending',
                  'createdAt': FieldValue.serverTimestamp(),
                });
                if (sheetContext.mounted) Navigator.pop(sheetContext);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content:
                          Text('Withdrawal request submitted for admin review'),
                    ),
                  );
                }
              },
              child: const Text('Submit Request'),
            ),
          ],
        ),
      ),
    );
  }
}
