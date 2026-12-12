import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/auth_service.dart';
import '../providers/auth_providers.dart';

class SignUpScreen extends ConsumerStatefulWidget {
  const SignUpScreen({super.key});

  @override
  ConsumerState<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends ConsumerState<SignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fullName = TextEditingController();
  final _dob = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _address = TextEditingController();
  final _ghanaCard = TextEditingController();
  final _password = TextEditingController();
  final _otp = TextEditingController();
  String _gender = 'Male';
  String? _verificationId;
  ConfirmationResult? _webConfirmationResult;
  bool _submitting = false;

  @override
  void dispose() {
    for (final controller in [
      _fullName,
      _dob,
      _phone,
      _email,
      _address,
      _ghanaCard,
      _password,
      _otp,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  String _toE164(String raw) {
    final value = raw.trim().replaceAll(RegExp(r'[\s()-]'), '');
    if (value.startsWith('+233') && RegExp(r'^\+233\d{9}$').hasMatch(value)) {
      return value;
    }
    final digits = value.replaceAll(RegExp(r'\D'), '');
    if (digits.startsWith('0') && digits.length == 10) {
      return '+233${digits.substring(1)}';
    }
    if (digits.startsWith('233') && digits.length == 12) {
      return '+$digits';
    }
    return '';
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _submit() async {
    if (_submitting || !_formKey.currentState!.validate()) return;

    final phone = _toE164(_phone.text);
    if (phone.isEmpty) {
      _showError('Enter a valid Ghana phone number.');
      return;
    }

    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser != null &&
        _toE164(currentUser.phoneNumber ?? '') == phone) {
      await _registerCurrentUser(phone);
      return;
    }

    if (_webConfirmationResult != null || _verificationId != null) {
      await _verifyCodeAndRegister(phone);
      return;
    }
    await _sendPhoneCode(phone);
  }

  Future<void> _sendPhoneCode(String phone) async {
    setState(() => _submitting = true);
    try {
      if (kIsWeb) {
        _webConfirmationResult =
            await FirebaseAuth.instance.signInWithPhoneNumber(phone);
        if (mounted) {
          setState(() {});
          _showError('Verification code sent by SMS.');
        }
      } else {
        await FirebaseAuth.instance.verifyPhoneNumber(
          phoneNumber: phone,
          timeout: const Duration(minutes: 2),
          verificationCompleted: (credential) async {
            try {
              await FirebaseAuth.instance.signInWithCredential(credential);
              await _registerCurrentUser(phone);
            } on FirebaseAuthException {
              _showError('Phone verification failed. Please try again.');
            } catch (_) {
              _showError('Could not complete registration. Please try again.');
            }
          },
          verificationFailed: (_) {
            _showError(
                'Could not send the SMS code. Check the phone number and try again.');
          },
          codeSent: (verificationId, _) {
            _verificationId = verificationId;
            if (mounted) {
              setState(() {});
              _showError('Verification code sent by SMS.');
            }
          },
          codeAutoRetrievalTimeout: (verificationId) {
            _verificationId = verificationId;
          },
        );
      }
    } on FirebaseAuthException {
      _showError(
          'Could not send the SMS code. Check the phone number and try again.');
    } catch (_) {
      _showError('Could not send the SMS code. Please try again.');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _verifyCodeAndRegister(String phone) async {
    final code = _otp.text.trim();
    if (!RegExp(r'^\d{6}$').hasMatch(code)) {
      _showError('Enter the 6-digit code sent to your phone.');
      return;
    }

    setState(() => _submitting = true);
    try {
      final webConfirmation = _webConfirmationResult;
      if (webConfirmation != null) {
        await webConfirmation.confirm(code);
      } else {
        final verificationId = _verificationId;
        if (verificationId == null) {
          _showError('Request a new verification code.');
          return;
        }
        final credential = PhoneAuthProvider.credential(
          verificationId: verificationId,
          smsCode: code,
        );
        await FirebaseAuth.instance.signInWithCredential(credential);
      }
      await _registerCurrentUser(phone);
    } on FirebaseAuthException catch (error) {
      final message = switch (error.code) {
        'invalid-verification-code' => 'Wrong code, try again.',
        'session-expired' => 'The code expired. Request a new one.',
        'too-many-requests' => 'Too many attempts. Try again later.',
        _ => 'Phone verification failed. Check the code and try again.',
      };
      _showError(message);
    } catch (_) {
      _showError('Could not complete registration. Please try again.');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _registerCurrentUser(String phone) async {
    if (mounted) setState(() => _submitting = true);
    try {
      await ref.read(authServiceProvider).registerMember(
            fullName: _fullName.text.trim(),
            dateOfBirth: _dob.text.trim(),
            gender: _gender,
            phone: phone,
            email: _email.text.trim(),
            address: _address.text.trim(),
            ghanaCardNumber: _ghanaCard.text.trim(),
            password: _password.text,
          );
      await FirebaseAuth.instance.signOut();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Registration submitted for KYC approval.'),
        ),
      );
      Navigator.pop(context);
    } on AuthBackendException catch (error) {
      _showError(error.message);
    } catch (_) {
      _showError('Could not submit registration. Please try again.');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final codeRequested =
        _webConfirmationResult != null || _verificationId != null;
    return Scaffold(
      appBar: AppBar(title: const Text('Create Account')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Align(
              alignment: Alignment.centerLeft,
              child: Chip(
                label: Text('MOBILE VERIFICATION REQUIRED'),
                backgroundColor: Color(0xFFFFE0B2),
                side: BorderSide.none,
              ),
            ),
            const SizedBox(height: 10),
            _field(_fullName, 'Full Name', Icons.person_outline),
            _field(_dob, 'Date of Birth', Icons.calendar_today_outlined),
            DropdownButtonFormField<String>(
              value: _gender,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.wc_outlined),
              ),
              items: const [
                DropdownMenuItem(value: 'Male', child: Text('Male')),
                DropdownMenuItem(value: 'Female', child: Text('Female')),
                DropdownMenuItem(value: 'Other', child: Text('Other')),
              ],
              onChanged: (value) => setState(() => _gender = value!),
            ),
            _field(
              _phone,
              'Phone',
              Icons.phone_outlined,
              keyboardType: TextInputType.phone,
            ),
            if (codeRequested) ...[
              const SizedBox(height: 12),
              TextFormField(
                controller: _otp,
                keyboardType: TextInputType.number,
                maxLength: 6,
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.sms_outlined),
                  labelText: 'SMS verification code',
                ),
              ),
            ],
            _field(
              _email,
              'Email',
              Icons.email_outlined,
              keyboardType: TextInputType.emailAddress,
            ),
            _field(_address, 'Residential Address', Icons.location_on_outlined),
            _field(_ghanaCard, 'Ghana Card Number', Icons.badge_outlined),
            _field(
              _password,
              'Password (min 8 characters)',
              Icons.lock_outline,
              obscureText: true,
              validator: (value) => value == null || value.length < 8
                  ? 'Password must be at least 8 characters.'
                  : null,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _submitting ? null : _submit,
              child: _submitting
                  ? const SizedBox(
                      height: 22,
                      width: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(
                      codeRequested
                          ? 'Verify Code & Register'
                          : 'Send Verification Code',
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _field(
    TextEditingController controller,
    String label,
    IconData icon, {
    TextInputType? keyboardType,
    bool obscureText = false,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        obscureText: obscureText,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          prefixIcon: Icon(icon),
          hintText: label,
        ),
        validator: validator ??
            (value) =>
                value == null || value.trim().isEmpty ? 'Required' : null,
      ),
    );
  }
}
