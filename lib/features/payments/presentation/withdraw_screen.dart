import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

class WithdrawScreen extends StatefulWidget {
  const WithdrawScreen({super.key});

  @override
  State<WithdrawScreen> createState() => _WithdrawScreenState();
}

class _WithdrawScreenState extends State<WithdrawScreen> {
  final _recipient = TextEditingController();
  final _accountNumber = TextEditingController();
  final _accountName = TextEditingController();
  final _amount = TextEditingController();
  final _pin = TextEditingController();
  String _destination = 'Mobile Money';
  String _network = 'MTN';
  String _bank = 'GCB';
  @override
  void dispose() {
    _recipient.dispose();
    _accountNumber.dispose();
    _accountName.dispose();
    _amount.dispose();
    _pin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Withdraw')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'Withdraw Money',
            style: TextStyle(
              color: AppColors.blue,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Withdrawals are temporarily unavailable while a secure payout '
            'service is being set up.',
            style: TextStyle(color: AppColors.grey),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            value: _destination,
            decoration: const InputDecoration(
              labelText: 'Destination',
              prefixIcon: Icon(Icons.outgoing_mail),
            ),
            items: const [
              DropdownMenuItem(
                value: 'Mobile Money',
                child: Text('Mobile Money'),
              ),
              DropdownMenuItem(
                value: 'Inter Bank',
                child: Text('Inter Bank'),
              ),
            ],
            onChanged: (value) => setState(() => _destination = value!),
          ),
          const SizedBox(height: 12),
          if (_destination == 'Mobile Money') ...[
            TextField(
              controller: _recipient,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Recipient Phone',
                prefixIcon: Icon(Icons.phone_android),
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _network,
              decoration: const InputDecoration(labelText: 'Network'),
              items: const [
                DropdownMenuItem(value: 'MTN', child: Text('MTN')),
                DropdownMenuItem(value: 'Telecel', child: Text('Telecel')),
                DropdownMenuItem(
                  value: 'AirtelTigo',
                  child: Text('AirtelTigo'),
                ),
              ],
              onChanged: (value) => setState(() => _network = value!),
            ),
          ] else ...[
            DropdownButtonFormField<String>(
              value: _bank,
              decoration: const InputDecoration(labelText: 'Bank'),
              items: const [
                DropdownMenuItem(
                  value: 'GCB',
                  child: Text('GCB Bank'),
                ),
                DropdownMenuItem(
                  value: 'ABSA',
                  child: Text('Absa Ghana'),
                ),
                DropdownMenuItem(
                  value: 'ECO',
                  child: Text('Ecobank Ghana'),
                ),
                DropdownMenuItem(
                  value: 'STAN',
                  child: Text('Stanbic Bank Ghana'),
                ),
                DropdownMenuItem(
                  value: 'SCBL',
                  child: Text('Standard Chartered Ghana'),
                ),
                DropdownMenuItem(
                  value: 'CAL',
                  child: Text('CalBank'),
                ),
                DropdownMenuItem(
                  value: 'ZENITH',
                  child: Text('Zenith Bank Ghana'),
                ),
              ],
              onChanged: (value) => setState(() => _bank = value!),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _accountNumber,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Account Number',
                prefixIcon: Icon(Icons.credit_card_outlined),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _accountName,
              decoration: const InputDecoration(
                labelText: 'Account Name',
                prefixIcon: Icon(Icons.person_outline),
              ),
            ),
          ],
          const SizedBox(height: 12),
          TextField(
            controller: _amount,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Amount (GH₵)',
              prefixIcon: Icon(Icons.payments_outlined),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _pin,
            maxLength: 4,
            obscureText: true,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Transaction PIN',
              prefixIcon: Icon(Icons.lock_outline),
            ),
          ),
          const SizedBox(height: 8),
          ElevatedButton(
            onPressed: null,
            child: const Text('Withdrawals unavailable'),
          ),
        ],
      ),
    );
  }
}
