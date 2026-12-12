import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  static const _sections = [
    (
      'Information we collect',
      'We collect your name, phone number, email address, Member ID, Ghana Card '
          'details for KYC, date of birth, gender, address, authentication '
          'information, and transaction and account activity.',
    ),
    (
      'How information is used',
      'We use information to create and secure member accounts, verify identity, '
          'process and display transactions, provide support, meet legal '
          'obligations, and prevent fraud or misuse.',
    ),
    (
      'Storage and service providers',
      'App account and financial data is stored in Firebase configured for the '
          'Europe region. Firebase provides authentication, database, and app '
          'security services. Resend may process email delivery information, '
          'and Paystack may process information needed to initiate and verify '
          'payments. These providers process information under their own '
          'privacy terms and service regions.',
    ),
    (
      'Sharing',
      'We do not sell your personal information. We share only information '
          'needed with service providers or when required to provide the '
          'service, protect members, or comply with law.',
    ),
    (
      'Retention and deletion',
      'We retain information as needed to provide services and meet legal, '
          'regulatory, accounting, and dispute-resolution obligations. You can '
          'request account deletion from Profile & Settings. Personal profile '
          'information is removed where possible; financial records may be '
          'retained when required by law or needed for accounting, audit, or '
          'dispute resolution.',
    ),
    (
      'Security',
      'We use access controls and Firebase security measures to protect '
          'information. No online service can guarantee absolute security. '
          'Keep your password and verification codes private, and contact us '
          'if you suspect unauthorized access.',
    ),
    (
      'Contact',
      'For privacy questions or requests, contact '
          'support@gvaluesitifinance.com.',
    ),
  ];

  @override
  Widget build(BuildContext context) => const _LegalDocument(
        title: 'Privacy Policy',
        subtitle: 'G-Value Siti Finance Thrift and Credit Society Limited',
        sections: _sections,
      );
}

class TermsScreen extends StatelessWidget {
  const TermsScreen({super.key});

  static const _sections = [
    (
      'Account security',
      'Provide accurate information, keep your sign-in details and verification '
          'codes confidential, and promptly report suspected unauthorized use.',
    ),
    (
      'Financial services',
      'Submitting a loan, investment, share, insurance, or hire-purchase '
          'request does not mean it has been approved. Eligibility, rates, fees, '
          'terms, and approval are subject to applicable product documents and '
          'G-Value review.',
    ),
    (
      'Payments and withdrawals',
      'Review the amount and destination before confirming a payment. Payment '
          'processing depends on the provider and network. A submitted request '
          'is not proof of settlement; transaction status is subject to '
          'verification. Withdrawals may be unavailable while a secure '
          'approval process is being established.',
    ),
    (
      'Acceptable use and availability',
      'Do not misuse the app, interfere with its security, or provide '
          'information you are not authorized to use. Access may be suspended '
          'to protect members, investigate suspected misuse, or comply with '
          'law. We cannot guarantee uninterrupted access.',
    ),
    (
      'Privacy and account deletion',
      'Our collection and use of information are described in the Privacy '
          'Policy. You may request account deletion in Profile & Settings. '
          'Records may be retained for legal, regulatory, accounting, audit, '
          'or dispute-resolution purposes.',
    ),
    (
      'Contact',
      'For support about these terms, contact support@gvaluesitifinance.com.',
    ),
  ];

  @override
  Widget build(BuildContext context) => const _LegalDocument(
        title: 'Terms of Use',
        subtitle: 'G-Value Siti Finance Thrift and Credit Society Limited',
        sections: _sections,
      );
}

class _LegalDocument extends StatelessWidget {
  const _LegalDocument({
    required this.title,
    required this.subtitle,
    required this.sections,
  });

  final String title;
  final String subtitle;
  final List<(String, String)> sections;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            subtitle,
            style: const TextStyle(
              color: AppColors.blue,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          for (final section in sections) ...[
            Text(
              section.$1,
              style: const TextStyle(
                color: AppColors.blue,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(section.$2),
            const SizedBox(height: 18),
          ],
        ],
      ),
    );
  }
}
