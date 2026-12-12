import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/routing/app_routes.dart';

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final faqs = [
      (
        'How do I deposit?',
        'Use Deposit and follow the Paystack Mobile Money prompt.'
      ),
      (
        'Are withdrawals available?',
        'Withdrawals are temporarily unavailable while a secure approval process is established.'
      ),
      (
        'How do I apply for a loan?',
        'Open Finance, select Loans, then Apply for Loan.'
      ),
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('Help & Support')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'FAQ',
            style: TextStyle(
              color: AppColors.blue,
              fontWeight: FontWeight.w800,
              fontSize: 18,
            ),
          ),
          for (final faq in faqs)
            Card(
              child: ExpansionTile(
                title: Text(faq.$1),
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(faq.$2),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 12),
          const Text(
            'Terms & Privacy Policy',
            style: TextStyle(
              color: AppColors.blue,
              fontWeight: FontWeight.w800,
            ),
          ),
          Card(
            child: Column(
              children: [
                ListTile(
                  title: const Text('Privacy Policy'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.pushNamed(
                    context,
                    AppRoutes.privacyPolicy,
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  title: const Text('Terms of Use'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.pushNamed(context, AppRoutes.terms),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class UssdScreen extends StatelessWidget {
  const UssdScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('USSD Services')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.dialpad, size: 64, color: AppColors.orange),
            const SizedBox(height: 16),
            const Text(
              'Dial *713*2566#',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.blue,
                fontSize: 26,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Shares, Loans, Payments and Investments without internet',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 18),
            ElevatedButton.icon(
              onPressed: () async {
                await Clipboard.setData(
                  const ClipboardData(text: '***'),
                );
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('USSD code copied')),
                  );
                }
              },
              icon: const Icon(Icons.copy),
              label: const Text('Copy USSD Code'),
            ),
          ],
        ),
      ),
    );
  }
}

class ContactScreen extends StatelessWidget {
  const ContactScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Contact & Branches')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: const [
          Card(
            child: ListTile(
              leading: Icon(Icons.location_on_outlined, color: AppColors.blue),
              title: Text('Accra Branch'),
              subtitle: Text('Accra, Ghana'),
            ),
          ),
          Card(
            child: ListTile(
              leading: Icon(Icons.location_on_outlined, color: AppColors.blue),
              title: Text('Adenta Office'),
              subtitle: Text('Adenta, Ghana'),
            ),
          ),
          Card(
            child: ListTile(
              leading: Icon(Icons.phone_outlined, color: AppColors.blue),
              title: Text('+233 53 052 0042'),
              subtitle: Text('+233 50 041 7522'),
            ),
          ),
          Card(
            child: ListTile(
              leading: Icon(Icons.email_outlined, color: AppColors.blue),
              title: Text('support@gvaluesitifinance.com'),
            ),
          ),
          Card(
            child: ListTile(
              leading: Icon(Icons.schedule_outlined, color: AppColors.blue),
              title: Text('Mon-Sat 8:00 AM - 5:00 PM'),
            ),
          ),
        ],
      ),
    );
  }
}
