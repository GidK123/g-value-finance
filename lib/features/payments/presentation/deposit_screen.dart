import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/app_theme.dart';
import '../data/paystack_api.dart';

class DepositScreen extends StatefulWidget {
  const DepositScreen({super.key});

  @override
  State<DepositScreen> createState() => _DepositScreenState();
}

class _DepositScreenState extends State<DepositScreen> {
  static const _paystackPublicKey =
      String.fromEnvironment('PAYSTACK_PUBLIC_KEY');

  final _amount = TextEditingController();
  bool _processing = false;
  bool _verifying = false;
  String? _reference;
  String? _paymentStatus;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _deposit() async {
    final amount = num.tryParse(_amount.text.trim()) ?? 0;
    if (amount <= 0) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Enter amount')),
        );
      }
      return;
    }
    final amountInPesewas = (amount * 100).round();
    if (amountInPesewas <= 0) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Enter amount')),
        );
      }
      return;
    }
    if (_paystackPublicKey.isEmpty) {
      debugPrint('DEPOSIT ORIGINAL ERROR: Paystack key missing');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Paystack key missing')),
        );
      }
      return;
    }
    setState(() => _processing = true);
    try {
      debugPrint(
        'DEPOSIT START amount=$amount '
        'amountInPesewas=$amountInPesewas',
      );
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw StateError('Sign in before initiating a payment.');
      }
      var email = user.email?.trim() ?? '';
      if (email.isEmpty) {
        final profile = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();
        email = profile.data()?['email']?.toString().trim() ?? '';
      }
      if (email.isEmpty) {
        throw StateError('Add an email address to your profile before paying.');
      }

      final reference =
          'GVALUE-${DateTime.now().millisecondsSinceEpoch}-${Random().nextInt(999999)}';
      final result = await PaystackApi.initializeTransaction(
        email: email,
        amount: amountInPesewas,
        reference: reference,
      );
      final data = result['data'];
      final authorizationUrl =
          data is Map ? data['authorization_url']?.toString() : null;
      final paystackReference = data is Map &&
              data['reference'] is String &&
              (data['reference'] as String).isNotEmpty
          ? data['reference'] as String
          : reference;
      setState(() {
        _reference = paystackReference;
        _paymentStatus = null;
      });
      final checkoutUri =
          authorizationUrl == null ? null : Uri.tryParse(authorizationUrl);
      if (checkoutUri == null ||
          checkoutUri.scheme != 'https' ||
          !await launchUrl(
            checkoutUri,
            mode: LaunchMode.externalApplication,
          )) {
        throw StateError('Could not open Paystack checkout.');
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content:
              Text('Paystack checkout opened. Reference: $paystackReference'),
        ),
      );
    } catch (error, stackTrace) {
      debugPrint('DEPOSIT ORIGINAL ERROR: $error');
      debugPrint('DEPOSIT ORIGINAL STACK: $stackTrace');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Deposit could not be initiated: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }

  Future<void> _verifyPayment() async {
    final reference = _reference;
    if (reference == null) return;
    setState(() => _verifying = true);
    try {
      final result = await PaystackApi.verifyTransaction(reference);
      final data = result['data'];
      final status =
          data is Map ? data['status']?.toString() ?? 'unknown' : 'unknown';
      if (!mounted) return;
      setState(() => _paymentStatus = status);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Paystack payment status: $status')),
      );
    } catch (error, stackTrace) {
      debugPrint('PAYMENT VERIFY ORIGINAL ERROR: $error');
      debugPrint('PAYMENT VERIFY ORIGINAL STACK: $stackTrace');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Payment verification failed: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _verifying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Deposit')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'Deposit Money',
            style: TextStyle(
              color: AppColors.blue,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Paystack checkout verifies the payment only; it does not '
            'automatically credit your in-app account balance yet.',
            style: TextStyle(color: AppColors.grey),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _amount,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Amount (GH₵)',
              prefixIcon: Icon(Icons.payments_outlined),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            children: [50, 100, 500, 1000].map((amount) {
              return OutlinedButton(
                onPressed: () => setState(() => _amount.text = '$amount'),
                child: Text('GH₵ $amount'),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _processing ? null : _deposit,
            child: _processing
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text('Proceed with Paystack'),
          ),
          if (_reference != null) ...[
            const SizedBox(height: 12),
            Text(
              'Paystack reference: $_reference'
              '${_paymentStatus == null ? '' : '\nStatus: $_paymentStatus'}',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.grey),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: _verifying ? null : _verifyPayment,
              child: _verifying
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Verify payment'),
            ),
            const Text(
              'Verification checks the Paystack status only; it does not '
              'credit your in-app account balance.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.grey, fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }
}
