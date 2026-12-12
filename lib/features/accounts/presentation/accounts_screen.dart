import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../providers/account_providers.dart';

class AccountsScreen extends ConsumerWidget {
  const AccountsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accounts = ref.watch(accountsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('My Accounts')),
      body: accounts.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => const Center(
          child: Text('Unable to load accounts'),
        ),
        data: (items) {
          if (items.isEmpty) {
            return const Center(
              child: Text('No accounts have been assigned to your membership.'),
            );
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: items.map((account) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: AccountView(
                  accountId: account.id,
                  accountNumber: account.accountNumber,
                  name: account.name,
                  type: account.type,
                  balance: account.balanceGhs,
                  status: account.status,
                  branch: account.branch,
                ),
              );
            }).toList(),
          );
        },
      ),
    );
  }
}

class AccountView extends StatelessWidget {
  const AccountView({
    super.key,
    required this.accountId,
    required this.accountNumber,
    required this.name,
    required this.type,
    required this.balance,
    required this.status,
    required this.branch,
  });

  final String accountId;
  final String accountNumber;
  final String name;
  final String type;
  final String balance;
  final String status;
  final String branch;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => Navigator.pushNamed(
        context,
        AppRoutes.accountDetails,
        arguments: {
          'accountId': accountId,
          'accountNumber': accountNumber,
          'name': name,
          'type': type,
          'balance': balance,
          'status': status,
          'branch': branch,
        },
      ),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 10,
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppColors.blue.withOpacity(0.09),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.account_balance_wallet_outlined,
                color: AppColors.blue,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: const TextStyle(
                      color: AppColors.blue,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    '$type  •  $accountNumber',
                    style: const TextStyle(
                      color: AppColors.grey,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              balance,
              style: const TextStyle(
                color: AppColors.blue,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
