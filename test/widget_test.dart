import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:g_value_siti_finance/features/accounts/data/account_model.dart';
import 'package:g_value_siti_finance/features/accounts/presentation/accounts_screen.dart';
import 'package:g_value_siti_finance/features/accounts/providers/account_providers.dart';

void main() {
  testWidgets('displays account details from the account model',
      (tester) async {
    const account = AccountModel(
      accountNumber: '302100115037',
      name: 'Daily Savings',
      type: 'Savings',
      balancePesewas: 9000,
      status: 'Active',
      branch: 'Accra',
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          accountsProvider.overrideWith(
            (ref) => Stream.value([account]),
          ),
        ],
        child: const MaterialApp(home: AccountsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Daily Savings'), findsOneWidget);
    expect(find.textContaining('302100115037'), findsOneWidget);
    expect(find.text('GH₵ 90.00'), findsOneWidget);
  });
}
