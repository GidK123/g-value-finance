import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../../core/theme/app_theme.dart';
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
      length: 5,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Admin Dashboard'),
          bottom: const TabBar(
            isScrollable: true,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            indicatorColor: Colors.white,
            tabs: [
              Tab(text: 'Users'),
              Tab(text: 'Login Requests'),
              Tab(text: 'KYC'),
              Tab(text: 'Loans'),
              Tab(text: 'Transactions'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            _UsersTab(),
            _LoginRequestsTab(),
            _ApprovalTab(collection: 'users', titleField: 'fullName'),
            _ApprovalTab(collection: 'loans', titleField: 'product'),
            _ApprovalTab(collection: 'transactions', titleField: 'reference'),
          ],
        ),
      ),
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
        final docs = snapshot.data!.docs;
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

class _ApprovalTab extends StatelessWidget {
  const _ApprovalTab({required this.collection, required this.titleField});

  final String collection;
  final String titleField;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection(collection).snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final docs = snapshot.data!.docs;
        if (docs.isEmpty) {
          return const Center(child: Text('No pending records'));
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: docs.length,
          itemBuilder: (context, index) {
            final doc = docs[index];
            final data = doc.data();
            final status = data['status']?.toString() ??
                data['kycStatus']?.toString() ??
                'pending';
            return Card(
              child: ListTile(
                title: Text(data[titleField]?.toString() ?? 'Record'),
                subtitle: Text(status),
                trailing: status == 'pending'
                    ? Wrap(
                        spacing: 4,
                        children: [
                          IconButton(
                            tooltip: 'Approve',
                            icon: const Icon(Icons.check, color: Colors.green),
                            onPressed: () async {
                              try {
                                await doc.reference.update(
                                  collection == 'users'
                                      ? {'kycStatus': 'approved'}
                                      : {'status': 'approved'},
                                );
                              } catch (error, stack) {
                                debugPrint(
                                  'APPROVE ORIGINAL ERROR: ${error.toString()} '
                                  'stack: $stack',
                                );
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                          _safeFirebaseErrorMessage(error)),
                                    ),
                                  );
                                }
                              }
                            },
                          ),
                          IconButton(
                            tooltip: 'Reject',
                            icon: const Icon(Icons.close, color: Colors.red),
                            onPressed: () async {
                              try {
                                await doc.reference.update(
                                  collection == 'users'
                                      ? {'kycStatus': 'rejected'}
                                      : {'status': 'rejected'},
                                );
                              } catch (error, stack) {
                                debugPrint(
                                  'APPROVE ORIGINAL ERROR: ${error.toString()} '
                                  'stack: $stack',
                                );
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                          _safeFirebaseErrorMessage(error)),
                                    ),
                                  );
                                }
                              }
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
