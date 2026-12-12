import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../core/auth/user_roles.dart';
import '../../../core/theme/app_theme.dart';
import '../data/member_id.dart';

class _MemberIdAssignmentFailure implements Exception {
  const _MemberIdAssignmentFailure(this.message);

  final String message;
}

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
            tabs: [
              Tab(text: 'Users'),
              Tab(text: 'KYC'),
              Tab(text: 'Loans'),
              Tab(text: 'Transactions'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            _UsersTab(),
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
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Member ID assigned.'),
                                ),
                              );
                            }
                          } on _MemberIdAssignmentFailure catch (error, stack) {
                            debugPrint(
                              'ASSIGN ORIGINAL ERROR: ${error.toString()} '
                              'stack: $stack',
                            );
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(error.message)),
                              );
                            }
                          } on FirebaseException catch (error, stack) {
                            debugPrint(
                              'ASSIGN ORIGINAL ERROR: ${error.toString()} '
                              'stack: $stack',
                            );
                            if (context.mounted) {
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

    final adminUid = FirebaseAuth.instance.currentUser?.uid;
    if (adminUid == null) {
      throw const _MemberIdAssignmentFailure(
        'Sign in with an administrator account.',
      );
    }

    final firestore = FirebaseFirestore.instance;
    final adminRef = firestore.collection('users').doc(adminUid);
    final memberRef = firestore.collection('users').doc(member.id);
    final newMappingRef = firestore
        .collection('memberIds')
        .doc(memberIdMappingKey(normalizedMemberId));
    final memberData = {
      'memberId': normalizedMemberId,
      'kycStatus': 'approved',
    };

    await firestore.runTransaction<void>((transaction) async {
      final adminProfile = await transaction.get(adminRef);
      if (!hasAdminRole(adminProfile.data()?['role'])) {
        throw const _MemberIdAssignmentFailure(
          'Administrator access is required.',
        );
      }

      final memberProfile = await transaction.get(memberRef);
      if (!memberProfile.exists ||
          memberProfile.data()?['role'] != 'customer') {
        throw const _MemberIdAssignmentFailure('Member account not found.');
      }

      final currentMemberId =
          memberProfile.data()?['memberId']?.toString().trim() ?? '';
      final currentMappingRef = currentMemberId.isEmpty
          ? null
          : firestore
              .collection('memberIds')
              .doc(memberIdMappingKey(currentMemberId));
      final newMapping = await transaction.get(newMappingRef);
      DocumentSnapshot<Map<String, dynamic>>? currentMapping;
      if (currentMappingRef != null && currentMemberId != normalizedMemberId) {
        currentMapping = await transaction.get(currentMappingRef);
      }

      if (newMapping.exists && newMapping.data()?['uid'] != member.id) {
        throw const _MemberIdAssignmentFailure(
          'That Member ID is already assigned.',
        );
      }

      if (currentMappingRef != null &&
          currentMemberId != normalizedMemberId &&
          currentMapping?.data()?['uid'] == member.id) {
        transaction.delete(currentMappingRef);
      }
      final mappingData = {
        'uid': member.id,
        'assignedAt': FieldValue.serverTimestamp(),
        'assignedBy': adminUid,
      };
      debugPrint(
        'WRITING TO: ${newMappingRef.path} DATA: $mappingData',
      );
      debugPrint('WRITING TO: ${memberRef.path} DATA: $memberData');
      transaction.set(newMappingRef, mappingData);
      transaction.update(memberRef, memberData);
    }).then<void>((_) => debugPrint('WRITE SUCCESS'));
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
