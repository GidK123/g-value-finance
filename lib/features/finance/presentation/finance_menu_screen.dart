import 'package:flutter/material.dart';

import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_theme.dart';

class FinanceMenuScreen extends StatelessWidget {
  const FinanceMenuScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: _FinanceMenuContent());
}

class _FinanceMenuContent extends StatelessWidget {
  const _FinanceMenuContent();

  @override
  Widget build(BuildContext context) {
    final groups = [
      (
        'Loans',
        [
          ('Apply for Loan', Icons.request_page_outlined, AppRoutes.loanApply),
          ('My Loans', Icons.description_outlined, AppRoutes.myLoans),
          (
            'Loan Calculator',
            Icons.calculate_outlined,
            AppRoutes.loanCalculator
          ),
          ('Loan Payment', Icons.payments_outlined, AppRoutes.loanPayment),
        ]
      ),
      (
        'Investments',
        [
          (
            'Apply for Investment',
            Icons.savings_outlined,
            AppRoutes.investmentApply
          ),
          (
            'My Investments',
            Icons.account_balance_outlined,
            AppRoutes.myInvestments
          ),
          (
            'Investment Calculator',
            Icons.calculate_outlined,
            AppRoutes.investmentCalculator
          ),
        ]
      ),
    ];
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.navy, AppColors.navyGradientEnd],
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            children: [
              const Text(
                'Total Balance',
                style: TextStyle(color: Colors.white70),
              ),
              const Text(
                'GHS 0.00',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: const [
                  Expanded(
                    child: _FinanceTotal(
                      label: 'Income',
                      amount: 'GHS 0.00',
                    ),
                  ),
                  Expanded(
                    child: _FinanceTotal(
                      label: 'Expenses',
                      amount: 'GHS 0.00',
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        for (final group in groups) ...[
          Text(
            group.$1,
            style: const TextStyle(
              color: AppColors.blue,
              fontWeight: FontWeight.w800,
              fontSize: 18,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final item in group.$2)
                SizedBox(
                  width: (MediaQuery.sizeOf(context).width - 40) / 2,
                  child: Card(
                    child: InkWell(
                      onTap: () => Navigator.pushNamed(context, item.$3),
                      borderRadius: BorderRadius.circular(16),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          children: [
                            Icon(item.$2, color: AppColors.blue, size: 30),
                            const SizedBox(height: 8),
                            Text(
                              item.$1,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: AppColors.blue,
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}

class _FinanceTotal extends StatelessWidget {
  const _FinanceTotal({required this.label, required this.amount});

  final String label;
  final String amount;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 12),
        ),
        Text(
          amount,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}
