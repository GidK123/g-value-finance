import 'dart:async';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../providers/auth_providers.dart';

enum _ResetStage { identifier, phone, code, password }

enum _ResetChannel { email, phone }

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _identifier = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _otpControllers = List.generate(6, (_) => TextEditingController());
  final _otpFocusNodes = List.generate(6, (_) => FocusNode());

  _ResetStage _stage = _ResetStage.identifier;
  _ResetChannel? _channel;
  String? _verificationId;
  ConfirmationResult? _webConfirmationResult;
  Timer? _timer;
  int _secondsRemaining = 0;
  int _attempts = 0;
  bool _loading = false;
  bool _phoneVerified = false;

  @override
  void dispose() {
    _timer?.cancel();
    _identifier.dispose();
    _phone.dispose();
    _password.dispose();
    for (final controller in _otpControllers) {
      controller.dispose();
    }
    for (final node in _otpFocusNodes) {
      node.dispose();
    }
    super.dispose();
  }

  String get _otp =>
      _otpControllers.map((controller) => controller.text).join();

  String _toE164(String raw) {
    final value = raw.trim().replaceAll(RegExp(r'[\s()-]'), '');
    if (value.startsWith('+')) return value;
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

  void _startCountdown() {
    _timer?.cancel();
    setState(() => _secondsRemaining = 5 * 60);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_secondsRemaining <= 1) {
        timer.cancel();
        setState(() => _secondsRemaining = 0);
      } else {
        setState(() => _secondsRemaining--);
      }
    });
  }

  Future<void> _requestCode() async {
    final identifier = _identifier.text.trim();
    if (identifier.isEmpty) {
      _showError('Enter your Member ID or phone number.');
      return;
    }

    setState(() => _loading = true);
    try {
      final result =
          await ref.read(authServiceProvider).requestPasswordReset(identifier);
      if (result['sent'] == true && result['channel'] == 'email') {
        _channel = _ResetChannel.email;
        _attempts = 0;
        _clearOtp();
        setState(() => _stage = _ResetStage.code);
        _startCountdown();
        return;
      }

      if (result['needsPhoneAuth'] == true) {
        _channel = _ResetChannel.phone;
        if (_phone.text.isEmpty && _toE164(identifier).isNotEmpty) {
          _phone.text = identifier;
        }
        setState(() => _stage = _ResetStage.phone);
        if (_phone.text.isNotEmpty) {
          await _sendPhoneCode();
        }
        return;
      }

      _showError(
        result['error']?.toString() ?? 'Could not send reset code.',
      );
    } on FirebaseFunctionsException catch (error) {
      _showError(error.message ?? 'Could not request a reset code.');
    } catch (_) {
      _showError('Could not request a reset code. Please try again.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _sendPhoneCode() async {
    final phoneNumber = _toE164(_phone.text);
    if (phoneNumber.isEmpty) {
      _showError('Enter a valid Ghana phone number, such as 0551234567.');
      return;
    }

    _verificationId = null;
    _webConfirmationResult = null;
    _phoneVerified = false;
    setState(() => _loading = true);
    try {
      if (kIsWeb) {
        _webConfirmationResult =
            await FirebaseAuth.instance.signInWithPhoneNumber(phoneNumber);
        _channel = _ResetChannel.phone;
        _attempts = 0;
        _clearOtp();
        if (mounted) {
          setState(() => _stage = _ResetStage.code);
          _startCountdown();
        }
      } else {
        await FirebaseAuth.instance.verifyPhoneNumber(
          phoneNumber: phoneNumber,
          timeout: const Duration(minutes: 5),
          verificationCompleted: (credential) async {
            try {
              final result =
                  await FirebaseAuth.instance.signInWithCredential(credential);
              await _validatePhoneMember(result);
              if (!mounted) return;
              _phoneVerified = true;
              _timer?.cancel();
              setState(() => _stage = _ResetStage.password);
            } on FirebaseAuthException {
              _showError('Phone verification failed. Please try again.');
            } catch (_) {
              _showError(
                  'Could not confirm this phone against your member account.');
            }
          },
          verificationFailed: (_) {
            _showError(
                'Could not send the SMS code. Check the phone number and try again.');
          },
          codeSent: (verificationId, _) {
            if (_phoneVerified) return;
            _verificationId = verificationId;
            _channel = _ResetChannel.phone;
            _attempts = 0;
            _clearOtp();
            if (!mounted) return;
            setState(() => _stage = _ResetStage.code);
            _startCountdown();
          },
          codeAutoRetrievalTimeout: (verificationId) {
            _verificationId = verificationId;
          },
        );
      }
    } on FirebaseAuthException catch (error) {
      _showError(error.message ?? 'Could not send the SMS code.');
    } catch (_) {
      _showError('Could not send the SMS code. Please try again.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _submitCode() async {
    if (_secondsRemaining == 0) {
      _showError('The code expired. Request a new code.');
      return;
    }
    if (_otp.length != 6) {
      _showError('Enter the complete 6-digit code.');
      return;
    }

    if (_channel == _ResetChannel.email) {
      final password = _password.text;
      if (password.length < 8) {
        _showError('Password must be at least 8 characters.');
        return;
      }
      await _verifyEmailCode(password);
      return;
    }

    await _verifyPhoneCode();
  }

  Future<void> _verifyEmailCode(String newPassword) async {
    setState(() => _loading = true);
    try {
      final result = await ref.read(authServiceProvider).verifyOtpAndReset(
            memberIdOrPhone: _identifier.text,
            otp: _otp,
            newPassword: newPassword,
          );
      if (result['success'] == true) {
        _resetComplete();
        return;
      }
      _attempts++;
      _showError(result['error']?.toString() ?? 'Could not reset password.');
      if (_attempts >= 3) {
        _timer?.cancel();
        setState(() => _secondsRemaining = 0);
        _showError('Too many attempts. Request a new code.');
      }
    } on FirebaseFunctionsException catch (error) {
      _showError(error.message ?? 'Could not verify the code.');
    } catch (_) {
      _showError('Could not verify the code. Please try again.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _verifyPhoneCode() async {
    final verificationId = _verificationId;
    final webConfirmation = _webConfirmationResult;
    if (verificationId == null && webConfirmation == null) {
      _showError('Request a new SMS code first.');
      return;
    }

    setState(() => _loading = true);
    try {
      final result = webConfirmation != null
          ? await webConfirmation.confirm(_otp)
          : await FirebaseAuth.instance.signInWithCredential(
              PhoneAuthProvider.credential(
                verificationId: verificationId!,
                smsCode: _otp,
              ),
            );
      await _validatePhoneMember(result);
      _phoneVerified = true;
      _timer?.cancel();
      _clearOtp();
      if (mounted) setState(() => _stage = _ResetStage.password);
    } on FirebaseAuthException catch (error) {
      _attempts++;
      _clearOtp();
      final message = switch (error.code) {
        'invalid-verification-code' => 'Wrong code, try again.',
        'session-expired' => 'The code expired. Request a new one.',
        'too-many-requests' => 'Too many attempts. Try again later.',
        _ => 'Incorrect or expired SMS code.',
      };
      _showError(message);
      if (_attempts >= 3) {
        _timer?.cancel();
        setState(() => _secondsRemaining = 0);
        _showError('Too many attempts. Request a new code.');
      }
    } catch (_) {
      _showError('Could not verify the SMS code.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _validatePhoneMember(UserCredential credential) async {
    try {
      final user = credential.user;
      final phoneNumber = user?.phoneNumber;
      if (user == null ||
          phoneNumber == null ||
          _toE164(phoneNumber) != _toE164(_phone.text)) {
        throw FirebaseAuthException(
          code: 'phone-mismatch',
          message: 'Verified phone does not match the entered number.',
        );
      }

      final profile = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      final registeredPhone = profile.data()?['phone']?.toString();
      if (!profile.exists ||
          registeredPhone == null ||
          _toE164(registeredPhone) != _toE164(phoneNumber)) {
        throw FirebaseAuthException(
          code: 'account-not-linked',
          message: 'This phone is not linked to a G-Value member account.',
        );
      }
    } catch (_) {
      await FirebaseAuth.instance.signOut();
      rethrow;
    }
  }

  Future<void> _setPhonePassword() async {
    final password = _password.text;
    if (password.length < 8) {
      _showError('Password must be at least 8 characters.');
      return;
    }
    final user = FirebaseAuth.instance.currentUser;
    if (!_phoneVerified || user == null) {
      _showError('Verify your phone number before resetting the password.');
      return;
    }

    setState(() => _loading = true);
    try {
      await ref.read(authServiceProvider).setMemberPassword(password);
      _resetComplete();
    } on FirebaseAuthException catch (error) {
      _showError(error.message ?? 'Could not update the password.');
    } catch (_) {
      _showError('Could not update the password. Please try again.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _resetComplete() {
    _timer?.cancel();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Password reset successfully.')),
    );
    Navigator.pop(context);
  }

  void _clearOtp() {
    for (final controller in _otpControllers) {
      controller.clear();
    }
  }

  Future<void> _resendCode() async {
    if (_secondsRemaining > 0 || _loading) return;
    _clearOtp();
    await _requestCode();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Forgot Password')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          if (_stage == _ResetStage.identifier) ...[
            const Text(
              'Enter your Member ID or phone number. We will send a reset code to your registered email or verify your phone.',
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _identifier,
              keyboardType: TextInputType.text,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.person_outline),
                hintText: 'Member ID / Phone Number',
              ),
            ),
            const SizedBox(height: 18),
            _primaryButton(
              label: 'Send Reset Code',
              onPressed: _requestCode,
            ),
          ],
          if (_stage == _ResetStage.phone) ...[
            const Text(
              'This account has no email address. Enter the phone number registered to your account to receive an SMS verification code.',
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.phone_android),
                hintText: 'Ghana phone number',
              ),
            ),
            const SizedBox(height: 18),
            _primaryButton(
              label: 'Send SMS Code',
              onPressed: _requestCode,
            ),
          ],
          if (_stage == _ResetStage.code) ...[
            Text(
              _channel == _ResetChannel.email
                  ? 'Enter the 6-digit code sent to your registered email.'
                  : 'Enter the 6-digit SMS verification code.',
            ),
            const SizedBox(height: 16),
            _buildOtpBoxes(),
            const SizedBox(height: 12),
            Center(
              child: Text(
                _secondsRemaining > 0
                    ? 'Code expires in ${(_secondsRemaining ~/ 60).toString().padLeft(2, '0')}:${(_secondsRemaining % 60).toString().padLeft(2, '0')}'
                    : 'Code expired. Request a new one.',
                style: const TextStyle(color: AppColors.grey),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _password,
              obscureText: true,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.lock_outline),
                hintText: 'New Password (min 8 characters)',
              ),
            ),
            const SizedBox(height: 18),
            _primaryButton(
              label: 'Verify Code & Reset Password',
              onPressed: _submitCode,
            ),
            TextButton(
              onPressed:
                  _secondsRemaining == 0 && !_loading ? _resendCode : null,
              child: const Text('Resend Code'),
            ),
          ],
          if (_stage == _ResetStage.password) ...[
            const Text('Phone verified. Choose a new password.'),
            const SizedBox(height: 16),
            TextField(
              controller: _password,
              obscureText: true,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.lock_outline),
                hintText: 'New Password (min 8 characters)',
              ),
            ),
            const SizedBox(height: 18),
            _primaryButton(
              label: 'Set New Password',
              onPressed: _setPhonePassword,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildOtpBoxes() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: List.generate(6, (index) {
        return SizedBox(
          width: 46,
          child: TextField(
            controller: _otpControllers[index],
            focusNode: _otpFocusNodes[index],
            enabled: _attempts < 3 && _secondsRemaining > 0,
            textAlign: TextAlign.center,
            keyboardType: TextInputType.number,
            maxLength: 1,
            decoration: const InputDecoration(
              counterText: '',
              contentPadding: EdgeInsets.symmetric(vertical: 12),
            ),
            onChanged: (value) {
              if (value.isNotEmpty && index < 5) {
                _otpFocusNodes[index + 1].requestFocus();
              } else if (value.isEmpty && index > 0) {
                _otpFocusNodes[index - 1].requestFocus();
              }
              setState(() {});
            },
          ),
        );
      }),
    );
  }

  Widget _primaryButton({
    required String label,
    required Future<void> Function() onPressed,
  }) {
    return ElevatedButton(
      onPressed: _loading
          ? null
          : () async {
              await onPressed();
            },
      child: _loading
          ? const SizedBox(
              height: 22,
              width: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
          : Text(label),
    );
  }
}
