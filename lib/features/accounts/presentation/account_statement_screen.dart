import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:csv/csv.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/theme/app_theme.dart';
import '../../home/providers/dashboard_providers.dart';

class AccountStatementScreen extends ConsumerStatefulWidget {
  const AccountStatementScreen({super.key});

  @override
  ConsumerState<AccountStatementScreen> createState() =>
      _AccountStatementScreenState();
}

class _AccountStatementScreenState
    extends ConsumerState<AccountStatementScreen> {
  DateTime? _startDate;
  DateTime? _endDate;
  String _transactionType = 'All';

  @override
  Widget build(BuildContext context) {
    final arguments = ModalRoute.of(context)?.settings.arguments;
    final accountId = arguments is Map<String, dynamic>
        ? arguments['accountId']?.toString()
        : null;
    final accountNumber = arguments is Map<String, dynamic>
        ? arguments['accountNumber']?.toString() ?? 'Member account'
        : 'Member account';
    final transactions = ref.watch(memberTransactionsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Account Statement')),
      body: transactions.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => const Center(
          child: Text('Unable to load this account statement.'),
        ),
        data: (items) {
          final records = items.where((transaction) {
            if (accountId == null || transaction['accountId'] != accountId) {
              return false;
            }
            final action = transaction['action']?.toString() ?? '';
            if (_transactionType == 'Credit' && action != 'deposit') {
              return false;
            }
            if (_transactionType == 'Debit' && action == 'deposit') {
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
                date.isAfter(DateTime(
                  _endDate!.year,
                  _endDate!.month,
                  _endDate!.day,
                  23,
                  59,
                  59,
                ))) {
              return false;
            }
            return true;
          }).toList()
            ..sort((a, b) {
              final left = _transactionDate(a['createdAt']) ??
                  DateTime.fromMillisecondsSinceEpoch(0);
              final right = _transactionDate(b['createdAt']) ??
                  DateTime.fromMillisecondsSinceEpoch(0);
              return right.compareTo(left);
            });

          return Column(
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
                        _startDate == null
                            ? 'Start Date'
                            : _format(_startDate!),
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
                        DropdownMenuItem(value: 'All', child: Text('All')),
                        DropdownMenuItem(
                            value: 'Credit', child: Text('Credit')),
                        DropdownMenuItem(value: 'Debit', child: Text('Debit')),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setState(() => _transactionType = value);
                        }
                      },
                    ),
                    OutlinedButton.icon(
                      onPressed: records.isEmpty
                          ? null
                          : () => _exportPdf(records, accountNumber),
                      icon: const Icon(Icons.picture_as_pdf_outlined),
                      label: const Text('PDF'),
                    ),
                    OutlinedButton.icon(
                      onPressed: records.isEmpty
                          ? null
                          : () => _exportCsv(records, accountNumber),
                      icon: const Icon(Icons.download_outlined),
                      label: const Text('CSV'),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: accountId == null
                    ? const Center(child: Text('No account was selected.'))
                    : records.isEmpty
                        ? const Center(
                            child: Text('No statement transactions found.'),
                          )
                        : SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: SingleChildScrollView(
                              child: DataTable(
                                headingRowColor: WidgetStatePropertyAll(
                                  AppColors.blue.withValues(alpha: 0.08),
                                ),
                                columns: const [
                                  DataColumn(label: Text('Date')),
                                  DataColumn(label: Text('Description')),
                                  DataColumn(label: Text('Debit')),
                                  DataColumn(label: Text('Credit')),
                                  DataColumn(label: Text('Status')),
                                ],
                                rows: records.map((transaction) {
                                  final amount = _amountPesewas(
                                      transaction['amountPesewas']);
                                  final isCredit =
                                      transaction['action'] == 'deposit';
                                  final date = _transactionDate(
                                      transaction['createdAt']);
                                  return DataRow(cells: [
                                    DataCell(Text(
                                      date == null ? 'Pending' : _format(date),
                                    )),
                                    DataCell(Text(
                                      transaction['type']?.toString() ??
                                          transaction['action']?.toString() ??
                                          'Transaction',
                                    )),
                                    DataCell(Text(
                                      isCredit ? '—' : _formatMoney(amount),
                                    )),
                                    DataCell(Text(
                                      isCredit ? _formatMoney(amount) : '—',
                                    )),
                                    DataCell(Text(
                                      transaction['status']?.toString() ??
                                          'Pending',
                                    )),
                                  ]);
                                }).toList(),
                              ),
                            ),
                          ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _exportPdf(
    List<Map<String, dynamic>> records,
    String accountNumber,
  ) async {
    final document = pw.Document();
    document.addPage(
      pw.MultiPage(
        build: (_) => [
          pw.Text(
            'G-Value Siti Finance Thrift and Credit Society Limited',
            style: const pw.TextStyle(fontWeight: pw.FontWeight.bold),
          ),
          pw.Text('Account statement: $accountNumber'),
          pw.SizedBox(height: 16),
          ...records.map((transaction) {
            final date = _transactionDate(transaction['createdAt']);
            return pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 8),
              child: pw.Text(
                '${date == null ? 'Pending' : _format(date)}  '
                '${transaction['type'] ?? transaction['action'] ?? 'Transaction'}  '
                '${_formatMoney(_amountPesewas(transaction['amountPesewas']))}  '
                '${transaction['status'] ?? 'Pending'}',
              ),
            );
          }),
        ],
      ),
    );
    await Printing.layoutPdf(onLayout: (_) => document.save());
  }

  Future<void> _exportCsv(
    List<Map<String, dynamic>> records,
    String accountNumber,
  ) async {
    final rows = <List<String>>[
      ['G-Value Siti Finance Thrift and Credit Society Limited'],
      ['Account statement', accountNumber],
      ['Date', 'Description', 'Debit (GH₵)', 'Credit (GH₵)', 'Status'],
      ...records.map((transaction) {
        final date = _transactionDate(transaction['createdAt']);
        final amount = _amountPesewas(transaction['amountPesewas']);
        final isCredit = transaction['action'] == 'deposit';
        return [
          date == null ? 'Pending' : _format(date),
          transaction['type']?.toString() ??
              transaction['action']?.toString() ??
              'Transaction',
          isCredit ? '' : (amount / 100).toStringAsFixed(2),
          isCredit ? (amount / 100).toStringAsFixed(2) : '',
          transaction['status']?.toString() ?? 'Pending',
        ];
      }),
    ];
    await Share.share(
      const ListToCsvConverter().convert(rows),
      subject: 'G-Value account statement',
    );
  }

  Future<void> _pickDate(bool start) async {
    final date = await showDatePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDate:
          start ? _startDate ?? DateTime.now() : _endDate ?? DateTime.now(),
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

  String _formatMoney(int pesewas) =>
      'GH₵ ${(pesewas / 100).toStringAsFixed(2)}';

  String _format(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
}
