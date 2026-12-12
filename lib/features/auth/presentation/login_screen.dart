import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/user_roles.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_logo.dart';
import '../data/login_identifier.dart';
import '../data/auth_service.dart';
import '../providers/auth_providers.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key, this.adminMode = false});

  final bool adminMode;

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _identifierController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  Timer? _adminRevealTimer;
  Timer? _identifierCheckTimer;
  bool _rememberMe = true;
  bool _obscurePassword = true;
  bool _loading = false;
  bool _showBiometrics = false;
  bool _settingPassword = false;
  late bool _showAdminLogin;

  @override
  void initState() {
    super.initState();
    _showAdminLogin = widget.adminMode;
    _loadSavedLogin();
    _identifierController.addListener(_schedulePasswordSetupCheck);
  }

  Future<void> _loadSavedLogin() async {
    final auth = ref.read(authServiceProvider);
    final identifier = await auth.getRememberedIdentifier();
    final saved = await auth.hasSavedLogin();
    if (!mounted) return;
    setState(() {
      _identifierController.text = identifier ?? '';
      _showBiometrics = saved;
    });
  }

  @override
  void dispose() {
    _adminRevealTimer?.cancel();
    _identifierCheckTimer?.cancel();
    _identifierController.removeListener(_schedulePasswordSetupCheck);
    _identifierController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  String? _validateIdentifier(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Enter your Member ID or phone number';
    if (isValidLoginIdentifier(text)) {
      return null;
    }
    return 'Enter a valid Ghana phone number or Member ID';
  }

  String? _validateEmail(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty || !email.contains('@')) {
      return 'Enter a valid administrator email.';
    }
    return null;
  }

  void _startAdminReveal(TapDownDetails _) {
    if (_showAdminLogin) return;
    _adminRevealTimer?.cancel();
    _adminRevealTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) setState(() => _showAdminLogin = true);
    });
  }

  void _cancelAdminReveal() {
    _adminRevealTimer?.cancel();
    _adminRevealTimer = null;
  }

  void _schedulePasswordSetupCheck() {
    if (_showAdminLogin || _settingPassword) return;
    _identifierCheckTimer?.cancel();
    final identifier = _identifierController.text.trim();
    if (!isValidLoginIdentifier(identifier)) return;
    _identifierCheckTimer = Timer(const Duration(milliseconds: 700), () {
      _checkPasswordSetup(identifier);
    });
  }

  Future<void> _checkPasswordSetup(String identifier) async {
    if (!mounted || _showAdminLogin || _settingPassword) return;
    setState(() => _loading = true);
    try {
      final customToken =
          await ref.read(authServiceProvider).checkPasswordSetup(identifier);
      if (!mounted || _settingPassword) return;
      if (customToken != null) {
        await FirebaseAuth.instance.signInWithCustomToken(customToken);
        if (!mounted) return;
        setState(() {
          _settingPassword = true;
          _passwordController.clear();
          _confirmPasswordController.clear();
        });
      }
    } on AuthBackendException catch (error) {
      if (mounted && error.code == 'unauthenticated') {
        setState(() => _settingPassword = false);
      }
    } catch (_) {
      if (mounted) setState(() => _settingPassword = false);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    if (_settingPassword) {
      final password = _passwordController.text;
      if (password != _confirmPasswordController.text) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Passwords do not match.')),
        );
        return;
      }
      setState(() => _loading = true);
      try {
        await ref.read(authServiceProvider).setMemberPassword(password);
        await FirebaseAuth.instance.signOut();
        if (!mounted) return;
        setState(() {
          _settingPassword = false;
          _passwordController.clear();
          _confirmPasswordController.clear();
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content:
                Text('Password set. Sign in with your Member ID and password.'),
          ),
        );
      } catch (error) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(error.toString())),
          );
        }
      } finally {
        if (mounted) setState(() => _loading = false);
      }
      return;
    }

    setState(() => _loading = true);
    User? signedInUser;
    var roleVerified = false;
    try {
      final credential = _showAdminLogin
          ? await FirebaseAuth.instance.signInWithEmailAndPassword(
              email: _emailController.text.trim(),
              password: _passwordController.text,
            )
          : await ref.read(authServiceProvider).login(
                identifier: _identifierController.text,
                password: _passwordController.text,
              );
      signedInUser = credential.user;
      if (signedInUser == null) {
        throw StateError('Firebase Auth did not return a signed-in user.');
      }

      final destination = await _destinationFor(signedInUser);
      roleVerified = true;
      if (!_showAdminLogin) {
        final auth = ref.read(authServiceProvider);
        if (_rememberMe) {
          await auth.rememberLogin(_identifierController.text.trim());
        } else {
          await auth.clearRememberedLogin();
        }
      }

      if (mounted) _navigateTo(destination);
    } on FirstLoginPasswordRequired catch (error) {
      try {
        await FirebaseAuth.instance.signInWithCustomToken(error.customToken);
        signedInUser = FirebaseAuth.instance.currentUser;
        if (!mounted) return;
        setState(() {
          _settingPassword = true;
          _passwordController.clear();
          _confirmPasswordController.clear();
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'First login: set a password for subsequent logins.',
            ),
          ),
        );
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content:
                  Text('Could not start password setup. Please try again.'),
            ),
          );
        }
      }
    } catch (error) {
      if (signedInUser != null && !roleVerified) {
        await FirebaseAuth.instance.signOut();
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not sign in or verify your account role.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _biometricLogin() async {
    if (_loading) return;
    setState(() => _loading = true);
    try {
      final authenticated =
          await ref.read(authServiceProvider).authenticateBiometrically();
      if (!authenticated) return;
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw StateError('No signed-in account is available.');
      }
      final destination = await _destinationFor(user);
      if (mounted) _navigateTo(destination);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not verify your account role.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<UserDashboardDestination> _destinationFor(User user) async {
    final profile = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();
    final destination = userDashboardDestination(profile.data()?['role']);
    if (destination == null) {
      throw StateError('This account does not have an active app role.');
    }
    return destination;
  }

  void _navigateTo(UserDashboardDestination destination) {
    Navigator.pushNamedAndRemoveUntil(
      context,
      destination == UserDashboardDestination.admin
          ? AppRoutes.admin
          : AppRoutes.home,
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            children: [
              _buildHeader(),
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
                child: Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      Text(
                        _showAdminLogin
                            ? 'Administrator Sign In'
                            : 'Welcome Back Member',
                        style: const TextStyle(
                          color: AppColors.blue,
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _showAdminLogin
                            ? 'Sign in with your administrator email.'
                            : 'Login to access your account',
                        style: const TextStyle(color: AppColors.grey),
                      ),
                      const SizedBox(height: 18),
                      if (_showAdminLogin)
                        TextFormField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          autofillHints: const [AutofillHints.email],
                          decoration: const InputDecoration(
                            prefixIcon: Icon(Icons.email_outlined),
                            labelText: 'Admin email',
                          ),
                          validator: _validateEmail,
                        )
                      else
                        TextFormField(
                          controller: _identifierController,
                          keyboardType: TextInputType.text,
                          decoration: const InputDecoration(
                            prefixIcon: Icon(Icons.person_outline),
                            hintText: 'Member ID / Phone Number',
                          ),
                          validator: _validateIdentifier,
                        ),
                      const SizedBox(height: 12),
                      if (_settingPassword) ...[
                        const Text(
                          'First login: set a password for subsequent logins.',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 10),
                        TextFormField(
                          controller: _passwordController,
                          obscureText: _obscurePassword,
                          autofillHints: const [AutofillHints.newPassword],
                          decoration: const InputDecoration(
                            prefixIcon: Icon(Icons.lock_outline),
                            hintText: 'New Password',
                          ),
                          validator: (value) {
                            if (value == null || value.length < 8) {
                              return 'Password must be at least 8 characters';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _confirmPasswordController,
                          obscureText: _obscurePassword,
                          autofillHints: const [AutofillHints.newPassword],
                          decoration: const InputDecoration(
                            prefixIcon: Icon(Icons.lock_reset_outlined),
                            hintText: 'Confirm Password',
                          ),
                          validator: (value) {
                            if (value != _passwordController.text) {
                              return 'Passwords do not match';
                            }
                            return null;
                          },
                        ),
                      ] else
                        TextFormField(
                          controller: _passwordController,
                          obscureText: _obscurePassword,
                          autofillHints: const [AutofillHints.password],
                          onFieldSubmitted: (_) {
                            if (!_loading) _login();
                          },
                          decoration: InputDecoration(
                            prefixIcon: const Icon(Icons.lock_outline),
                            hintText: 'Password',
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                              onPressed: () => setState(
                                () => _obscurePassword = !_obscurePassword,
                              ),
                            ),
                          ),
                          validator: (value) {
                            if (value == null || value.length < 8) {
                              return 'Password must be at least 8 characters';
                            }
                            return null;
                          },
                        ),
                      if (!_showAdminLogin && !_settingPassword) ...[
                        const SizedBox(height: 8),
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 4,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Checkbox(
                                  value: _rememberMe,
                                  activeColor: AppColors.blue,
                                  onChanged: (value) => setState(
                                    () => _rememberMe = value ?? false,
                                  ),
                                ),
                                const Text('Remember me'),
                              ],
                            ),
                            TextButton(
                              onPressed: () => Navigator.pushNamed(
                                context,
                                AppRoutes.forgotPassword,
                              ),
                              child: const Text(
                                'Forgot Password?',
                                style: TextStyle(
                                  color: AppColors.orange,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                      ElevatedButton(
                        onPressed: _loading ? null : _login,
                        child: _loading
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    _settingPassword ? 'Set Password' : 'Login',
                                  ),
                                  const SizedBox(width: 8),
                                  const Icon(Icons.arrow_forward),
                                ],
                              ),
                      ),
                      if (!_showAdminLogin && _showBiometrics) ...[
                        const SizedBox(height: 10),
                        OutlinedButton.icon(
                          onPressed: _biometricLogin,
                          icon: const Icon(Icons.fingerprint),
                          label: const Text('Login with Biometrics'),
                        ),
                      ],
                      if (_showAdminLogin)
                        TextButton(
                          onPressed: _loading
                              ? null
                              : () {
                                  if (widget.adminMode) {
                                    Navigator.pushNamedAndRemoveUntil(
                                      context,
                                      AppRoutes.login,
                                      (_) => false,
                                    );
                                  } else {
                                    setState(() => _showAdminLogin = false);
                                  }
                                },
                          child: const Text('Back to Member Login'),
                        )
                      else ...[
                        const SizedBox(height: 18),
                        Row(
                          children: [
                            const Expanded(child: Divider()),
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 8),
                              child: Text(
                                "Don't have login details?",
                                style: TextStyle(
                                  color: Colors.grey.shade600,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            const Expanded(child: Divider()),
                          ],
                        ),
                        const SizedBox(height: 10),
                        ElevatedButton.icon(
                          onPressed: () => Navigator.pushNamed(
                            context,
                            AppRoutes.requestAccess,
                          ),
                          icon: const Icon(Icons.vpn_key_outlined),
                          label: const Text('Request New Login Access'),
                        ),
                        const SizedBox(height: 18),
                        _buildQuickFeatures(),
                      ],
                    ],
                  ),
                ),
              ),
              _buildFooter(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      height: 210,
      width: double.infinity,
      decoration: const BoxDecoration(
        color: AppColors.blue,
        border: Border(bottom: BorderSide(color: AppColors.orange, width: 5)),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(36),
          bottomRight: Radius.circular(36),
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              border: Border.fromBorderSide(
                BorderSide(color: Colors.white, width: 3),
              ),
            ),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: _startAdminReveal,
              onTapUp: (_) => _cancelAdminReveal(),
              onTapCancel: _cancelAdminReveal,
              child: const AppLogo(size: 92),
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'G-Value Siti Finance',
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const Text(
            'Thrift and Credit Society Limited',
            style: TextStyle(color: Colors.white70, fontSize: 12),
          ),
          const Text(
            'Together We Grow',
            style: TextStyle(
              color: AppColors.orange,
              fontStyle: FontStyle.italic,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickFeatures() {
    const items = [
      (Icons.people_alt_outlined, 'Save', 'Together'),
      (Icons.house_outlined, 'Borrow', 'Smart'),
      (Icons.show_chart, 'Invest', 'for Growth'),
      (Icons.handshake_outlined, 'Build', 'a Better Future'),
    ];
    return Container(
      height: 72,
      decoration: BoxDecoration(
        color: const Color(0xFFF7F9FC),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: List.generate(items.length, (index) {
          final item = items[index];
          return Expanded(
            child: Container(
              decoration: BoxDecoration(
                border: index == items.length - 1
                    ? null
                    : Border(
                        right: BorderSide(color: Colors.grey.shade300),
                      ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(item.$1, color: AppColors.blue, size: 20),
                  Text(
                    item.$2,
                    style: const TextStyle(
                      color: AppColors.blue,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(item.$3,
                      style:
                          const TextStyle(color: AppColors.grey, fontSize: 9)),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildFooter() {
    return Container(
      width: double.infinity,
      color: AppColors.blue,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
      child: const Column(
        children: [
          Text(
            'G-Value Siti Finance Thrift and Credit Society Limited',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white, fontSize: 10),
          ),
          Text(
            '© 2026 G-Value Siti Finance. All rights reserved.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white70, fontSize: 9),
          ),
        ],
      ),
    );
  }
}
