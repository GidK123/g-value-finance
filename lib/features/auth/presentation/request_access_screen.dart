import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/auth_service.dart';
import '../providers/auth_providers.dart';

class RequestAccessScreen extends ConsumerStatefulWidget {
  const RequestAccessScreen({super.key});

  @override
  ConsumerState<RequestAccessScreen> createState() =>
      _RequestAccessScreenState();
}

class _RequestAccessScreenState extends ConsumerState<RequestAccessScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fullName = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _memberId = TextEditingController();
  final _ghanaCard = TextEditingController();
  String _branch = 'Adenta Branch';
  bool _submitting = false;
  String? _statusMessage;
  bool _statusIsError = false;

  @override
  void dispose() {
    for (final controller in [
      _fullName,
      _email,
      _phone,
      _memberId,
      _ghanaCard,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (!mounted) return;
    setState(() {
      _submitting = true;
      _statusMessage = null;
      _statusIsError = false;
    });
    debugPrint('Request access submit started');
    try {
      await ref.read(authServiceProvider).submitLoginAccessRequest(
            fullName: _fullName.text.trim(),
            email: _email.text.trim(),
            phone: _phone.text.trim(),
            memberId: _memberId.text.trim(),
            ghanaCardNumber: _ghanaCard.text.trim(),
            branch: _branch,
          );
      if (!mounted) return;
      setState(() {
        _fullName.clear();
        _email.clear();
        _phone.clear();
        _memberId.clear();
        _ghanaCard.clear();
        _branch = 'Adenta Branch';
        _statusMessage = 'Request submitted. Awaiting admin approval.';
        _statusIsError = false;
      });
      _formKey.currentState?.reset();
    } on AuthBackendException catch (error) {
      debugPrint(
        'Request access backend error: '
        'code=${error.code}, message=${error.message}',
      );
      if (!mounted) return;
      setState(() {
        _statusMessage = error.message;
        _statusIsError = true;
      });
    } catch (error, stackTrace) {
      debugPrint('Request access unexpected error: $error');
      debugPrint('Request access stack trace: $stackTrace');
      if (!mounted) return;
      setState(() {
        _statusMessage = 'Request failed: $error';
        _statusIsError = true;
      });
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Request New Login Access')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (_statusMessage != null) ...[
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: _statusIsError
                      ? const Color(0xFFFFEBEE)
                      : const Color(0xFFE8F5E9),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: _statusIsError
                        ? const Color(0xFFC62828)
                        : const Color(0xFF2E7D32),
                  ),
                ),
                child: Text(
                  _statusMessage!,
                  style: TextStyle(
                    color: _statusIsError
                        ? const Color(0xFFB71C1C)
                        : const Color(0xFF1B5E20),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
            _field(_fullName, 'Full Name', Icons.person_outline),
            _field(_email, 'Email', Icons.email_outlined),
            _field(_phone, 'Phone', Icons.phone_outlined),
            _field(_memberId, 'Member ID (if known)', Icons.badge_outlined,
                required: false),
            _field(_ghanaCard, 'Ghana Card Number', Icons.credit_card_outlined),
            DropdownButtonFormField<String>(
              value: _branch,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.account_balance_outlined),
              ),
              items: const [
                DropdownMenuItem(
                  value: 'Adenta Branch',
                  child: Text('Adenta Branch'),
                ),
                DropdownMenuItem(
                  value: 'Adenta Head Office',
                  child: Text('Adenta Head Office'),
                ),
              ],
              onChanged: (value) => setState(() => _branch = value!),
            ),
            const SizedBox(height: 18),
            ElevatedButton(
              onPressed: _submitting ? null : _submit,
              child: _submitting
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Submit Request'),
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
    bool required = true,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        keyboardType:
            label.toLowerCase().contains('phone') || label.contains('Member')
                ? TextInputType.phone
                : TextInputType.text,
        decoration: InputDecoration(
          prefixIcon: Icon(icon),
          hintText: label,
        ),
        validator: required
            ? (value) =>
                value == null || value.trim().isEmpty ? 'Required' : null
            : null,
      ),
    );
  }
}
