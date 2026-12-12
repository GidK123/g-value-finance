import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../auth/user_roles.dart';
import '../../features/admin/presentation/admin_dashboard_screen.dart';
import '../../features/auth/presentation/login_screen.dart';
import 'app_routes.dart';

class AdminRouteGuard extends StatefulWidget {
  const AdminRouteGuard({super.key});

  @override
  State<AdminRouteGuard> createState() => _AdminRouteGuardState();
}

class _AdminRouteGuardState extends State<AdminRouteGuard> {
  bool _memberRedirectScheduled = false;
  String? _profileUid;
  Future<DocumentSnapshot<Map<String, dynamic>>>? _profileFuture;

  void _redirectMemberToHome() {
    if (_memberRedirectScheduled) return;
    _memberRedirectScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Navigator.of(context).pushNamedAndRemoveUntil(
        AppRoutes.home,
        (_) => false,
      );
    });
  }

  Future<DocumentSnapshot<Map<String, dynamic>>> _loadProfile(User user) {
    if (_profileUid != user.uid || _profileFuture == null) {
      _profileUid = user.uid;
      _profileFuture =
          FirebaseFirestore.instance.collection('users').doc(user.uid).get();
    }
    return _profileFuture!;
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Scaffold(
            body: Center(
              child: Text('Could not check sign-in status: ${snapshot.error}'),
            ),
          );
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final user = snapshot.data;
        if (user == null) {
          return const LoginScreen(adminMode: true);
        }
        return FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          future: _loadProfile(user),
          builder: (context, profileSnapshot) {
            if (profileSnapshot.hasError) {
              return Scaffold(
                body: Center(
                  child: Text(
                    'Could not verify administrator access: '
                    '${profileSnapshot.error}',
                  ),
                ),
              );
            }
            if (!profileSnapshot.hasData) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }
            final destination = userDashboardDestination(
              profileSnapshot.data?.data()?['role'],
            );
            if (destination == UserDashboardDestination.member) {
              _redirectMemberToHome();
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }
            if (destination == UserDashboardDestination.admin) {
              return const AdminDashboardScreen();
            }
            return const Scaffold(
              body: Center(
                child: Text('This account does not have an authorized role.'),
              ),
            );
          },
        );
      },
    );
  }
}
