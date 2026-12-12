import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../../core/theme/app_theme.dart';
import '../../finance/data/product_catalog.dart';
import '../data/member_id.dart';

class _MemberIdAssignmentFailure implements Exception {
  const _MemberIdAssignmentFailure(this.message);

  final String message;
}

final Uri _adminBackendBaseUri = Uri.parse(
  '${const String.fromEnvironment(
    'BACKEND_URL',
    defaultValue: 'https://g-value-backend.vercel.app/api',
  ).replaceFirst(RegExp(r'/+$'), '')}/',
);

String _safeFirebaseErrorMessage(Object error) {
  if (error is FirebaseException) {
    final message = error.message?.trim();
    return '${error.code}${message == null || message.isEmpty ? '' : ' - $message'}';
  }
  return error.toString();
}

class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Admin Dashboard'),
          bottom: const TabBar(
            isScrollable: true,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            indicatorColor: Colors.white,
            tabs: [
              Tab(text: 'Requests'),
              Tab(text: 'Approved Users'),
              Tab(text: 'Admins'),
              Tab(text: 'Products'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            _AdminRequestsTab(),
            _UsersTab(),
            _AdminsTab(),
            _ProductsTab(),
          ],
        ),
      ),
    );
  }
}

class _ProductsTab extends StatefulWidget {
  const _ProductsTab();

  @override
  State<_ProductsTab> createState() => _ProductsTabState();
}

class _ProductsTabState extends State<_ProductsTab> {
  @override
  void initState() {
    super.initState();
    ProductCatalog.seedDefaults();
  }

  Future<void> _editProduct(
    String collection,
    QueryDocumentSnapshot<Map<String, dynamic>>? doc,
  ) async {
    final data = doc?.data() ?? <String, dynamic>{};
    final name = TextEditingController(
      text: data['name']?.toString() ??
          (collection == 'loanProducts'
              ? 'Business Loan'
              : 'Fixed Deposit Investment'),
    );
    final rate = TextEditingController(
      text: data['interestRate']?.toString() ?? '10',
    );
    final type = TextEditingController(
      text: data['interestType']?.toString() ?? 'Flat',
    );
    final duration = TextEditingController(
      text: data['duration']?.toString() ??
          (collection == 'loanProducts' ? '13 + 1 week' : '12 months'),
    );
    final security = TextEditingController(
      text: data['securityDeposit']?.toString() ?? '0',
    );
    final fee = TextEditingController(
      text: data['processingFee']?.toString() ?? '0',
    );
    final min = TextEditingController(
      text: data['minAmount']?.toString() ?? '1000',
    );
    final max = TextEditingController(
      text: data['maxAmount']?.toString() ?? '10000',
    );
    var active = data['isActive'] as bool? ?? true;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (_, setDialogState) => AlertDialog(
          title: Text(doc == null ? 'Add Product' : 'Edit Product'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: name,
                  decoration: const InputDecoration(labelText: 'Name'),
                ),
                TextField(
                  controller: rate,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Interest Rate'),
                ),
                TextField(
                  controller: type,
                  decoration: const InputDecoration(labelText: 'Interest Type'),
                ),
                TextField(
                  controller: duration,
                  decoration: const InputDecoration(labelText: 'Duration'),
                ),
                TextField(
                  controller: security,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Security Deposit',
                  ),
                ),
                TextField(
                  controller: fee,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Processing Fee',
                  ),
                ),
                TextField(
                  controller: min,
                  keyboardType: TextInputType.number,
                  decoration:
                      const InputDecoration(labelText: 'Minimum Amount'),
                ),
                TextField(
                  controller: max,
                  keyboardType: TextInputType.number,
                  decoration:
                      const InputDecoration(labelText: 'Maximum Amount'),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: active,
                  title: const Text('Active'),
                  onChanged: (value) => setDialogState(() => active = value),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                final ref = doc?.reference ??
                    FirebaseFirestore.instance.collection(collection).doc();
                await ref.set({
                  'name': name.text.trim(),
                  'interestRate': num.tryParse(rate.text) ?? 0,
                  'interestType': type.text.trim(),
                  'duration': duration.text.trim(),
                  'securityDeposit': num.tryParse(security.text) ?? 0,
                  'processingFee': num.tryParse(fee.text) ?? 0,
                  'minAmount': num.tryParse(min.text) ?? 0,
                  'maxAmount': num.tryParse(max.text) ?? 0,
                  'isActive': active,
                  'tier': data['tier']?.toString() ?? 'Active Tier',
                  'updatedAt': FieldValue.serverTimestamp(),
                });
                if (dialogContext.mounted) Navigator.pop(dialogContext);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _productList(String collection, String title) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection(collection).snapshots(),
      builder: (context, snapshot) {
        final docs = snapshot.data?.docs ?? [];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      color: AppColors.navy,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Add Product',
                  onPressed: () => _editProduct(collection, null),
                  icon: const Icon(Icons.add, color: AppColors.navy),
                ),
              ],
            ),
            for (final doc in docs)
              Card(
                child: ListTile(
                  title: Text(doc.data()['name']?.toString() ?? title),
                  subtitle: Text(
                    'Rate: ${doc.data()['interestRate'] ?? 0}%  '
                    'Duration: ${doc.data()['duration'] ?? ''}\n'
                    'Active: ${doc.data()['isActive'] == true ? 'Yes' : 'No'}',
                  ),
                  trailing: IconButton(
                    tooltip: 'Edit',
                    icon: const Icon(Icons.edit, color: AppColors.navy),
                    onPressed: () => _editProduct(collection, doc),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ElevatedButton(
          onPressed: () async {
            await ProductCatalog.seedDefaults();
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Default products seeded')),
              );
            }
          },
          child: const Text('Seed Default Products'),
        ),
        const SizedBox(height: 12),
        _productList('loanProducts', 'Loan Products'),
        const SizedBox(height: 12),
        _productList('investmentProducts', 'Investment Products'),
      ],
    );
  }
}

class _UsersTab extends StatefulWidget {
  const _UsersTab();

  @override
  State<_UsersTab> createState() => _UsersTabState();
}

class _UsersTabState extends State<_UsersTab> {
  final Set<String> _assigning = {};

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('users').snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final docs = snapshot.data!.docs.where((doc) {
          final data = doc.data();
          return data['kycStatus'] == 'approved' && data['role'] != 'admin';
        }).toList();
        if (docs.isEmpty) {
          return const Center(child: Text('No users'));
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: docs.length,
          itemBuilder: (context, index) {
            final data = docs[index].data();
            final memberId = data['memberId']?.toString();
            return Card(
              child: ListTile(
                leading: const CircleAvatar(
                  backgroundColor: AppColors.blue,
                  child: Icon(Icons.person, color: Colors.white),
                ),
                title: Text(data['fullName']?.toString() ?? 'Member'),
                subtitle: Text(
                  '${data['phone']?.toString() ?? ''}\n'
                  'Member ID: ${memberId == null || memberId.isEmpty ? 'Not assigned' : memberId}',
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(data['kycStatus']?.toString() ?? 'pending'),
                    IconButton(
                      tooltip: 'Assign Member ID',
                      icon: const Icon(Icons.badge_outlined),
                      onPressed: _assigning.contains(docs[index].id)
                          ? null
                          : () => _assignMemberId(context, docs[index]),
                    ),
                  ],
                ),
                isThreeLine: true,
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _assignMemberId(
    BuildContext context,
    QueryDocumentSnapshot<Map<String, dynamic>> member,
  ) async {
    final controller = TextEditingController(
      text: member.data()['memberId']?.toString() ?? '',
    );
    try {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) {
          var saving = false;
          return StatefulBuilder(
            builder: (dialogContext, setDialogState) => AlertDialog(
              title: const Text('Assign Member ID'),
              content: TextField(
                controller: controller,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                  labelText: 'Member ID',
                  helperText: 'Use letters, numbers, and hyphens.',
                ),
              ),
              actions: [
                TextButton(
                  onPressed: saving ? null : () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: saving
                      ? null
                      : () async {
                          final typedId = controller.text.trim();
                          debugPrint('SAVE CLICKED id=$typedId');
                          setDialogState(() => saving = true);
                          setState(() => _assigning.add(member.id));
                          try {
                            await assignMemberId(member, typedId);
                            debugPrint('SAVE DONE');
                            if (!dialogContext.mounted) return;
                            Navigator.pop(dialogContext);
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Member ${normalizeMemberId(typedId)} approved.',
                                  ),
                                ),
                              );
                            }
                          } on _MemberIdAssignmentFailure catch (error, stack) {
                            debugPrint(
                              'ASSIGN ORIGINAL ERROR: ${error.toString()} '
                              'stack: $stack',
                            );
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(error.message)),
                              );
                            }
                          } on FirebaseException catch (error, stack) {
                            debugPrint(
                              'ASSIGN ORIGINAL ERROR: ${error.toString()} '
                              'stack: $stack',
                            );
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content:
                                      Text(_safeFirebaseErrorMessage(error)),
                                ),
                              );
                            }
                          } catch (error, stack) {
                            debugPrint(
                              'ASSIGN ORIGINAL ERROR: ${error.toString()} '
                              'stack: $stack',
                            );
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                    content:
                                        Text(_safeFirebaseErrorMessage(error))),
                              );
                            }
                          } finally {
                            if (mounted) {
                              setState(() => _assigning.remove(member.id));
                            }
                            if (dialogContext.mounted) {
                              setDialogState(() => saving = false);
                            }
                          }
                        },
                  child: saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Save'),
                ),
              ],
            ),
          );
        },
      );
    } finally {
      controller.dispose();
    }
  }

  Future<void> assignMemberId(
    QueryDocumentSnapshot<Map<String, dynamic>> member,
    String typedId,
  ) async {
    final normalizedMemberId = normalizeMemberId(typedId);
    if (!isValidMemberId(normalizedMemberId)) {
      throw const _MemberIdAssignmentFailure(
        'Enter a valid Member ID (3-64 letters, numbers, or hyphens).',
      );
    }

    final admin = FirebaseAuth.instance.currentUser;
    if (admin == null) {
      throw const _MemberIdAssignmentFailure(
        'Sign in with an administrator account.',
      );
    }

    final headers = <String, String>{'Content-Type': 'application/json'};
    try {
      final appCheckToken = await FirebaseAppCheck.instance.getToken();
      if (appCheckToken != null && appCheckToken.isNotEmpty) {
        headers['X-Firebase-AppCheck'] = appCheckToken;
      }
    } catch (error, stack) {
      debugPrint(
        'App Check unavailable, continuing without token: $error',
      );
      debugPrint('App Check token acquisition stack: $stack');
    }

    final idToken = await admin.getIdToken();
    if (idToken != null && idToken.isNotEmpty) {
      headers['Authorization'] = 'Bearer $idToken';
    }

    final response = await http
        .post(
          _adminBackendBaseUri.resolve('admin/approve-member'),
          headers: headers,
          body: jsonEncode({
            'requestId': member.id,
            'memberId': normalizedMemberId,
            'requestEmail': member.data()['email']?.toString().trim() ?? '',
            'adminEmail': admin.email ?? '',
          }),
        )
        .timeout(const Duration(seconds: 20));

    if (response.statusCode != 200) {
      throw _MemberIdAssignmentFailure(response.body);
    }
  }
}

class _AdminRequestsTab extends StatelessWidget {
  const _AdminRequestsTab();

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Column(
        children: [
          const TabBar(
            labelColor: AppColors.navy,
            unselectedLabelColor: AppColors.grey,
            indicatorColor: AppColors.navy,
            tabs: [
              Tab(text: 'Login Requests'),
              Tab(text: 'Withdrawals'),
              Tab(text: 'Bill Requests'),
            ],
          ),
          const Expanded(
            child: TabBarView(
              children: [
                _LoginRequestsTab(),
                _WithdrawalRequestsTab(),
                _BillRequestsTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WithdrawalRequestsTab extends StatelessWidget {
  const _WithdrawalRequestsTab();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream:
          FirebaseFirestore.instance.collection('loanWithdrawals').snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final docs = snapshot.data!.docs;
        if (docs.isEmpty) {
          return const Center(child: Text('No withdrawal requests'));
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: docs.length,
          itemBuilder: (_, index) {
            final doc = docs[index];
            final data = doc.data();
            final status = data['status']?.toString() ?? 'Pending';
            return Card(
              child: ListTile(
                title: Text(
                  'GHS ${((data['amount'] is num ? data['amount'] as num : 0).toDouble()).toStringAsFixed(2)}',
                ),
                subtitle: Text(
                  '${data['destination'] ?? ''}\n'
                  'Loan: ${data['loanId'] ?? ''}\n'
                  'Status: $status',
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _BillRequestsTab extends StatelessWidget {
  const _BillRequestsTab();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('billPaymentRequests')
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final docs = snapshot.data!.docs;
        if (docs.isEmpty) {
          return const Center(child: Text('No bill payment requests'));
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: docs.length,
          itemBuilder: (_, index) {
            final doc = docs[index];
            final data = doc.data();
            final status = data['status']?.toString() ?? 'Pending';
            return Card(
              child: ListTile(
                title: Text(data['biller']?.toString() ?? 'Bill Payment'),
                subtitle: Text(
                  '${data['accountOrMeter'] ?? ''}\n'
                  'GHS ${((data['amount'] is num ? data['amount'] as num : 0).toDouble()).toStringAsFixed(2)}\n'
                  'Status: $status',
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _LoginRequestsTab extends StatefulWidget {
  const _LoginRequestsTab();

  @override
  State<_LoginRequestsTab> createState() => _LoginRequestsTabState();
}

class _LoginRequestsTabState extends State<_LoginRequestsTab> {
  Future<void> _assignRequest(
    QueryDocumentSnapshot<Map<String, dynamic>> request,
  ) async {
    final data = request.data();
    final controller = TextEditingController(
      text: data['memberId']?.toString() ?? '',
    );
    try {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) {
          var saving = false;
          return StatefulBuilder(
            builder: (dialogContext, setDialogState) => AlertDialog(
              title: const Text('Assign Member ID'),
              content: TextField(
                controller: controller,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(labelText: 'Member ID'),
              ),
              actions: [
                TextButton(
                  onPressed: saving ? null : () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: saving
                      ? null
                      : () async {
                          final memberId = normalizeMemberId(controller.text);
                          if (!isValidMemberId(memberId)) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Enter a valid Member ID.',
                                ),
                              ),
                            );
                            return;
                          }
                          setDialogState(() => saving = true);
                          try {
                            final admin = FirebaseAuth.instance.currentUser;
                            if (admin == null) {
                              throw const _MemberIdAssignmentFailure(
                                'Sign in with an administrator account.',
                              );
                            }
                            final headers = <String, String>{
                              'Content-Type': 'application/json',
                            };
                            try {
                              final appCheckToken =
                                  await FirebaseAppCheck.instance.getToken();
                              if (appCheckToken != null &&
                                  appCheckToken.isNotEmpty) {
                                headers['X-Firebase-AppCheck'] = appCheckToken;
                              }
                            } catch (_) {}
                            final idToken = await admin.getIdToken();
                            if (idToken != null && idToken.isNotEmpty) {
                              headers['Authorization'] = 'Bearer $idToken';
                            }
                            final response = await http.post(
                              _adminBackendBaseUri.resolve(
                                'admin/approve-member',
                              ),
                              headers: headers,
                              body: jsonEncode({
                                'requestId': request.id,
                                'requestEmail':
                                    data['email']?.toString().trim() ?? '',
                                'memberId': memberId,
                                'adminEmail': admin.email ?? '',
                              }),
                            );
                            if (response.statusCode != 200) {
                              throw _MemberIdAssignmentFailure(response.body);
                            }
                            if (!dialogContext.mounted) return;
                            Navigator.pop(dialogContext);
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Member $memberId approved.',
                                  ),
                                ),
                              );
                            }
                          } on _MemberIdAssignmentFailure catch (error) {
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(error.message)),
                              );
                            }
                          } catch (error) {
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(error.toString()),
                                ),
                              );
                            }
                          } finally {
                            if (dialogContext.mounted) {
                              setDialogState(() => saving = false);
                            }
                          }
                        },
                  child: saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Approve'),
                ),
              ],
            ),
          );
        },
      );
    } finally {
      controller.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('loginAccessRequests')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Text('Could not load login requests: ${snapshot.error}'),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final docs = snapshot.data!.docs;
        if (docs.isEmpty) {
          return const Center(child: Text('No login requests'));
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: docs.length,
          itemBuilder: (context, index) {
            final doc = docs[index];
            final data = doc.data();
            final status = data['status']?.toString() ?? 'pending';
            final memberId = data['memberId']?.toString();
            return Card(
              child: ListTile(
                title: Text(data['fullName']?.toString() ?? 'Member'),
                subtitle: Text(
                  '${data['email']?.toString() ?? ''}\n'
                  '${data['phone']?.toString() ?? ''}\n'
                  '${data['branch']?.toString() ?? ''}\n'
                  'Status: $status'
                  '${memberId == null || memberId.isEmpty ? '' : '\nMember ID: $memberId'}',
                ),
                isThreeLine: false,
                trailing: status == 'pending'
                    ? Wrap(
                        spacing: 4,
                        children: [
                          IconButton(
                            tooltip: 'Assign Member ID',
                            icon: const Icon(
                              Icons.badge_outlined,
                              color: Colors.green,
                            ),
                            onPressed: () => _assignRequest(doc),
                          ),
                          IconButton(
                            tooltip: 'Reject',
                            icon: const Icon(
                              Icons.close,
                              color: Colors.red,
                            ),
                            onPressed: () async {
                              await doc.reference.update({
                                'status': 'rejected',
                              });
                            },
                          ),
                        ],
                      )
                    : null,
              ),
            );
          },
        );
      },
    );
  }
}

class _AdminsTab extends StatelessWidget {
  const _AdminsTab();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('users').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
              child: Text('Could not load admins: ${snapshot.error}'));
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final admins = snapshot.data!.docs.where((doc) {
          final role = doc.data()['role']?.toString();
          return role == 'admin' ||
              role == 'branchOfficer' ||
              role == 'superAdmin';
        }).toList();
        if (admins.isEmpty) {
          return const Center(child: Text('No admins'));
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: admins.length,
          itemBuilder: (_, index) {
            final data = admins[index].data();
            return Card(
              child: ListTile(
                leading: const CircleAvatar(
                  backgroundColor: AppColors.navy,
                  child: Icon(Icons.admin_panel_settings, color: Colors.white),
                ),
                title: Text(data['fullName']?.toString() ?? 'Admin'),
                subtitle: Text(
                  '${data['email']?.toString() ?? ''}\n'
                  'Role: ${data['role']?.toString() ?? 'admin'}',
                ),
              ),
            );
          },
        );
      },
    );
  }
}
