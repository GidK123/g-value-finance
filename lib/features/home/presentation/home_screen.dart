import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../accounts/providers/account_providers.dart';
import '../../accounts/presentation/accounts_screen.dart';
import '../providers/dashboard_providers.dart';
import '../../profile/presentation/profile_screen.dart';
import '../../transactions/presentation/transactions_screen.dart';
import '../../finance/presentation/finance_menu_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _index = 0;
  bool _balanceVisible = true;

  @override
  Widget build(BuildContext context) {
    final pages = [
      _Dashboard(
        balanceVisible: _balanceVisible,
        onBalanceToggle: () =>
            setState(() => _balanceVisible = !_balanceVisible),
      ),
      const _FinanceDashboard(),
      const AccountsScreen(),
      const TransactionsScreen(),
      const ProfileScreen(),
    ];
    return Scaffold(
      body: pages[_index],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        indicatorColor: AppColors.orange.withOpacity(0.15),
        onDestinationSelected: (value) => setState(() => _index = value),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Home'),
          NavigationDestination(
              icon: Icon(Icons.account_balance_wallet_outlined),
              label: 'Finance'),
          NavigationDestination(
              icon: Icon(Icons.account_tree_outlined), label: 'Accounts'),
          NavigationDestination(
              icon: Icon(Icons.receipt_long_outlined),
              label: 'Transactions'),
          NavigationDestination(
              icon: Icon(Icons.person_outline), label: 'Profile'),
        ],
      ),
    );
  }
}

class _Dashboard extends ConsumerWidget {
  const _Dashboard({
    required this.balanceVisible,
    required this.onBalanceToggle,
  });

  final bool balanceVisible;
  final VoidCallback onBalanceToggle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(memberProfileProvider);
    final memberName = profile.when(
      data: (data) => data?['fullName']?.toString() ?? 'Member',
      loading: () => 'Loading profile',
      error: (_, __) => 'Member',
    );
    final accountCard = ref.watch(accountsProvider).when(
          data: (items) => items.isEmpty
              ? _accountSummary(
                  context,
                  name: 'Member Account',
                  accountNumber: 'No account assigned',
                  balance: 'Balance unavailable',
                  hasAccount: false,
                )
              : _accountSummary(
                  context,
                  name: items.first.name,
                  accountNumber: items.first.accountNumber,
                  balance: balanceVisible
                      ? items.first.balanceGhs
                      : 'GH₵ •••••',
                  hasAccount: true,
                ),
          loading: () => _accountSummary(
            context,
            name: 'Member Account',
            accountNumber: 'Loading account details',
            balance: 'Loading balance',
            hasAccount: false,
          ),
          error: (_, __) => _accountSummary(
            context,
            name: 'Member Account',
            accountNumber: 'Account details unavailable',
            balance: 'Balance unavailable',
            hasAccount: false,
          ),
        );
    final scoreCards = ref.watch(memberScoresProvider).when(
          data: (data) {
            if (data == null) {
              return const <Widget>[
                Text('Scores appear after eligible account activity.'),
              ];
            }
            final affordability = data['affordabilityScore'];
            final credit = data['creditScore'];
            return <Widget>[
              if (affordability is num)
                _ScoreCard(
                  title: 'Affordability Score',
                  score: '${affordability.toInt()} / 100',
                  label: 'Member score',
                  color: AppColors.green,
                  progress: (affordability / 100).clamp(0, 1).toDouble(),
                ),
              if (credit is num)
                _ScoreCard(
                  title: 'Credit Score',
                  score: '${credit.toInt()} / 600',
                  label: 'Member score',
                  color: AppColors.orange,
                  progress: (credit / 600).clamp(0, 1).toDouble(),
                ),
              if (affordability is! num && credit is! num)
                const Text('Scores appear after eligible account activity.'),
            ];
          },
          loading: () => const <Widget>[
            Center(child: CircularProgressIndicator()),
          ],
          error: (_, __) => const <Widget>[
            Text('Unable to load member scores.'),
          ],
        );
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Welcome,',
                      style: TextStyle(color: AppColors.grey),
                    ),
                    Text(
                      memberName,
                      style: TextStyle(
                        color: AppColors.blue,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              const CircleAvatar(
                backgroundColor: AppColors.purple,
                child: Icon(Icons.person, color: Colors.white),
              ),
            ],
          ),
          const SizedBox(height: 14),
          accountCard,
          const SizedBox(height: 14),
          ...scoreCards,
          const SizedBox(height: 14),
          const Text(
            'Quick Actions',
            style: TextStyle(
              color: AppColors.blue,
              fontWeight: FontWeight.w800,
              fontSize: 17,
            ),
          ),
          const SizedBox(height: 8),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 3,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 1.05,
            children: [
              _QuickAction(Icons.add_circle_outline, 'Deposit',
                  route: AppRoutes.deposit),
              _QuickAction(Icons.remove_circle_outline, 'Withdraw',
                  route: AppRoutes.withdraw),
              _QuickAction(Icons.phone_android_outlined, 'Airtime & Data',
                  route: AppRoutes.airtime),
              _QuickAction(Icons.request_page_outlined, 'Loans',
                  route: AppRoutes.loans),
              _QuickAction(Icons.savings_outlined, 'Investments',
                  route: AppRoutes.investments),
              _QuickAction(Icons.pie_chart_outline, 'Shares',
                  route: AppRoutes.shares),
              _QuickAction(Icons.bolt_outlined, 'ECG Credit',
                  route: AppRoutes.ecg),
              _QuickAction(Icons.health_and_safety_outlined, 'Insurance',
                  route: AppRoutes.insurance),
              _QuickAction(Icons.shopping_bag_outlined, 'Hire Purchase',
                  route: AppRoutes.hirePurchase),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF3E0),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Row(
              children: [
                Icon(Icons.trending_up, color: AppColors.orange, size: 38),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Member Financial Services',
                        style: TextStyle(
                          color: AppColors.blue,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        'Explore savings and investment options with G-Value Siti Finance.',
                        style: TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _accountSummary(
    BuildContext context, {
    required String name,
    required String accountNumber,
    required String balance,
    required bool hasAccount,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.blue, Color(0xFF173D82)],
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(name, style: const TextStyle(color: Colors.white70)),
          Text(
            accountNumber,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  balance,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (hasAccount)
                IconButton(
                  onPressed: onBalanceToggle,
                  icon: Icon(
                    balanceVisible
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    color: Colors.white,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _BalanceButton(
                  icon: Icons.add,
                  label: 'Deposit',
                  onTap: () =>
                      Navigator.pushNamed(context, AppRoutes.deposit),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _BalanceButton(
                  icon: Icons.remove,
                  label: 'Withdraw',
                  onTap: () =>
                      Navigator.pushNamed(context, AppRoutes.withdraw),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _BalanceButton(
                  icon: Icons.phone_android,
                  label: 'Airtime',
                  onTap: () =>
                      Navigator.pushNamed(context, AppRoutes.airtime),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BalanceButton extends StatelessWidget {
  const _BalanceButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            children: [
              Icon(icon, color: AppColors.blue, size: 20),
              const SizedBox(height: 2),
              Text(
                label,
                style: const TextStyle(
                  color: AppColors.blue,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScoreCard extends StatelessWidget {
  const _ScoreCard({
    required this.title,
    required this.score,
    required this.label,
    required this.color,
    required this.progress,
  });

  final String title;
  final String score;
  final String label;
  final Color color;
  final double progress;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 12,
          ),
        ],
      ),
      child: Row(
        children: [
          SizedBox(
            width: 74,
            height: 74,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CircularProgressIndicator(
                  value: progress,
                  strokeWidth: 8,
                  backgroundColor: Colors.grey.shade200,
                  valueColor: AlwaysStoppedAnimation(color),
                ),
                Text(
                  score,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.blue,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.blue,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  label,
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right),
        ],
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction(this.icon, this.label, {required this.route});
  final IconData icon;
  final String label;
  final String route;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: () => Navigator.pushNamed(context, route),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 8,
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: AppColors.blue),
              const SizedBox(height: 5),
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.blue,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FinanceDashboard extends StatelessWidget {
  const _FinanceDashboard();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Finance')),
      body: const FinanceMenuScreen(),
    );
  }
}
