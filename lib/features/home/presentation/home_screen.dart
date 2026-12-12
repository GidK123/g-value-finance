import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../providers/dashboard_providers.dart';
import '../../profile/presentation/profile_screen.dart';
import '../../finance/presentation/finance_menu_screen.dart';
import '../../payments/presentation/move_money_screen.dart';
import '../../services/presentation/help_support_screens.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _index = 0;
  bool _balanceVisible = true;

  void _openMenu() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        final items = <(String, IconData, String)>[
          ('Accounts', Icons.account_balance_wallet, AppRoutes.accounts),
          ('Transactions', Icons.receipt_long, AppRoutes.transactions),
          ('Loans', Icons.request_page, AppRoutes.loans),
          ('Investments', Icons.savings, AppRoutes.investments),
          ('Profile', Icons.person, AppRoutes.profile),
          ('Settings', Icons.settings, AppRoutes.profile),
          ('Help', Icons.help, AppRoutes.help),
        ];
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: GridView.builder(
              shrinkWrap: true,
              itemCount: items.length + 1,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
              ),
              itemBuilder: (_, index) {
                if (index == items.length) {
                  return _MenuTile(
                    label: 'Logout',
                    icon: Icons.power_settings_new,
                    onTap: () async {
                      Navigator.pop(sheetContext);
                      await FirebaseAuth.instance.signOut();
                      if (!mounted) return;
                      Navigator.pushNamedAndRemoveUntil(
                        context,
                        AppRoutes.login,
                        (_) => false,
                      );
                    },
                  );
                }
                final item = items[index];
                return _MenuTile(
                  label: item.$1,
                  icon: item.$2,
                  onTap: () {
                    Navigator.pop(sheetContext);
                    Navigator.pushNamed(context, item.$3);
                  },
                );
              },
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _Dashboard(
        balanceVisible: _balanceVisible,
        onBalanceToggle: () =>
            setState(() => _balanceVisible = !_balanceVisible),
      ),
      const MoveMoneyScreen(),
      const _FinanceDashboard(),
      const HelpScreen(),
      const ProfileScreen(),
    ];
    return Scaffold(
      body: pages[_index],
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.navy,
        foregroundColor: Colors.white,
        onPressed: _openMenu,
        child: const Icon(Icons.grid_view_rounded),
      ),
      bottomNavigationBar: BottomAppBar(
        color: Colors.white,
        shape: const CircularNotchedRectangle(),
        notchMargin: 8,
        child: SizedBox(
          height: 58,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _NavItem(
                icon: Icons.home_outlined,
                label: 'Home',
                active: _index == 0,
                onTap: () => setState(() => _index = 0),
              ),
              _NavItem(
                icon: Icons.swap_horiz,
                label: 'Move Money',
                active: _index == 1,
                onTap: () => setState(() => _index = 1),
              ),
              const SizedBox(width: 48),
              _NavItem(
                icon: Icons.savings_outlined,
                label: 'Finance',
                active: _index == 2,
                onTap: () => setState(() => _index = 2),
              ),
              _NavItem(
                icon: Icons.help_outline,
                label: 'Help',
                active: _index == 3,
                onTap: () => setState(() => _index = 3),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        width: 68,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: active ? AppColors.navy : AppColors.grey,
            ),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: active ? AppColors.navy : AppColors.grey,
                fontSize: 10,
                fontWeight: active ? FontWeight.w800 : FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({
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
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.navy),
              ),
              child: Icon(
                icon,
                color: label == 'Logout' ? AppColors.red : AppColors.navy,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: const TextStyle(
                color: AppColors.navy,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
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
    final profileData = profile.value;
    final memberName = profileData?['fullName']?.toString() ?? 'Member';
    final memberId =
        profileData?['memberId']?.toString() ?? 'Pending assignment';
    final accountCard = _MemberCard(
      name: memberName,
      memberId: memberId,
    );
    final scores = ref.watch(memberScoresProvider).value;
    final credit = scores?['creditScore'] is num
        ? (scores!['creditScore'] as num).toInt()
        : 51;
    final affordability = scores?['affordabilityScore'] is num
        ? (scores!['affordabilityScore'] as num).toInt()
        : 82;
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
              IconButton(
                tooltip: 'Logout',
                onPressed: () async {
                  await FirebaseAuth.instance.signOut();
                  if (!context.mounted) return;
                  Navigator.pushNamedAndRemoveUntil(
                    context,
                    AppRoutes.login,
                    (_) => false,
                  );
                },
                icon: const Icon(
                  Icons.power_settings_new,
                  color: AppColors.navy,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          accountCard,
          const SizedBox(height: 14),
          const Text(
            'Financial Overview',
            style: TextStyle(
              color: AppColors.navy,
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _GaugeCard(
                  title: 'Credit Score',
                  value: credit,
                  max: 100,
                  label: 'Building',
                  background: const Color(0xFFFFF3E0),
                  gaugeColor: AppColors.orange,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _GaugeCard(
                  title: 'Affordability',
                  value: affordability,
                  max: 100,
                  label: 'Excellent',
                  background: const Color(0xFFE6F4EA),
                  gaugeColor: AppColors.green,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _RecentTransactionsCard(
            transactions:
                ref.watch(memberTransactionsProvider).value ?? const [],
          ),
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
              _QuickAction(Icons.swap_horiz, 'Transfer',
                  route: AppRoutes.withdraw),
              _QuickAction(Icons.send, 'Send Money', route: AppRoutes.withdraw),
              _QuickAction(Icons.add_circle_outline, 'Deposit',
                  route: AppRoutes.deposit),
              _QuickAction(Icons.remove_circle_outline, 'Withdraw',
                  route: AppRoutes.withdraw),
              _QuickAction(Icons.receipt_long, 'Pay Bills',
                  route: AppRoutes.ecg),
              _QuickAction(Icons.phone_android_outlined, 'Airtime/Data',
                  route: AppRoutes.airtime),
              _QuickAction(Icons.request_page_outlined, 'Loans',
                  route: AppRoutes.loans),
              _QuickAction(Icons.savings_outlined, 'Investments',
                  route: AppRoutes.investments),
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
}

class _MemberCard extends StatelessWidget {
  const _MemberCard({required this.name, required this.memberId});

  final String name;
  final String memberId;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 210,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0E0A9A), Color(0xFF1A1AB0)],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0E0A9A).withValues(alpha: .22),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const Text(
                'Authorised member',
                style: TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 18),
              const Text(
                'Account type  Daily Savings',
                style: TextStyle(color: Colors.white),
              ),
              Text(
                'Member ID  $memberId',
                style: const TextStyle(color: Colors.white),
              ),
              const SizedBox(height: 8),
              const Row(
                children: [
                  Text(
                    'Expires 12/30',
                    style: TextStyle(color: Colors.white),
                  ),
                  SizedBox(width: 18),
                  Text(
                    'Currency GHC',
                    style: TextStyle(color: Colors.white),
                  ),
                ],
              ),
              const Spacer(),
              const SizedBox(
                width: 260,
                child: Text(
                  'Issued by Micro Point Cooperative. '
                  'If found, please return to nearest branch.',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 10,
                  ),
                ),
              ),
            ],
          ),
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.account_balance,
                color: Color(0xFF0E0A9A),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GaugeCard extends StatelessWidget {
  const _GaugeCard({
    required this.title,
    required this.value,
    required this.max,
    required this.label,
    required this.background,
    required this.gaugeColor,
  });

  final String title;
  final int value;
  final int max;
  final String label;
  final Color background;
  final Color gaugeColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 150,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Text(
            title,
            style: const TextStyle(
              color: AppColors.navy,
              fontWeight: FontWeight.w800,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 6),
          SizedBox(
            width: 80,
            height: 80,
            child: CustomPaint(
              painter: _GaugePainter(
                progress: (value / max).clamp(0, 1).toDouble(),
                color: gaugeColor,
              ),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '$value',
                      style: const TextStyle(
                        color: AppColors.navy,
                        fontWeight: FontWeight.w900,
                        fontSize: 18,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Text(
            label,
            style: TextStyle(
              color: gaugeColor,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _GaugePainter extends CustomPainter {
  _GaugePainter({required this.progress, required this.color});

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 7;
    final backgroundPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round;
    final foregroundPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, radius, backgroundPaint);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      foregroundPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _GaugePainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.color != color;
  }
}

class _RecentTransactionsCard extends StatelessWidget {
  const _RecentTransactionsCard({required this.transactions});

  final List<Map<String, dynamic>> transactions;

  @override
  Widget build(BuildContext context) {
    final recent = transactions.take(2).toList();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFE8EEFF),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Recent 2 Transactions',
            style: TextStyle(
              color: AppColors.navy,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          if (recent.isEmpty) ...[
            const Text('No recent transactions'),
            const Text('Your latest activity will appear here'),
          ] else
            for (final transaction in recent)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  transaction['action']?.toString() ??
                      transaction['status']?.toString() ??
                      'Transaction',
                  style: const TextStyle(color: AppColors.navy),
                ),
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
