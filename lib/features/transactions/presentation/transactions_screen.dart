import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../home/providers/dashboard_providers.dart';

class TransactionsScreen extends ConsumerStatefulWidget {
  const TransactionsScreen({super.key});

  @override
  ConsumerState<TransactionsScreen> createState() =>
      _TransactionsScreenState();
}

class _TransactionsScreenState extends ConsumerState<TransactionsScreen> {
  String _sortBy = 'Newest';
  String _transactionType = 'All';
  DateTime? _startDate;
  DateTime? _endDate;

  @override
  Widget build(BuildContext context) {
    final transactions = ref.watch(memberTransactionsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Transactions Report')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: () => _pickDate(true),
                  icon: const Icon(Icons.calendar_today, size: 16),
                  label: Text(
                    _startDate == null ? 'Start Date' : _format(_startDate!),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: () => _pickDate(false),
                  icon: const Icon(Icons.calendar_today, size: 16),
                  label: Text(
                    _endDate == null ? 'End Date' : _format(_endDate!),
                  ),
                ),
                DropdownButton<String>(
                  value: _transactionType,
                  items: const [
                    DropdownMenuItem(value: 'All', child: Text('All Types')),
                    DropdownMenuItem(value: 'deposit', child: Text('Deposits')),
                    DropdownMenuItem(
                      value: 'withdrawal',
                      child: Text('Withdrawals'),
                    ),
                    DropdownMenuItem(value: 'payment', child: Text('Payments')),
                    DropdownMenuItem(value: 'purchase', child: Text('Purchases')),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _transactionType = value);
                    }
                  },
                ),
                DropdownButton<String>(
                  value: _sortBy,
                  items: const [
                    DropdownMenuItem(value: 'Newest', child: Text('Newest')),
                    DropdownMenuItem(value: 'Oldest', child: Text('Oldest')),
                    DropdownMenuItem(
                      value: 'Highest',
                      child: Text('Highest Amount'),
                    ),
                  ],
                  onChanged: (value) => setState(() => _sortBy = value!),
                ),
              ],
            ),
          ),
          Expanded(
            child: transactions.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, __) => const Center(
                child: Text('Unable to load transactions. Please try again.'),
              ),
              data: (items) {
                final filtered = items.where((transaction) {
                  final type = transaction['action']?.toString() ?? '';
                  if (_transactionType != 'All' && type != _transactionType) {
                    return false;
                  }
                  final date = _transactionDate(transaction['createdAt']);
                  if (date != null &&
                      _startDate != null &&
                      date.isBefore(_startDate!)) {
                    return false;
                  }
                  if (date != null &&
                      _endDate != null &&
                      date.isAfter(
                        DateTime(
                          _endDate!.year,
                          _endDate!.month,
                          _endDate!.day,
                          23,
                          59,
                          59,
                        ),
                      )) {
                    return false;
                  }
                  return true;
                }).toList();
                filtered.sort((a, b) {
                  final leftDate = _transactionDate(a['createdAt']) ??
                      DateTime.fromMillisecondsSinceEpoch(0);
                  final rightDate = _transactionDate(b['createdAt']) ??
                      DateTime.fromMillisecondsSinceEpoch(0);
                  switch (_sortBy) {
                    case 'Oldest':
                      return leftDate.compareTo(rightDate);
                    case 'Highest':
                      return _amountPesewas(b['amountPesewas'])
                          .compareTo(_amountPesewas(a['amountPesewas']));
                    default:
                      return rightDate.compareTo(leftDate);
                  }
                });
                if (filtered.isEmpty) {
                  return const Center(child: Text('No transactions to display.'));
                }
                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SingleChildScrollView(
                    child: DataTable(
                      headingRowColor: MaterialStatePropertyAll(
                        AppColors.blue.withOpacity(0.08),
                      ),
                      columns: const [
                        DataColumn(label: Text('Account')),
                        DataColumn(label: Text('Status')),
                        DataColumn(label: Text('Action')),
                        DataColumn(label: Text('Type')),
                        DataColumn(label: Text('Amount')),
                        DataColumn(label: Text('Date')),
                        DataColumn(label: Text('Fees')),
                      ],
                      rows: filtered.map((transaction) {
                        final date = _transactionDate(transaction['createdAt']);
                        return DataRow(cells: [
                          DataCell(Text(
                            transaction['accountNumber']?.toString() ??
                                transaction['accountId']?.toString() ??
                                'Member account',
                          )),
                          DataCell(Text(
                            transaction['status']?.toString() ?? 'Pending',
                          )),
                          DataCell(Text(
                            transaction['action']?.toString() ?? 'Transaction',
                          )),
                          DataCell(Text(
                            transaction['type']?.toString() ?? 'Not specified',
                          )),
                          DataCell(Text(_formatPesewas(
                            transaction['amountPesewas'],
                          ))),
                          DataCell(Text(date == null ? 'Pending' : _format(date))),
                          DataCell(Text(_formatPesewas(
                            transaction['feesPesewas'],
                          ))),
                        ]);
                      }).toList(),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickDate(bool start) async {
    final date = await showDatePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDate: start ? _startDate ?? DateTime.now() : _endDate ?? DateTime.now(),
    );
    if (date != null) {
      setState(() {
        if (start) {
          _startDate = date;
        } else {
          _endDate = date;
        }
      });
    }
  }

  DateTime? _transactionDate(Object? value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }

  int _amountPesewas(Object? value) => value is num ? value.toInt() : 0;

  String _formatPesewas(Object? value) =>
      'GH₵ ${(_amountPesewas(value) / 100).toStringAsFixed(2)}';

  String _format(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
}
