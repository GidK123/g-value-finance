import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/providers/auth_providers.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  bool _deletingAccount = false;

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Profile & Settings')),
        body: const Center(child: Text('Sign in to view your profile.')),
      );
    }

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Scaffold(
            appBar: AppBar(title: const Text('Profile & Settings')),
            body: const Center(child: Text('Unable to load profile details.')),
          );
        }
        if (!snapshot.hasData) {
          return Scaffold(
            appBar: AppBar(title: const Text('Profile & Settings')),
            body: const Center(child: CircularProgressIndicator()),
          );
        }
        return _buildProfile(context, user, snapshot.data!.data() ?? {});
      },
    );
  }

  Widget _buildProfile(
    BuildContext context,
    User user,
    Map<String, dynamic> profile,
  ) {
    final fullName = profile['fullName']?.toString() ?? 'Member';
    final memberId = profile['memberId']?.toString() ?? 'Pending assignment';
    final email = profile['email']?.toString() ?? 'Not provided';
    return Scaffold(
      appBar: AppBar(title: const Text('Profile & Settings')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Center(
            child: CircleAvatar(
              radius: 46,
              backgroundColor: AppColors.purple,
              child: Icon(Icons.person, color: Colors.white, size: 48),
            ),
          ),
          const SizedBox(height: 12),
          Center(
            child: Column(
              children: [
                Text(
                  fullName,
                  style: const TextStyle(
                    color: AppColors.blue,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const Text(
                  'G-Value Siti Finance Thrift and Credit Society Limited',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.grey, fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _item(
            context,
            'Member ID',
            memberId,
            trailing: memberId == 'Pending assignment' ? null : 'MEMBER',
          ),
          _item(
            context,
            'Phone',
            user.phoneNumber ?? profile['phone']?.toString() ?? 'Not provided',
            trailing: user.phoneNumber == null ? null : 'VERIFIED',
          ),
          _item(context, 'Email', email),
          const SizedBox(height: 10),
          _setting(
            context,
            Icons.lock_outline,
            'Reset Password',
            () => Navigator.pushNamed(context, AppRoutes.forgotPassword),
          ),
          _setting(
            context,
            Icons.privacy_tip_outlined,
            'Privacy Policy',
            () => Navigator.pushNamed(context, AppRoutes.privacyPolicy),
          ),
          _setting(
            context,
            Icons.description_outlined,
            'Terms of Use',
            () => Navigator.pushNamed(context, AppRoutes.terms),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () async {
              await ref.read(authServiceProvider).logout();
              if (context.mounted) {
                Navigator.pushNamedAndRemoveUntil(
                  context,
                  AppRoutes.login,
                  (_) => false,
                );
              }
            },
            icon: const Icon(Icons.logout),
            label: const Text('Logout'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _deletingAccount ? null : _confirmAccountDeletion,
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.red.shade700,
            ),
            icon: _deletingAccount
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.delete_outline),
            label: Text(
              _deletingAccount ? 'Deleting account...' : 'Delete My Account',
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmAccountDeletion() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete your account?'),
        content: const Text(
          'Your sign-in and personal profile will be deleted and your accounts '
          'closed. Some financial records may be retained when required for '
          'legal, accounting, or audit purposes. This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red.shade700,
            ),
            child: const Text('Delete account'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _deletingAccount = true);
    try {
      final authService = ref.read(authServiceProvider);
      await authService.clearRememberedLogin();
      await authService.deleteAccount();
      await authService.logout();
      if (mounted) {
        Navigator.pushNamedAndRemoveUntil(
          context,
          AppRoutes.login,
          (_) => false,
        );
      }
    } on FirebaseFunctionsException catch (error) {
      if (!mounted) return;
      final message = error.code == 'failed-precondition'
          ? 'For security, sign out and sign back in before deleting your account.'
          : 'We could not delete your account. Please contact support@gvaluesitifinance.com.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    } finally {
      if (mounted) setState(() => _deletingAccount = false);
    }
  }

  Widget _item(
    BuildContext context,
    String label,
    String value, {
    String? trailing,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style:
                        const TextStyle(color: AppColors.grey, fontSize: 12)),
                Text(value,
                    style: const TextStyle(
                        color: AppColors.blue, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
          if (trailing != null)
            Chip(
              label: Text(
                trailing,
                style: const TextStyle(fontSize: 9),
              ),
              backgroundColor: const Color(0xFFDDF4E4),
              side: BorderSide.none,
            ),
        ],
      ),
    );
  }

  Widget _setting(
    BuildContext context,
    IconData icon,
    String title,
    VoidCallback onTap,
  ) {
    return ListTile(
      tileColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      leading: Icon(icon, color: AppColors.blue),
      title: Text(title),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }
}
