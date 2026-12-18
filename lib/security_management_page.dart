import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class SecurityManagementPage extends StatefulWidget {
  const SecurityManagementPage({super.key});

  @override
  State<SecurityManagementPage> createState() => _SecurityManagementPageState();
}

class _SecurityManagementPageState extends State<SecurityManagementPage> {
  late final Future<bool> _adminFuture;

  @override
  void initState() {
    super.initState();
    _adminFuture = _isAdmin();
  }

  Future<bool> _isAdmin() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return false;
    final token = await user.getIdTokenResult(true);
    return token.claims?['admin'] == true;
  }

  Future<void> _changeSecurity({
    required QueryDocumentSnapshot<Map<String, dynamic>> account,
    required bool lock,
    required String note,
  }) async {
    final admin = FirebaseAuth.instance.currentUser;
    if (admin == null) throw Exception('Admin session expired.');

    final token = await admin.getIdTokenResult(true);
    if (token.claims?['admin'] != true) {
      throw Exception('Admin permission is required.');
    }

    final db = FirebaseFirestore.instance;
    final userRef = db.collection('users').doc(account.id);
    final securityRef = db.collection('accountSecurity').doc(account.id);
    final availabilityRef = db.collection('loAvailability').doc(account.id);
    final auditRef = db.collection('accountSecurityAudit').doc();
    final notificationRef = db.collection('accountSecurityNotifications').doc();

    await db.runTransaction((transaction) async {
      // Read every required document before performing any writes.
      final userSnapshot = await transaction.get(userRef);

      if (!userSnapshot.exists) {
        throw Exception('The customer account no longer exists.');
      }

      final data = userSnapshot.data()!;
      final role = (data['role'] ?? '').toString();

      if (role != 'Agent' && role != 'Liquidity Officer') {
        throw Exception('Unsupported account role.');
      }

      final availability = role == 'Liquidity Officer'
          ? await transaction.get(availabilityRef)
          : null;

      final rawStatus = data['accountSecurityStatus'];
      final String status;
      if (rawStatus == null) {
        status = 'active'; // Legacy profiles default to active.
      } else if (rawStatus == 'active' || rawStatus == 'locked') {
        status = rawStatus as String;
      } else {
        throw Exception(
          'The account has an invalid security status. Manual review is required.',
        );
      }

      if (lock && status != 'active') {
        throw Exception('This account is not currently active.');
      }
      if (!lock && status != 'locked') {
        throw Exception('This account is not currently locked.');
      }

      final username = (data['username'] ?? 'Unknown').toString();
      final accountId = (data['id'] ?? '').toString();
      final now = FieldValue.serverTimestamp();

      final securityData = <String, dynamic>{
        'uid': account.id,
        'role': role,
        'status': lock ? 'locked' : 'active',
        'updatedAt': now,
      };

      if (lock) {
        securityData.addAll({
          'reason': note,
          'lockReasonDetails': note,
          'lockedBy': admin.uid,
          'lockedByEmail': admin.email ?? '',
          'lockedAt': now,
          'unlockedBy': FieldValue.delete(),
          'unlockedByEmail': FieldValue.delete(),
          'unlockedAt': FieldValue.delete(),
          'resolutionNote': FieldValue.delete(),
        });
      } else {
        securityData.addAll({
          'unlockedBy': admin.uid,
          'unlockedByEmail': admin.email ?? '',
          'unlockedAt': now,
          'resolutionNote': note,
          'reason': FieldValue.delete(),
          'lockReasonDetails': FieldValue.delete(),
          'lockedBy': FieldValue.delete(),
          'lockedByEmail': FieldValue.delete(),
          'lockedAt': FieldValue.delete(),
        });
      }

      // Enforcement status is stored on the user profile. Do not modify
      // the independent account approval field.
      transaction.update(userRef, {
        'accountSecurityStatus': lock ? 'locked' : 'active',
      });

      // A locked LO must no longer appear as available. The availability
      // document is updated only if it already exists.
      if (lock &&
          role == 'Liquidity Officer' &&
          availability != null &&
          availability.exists) {
        transaction.update(availabilityRef, {
          'available': false,
          'updatedAt': now,
        });
      }

      transaction.set(securityRef, securityData, SetOptions(merge: true));

      transaction.set(auditRef, {
        'uid': account.id,
        'username': username,
        'registrationId': accountId,
        'role': role,
        'action': lock ? 'account_locked' : 'account_unlocked',
        'reason': note,
        'performedBy': admin.uid,
        'performedByEmail': admin.email ?? '',
        'performedAt': now,
      });

      transaction.set(notificationRef, {
        'uid': account.id,
        'username': username,
        'registrationId': accountId,
        'role': role,
        'eventType': lock ? 'account_locked' : 'account_unlocked',
        'title': lock ? 'Customer account locked' : 'Customer account unlocked',
        'body':
            role +
            ' account ' +
            username +
            (lock ? ' was locked by an Admin.' : ' was unlocked by an Admin.'),
        'createdBy': admin.uid,
        'createdByEmail': admin.email ?? '',
        'createdAt': now,
        'isRead': false,
      });
    });
  }

  Future<void> _showChangeDialog(
    BuildContext context,
    QueryDocumentSnapshot<Map<String, dynamic>> account,
    bool lock,
  ) async {
    final controller = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final note = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(lock ? 'Lock customer account' : 'Unlock customer account'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: controller,
            minLines: 2,
            maxLines: 4,
            decoration: InputDecoration(
              labelText: lock ? 'Reason for locking' : 'Resolution note',
              border: const OutlineInputBorder(),
            ),
            validator: (value) {
              if (value == null || value.trim().length < 5) {
                return 'Enter at least 5 characters.';
              }
              return null;
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(dialogContext, controller.text.trim());
              }
            },
            child: Text(lock ? 'Lock account' : 'Unlock account'),
          ),
        ],
      ),
    );

    controller.dispose();
    if (note == null || !context.mounted) return;

    try {
      if (!await _isAdmin()) {
        throw Exception('Admin permission is required.');
      }

      await _changeSecurity(account: account, lock: lock, note: note);

      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            lock ? 'Security lock recorded.' : 'Security lock removed.',
          ),
        ),
      );
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Security update failed: ' + error.toString())),
      );
    }
  }

  Widget _accountCard(
    BuildContext context,
    QueryDocumentSnapshot<Map<String, dynamic>> account,
  ) {
    final data = account.data();
    final role = (data['role'] ?? 'Unknown').toString();
    final username = (data['username'] ?? 'Unnamed account').toString();
    final email = (data['email'] ?? '').toString();

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(account.id)
          .snapshots(),
      builder: (context, profileSnapshot) {
        final profile = profileSnapshot.data?.data();
        final rawStatus = profile?['accountSecurityStatus'];
        final bool statusValid =
            rawStatus == null || rawStatus == 'active' || rawStatus == 'locked';
        final bool locked = rawStatus == 'locked';
        final bool profileReady =
            profileSnapshot.hasData &&
            profileSnapshot.data!.exists &&
            statusValid &&
            !profileSnapshot.hasError;

        return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('accountSecurity')
              .doc(account.id)
              .snapshots(),
          builder: (context, securitySnapshot) {
            final security = securitySnapshot.data?.data();
            final reason = (security?['reason'] ?? '').toString();
            final securityReady =
                securitySnapshot.hasData && !securitySnapshot.hasError;

            final loading =
                profileSnapshot.connectionState == ConnectionState.waiting ||
                securitySnapshot.connectionState == ConnectionState.waiting;

            String statusText;
            if (profileSnapshot.hasError || securitySnapshot.hasError) {
              statusText = 'Security status unavailable';
            } else if (!profileSnapshot.hasData) {
              statusText = 'Loading security status...';
            } else if (!profileSnapshot.data!.exists) {
              statusText = 'Account profile not found';
            } else if (!statusValid) {
              statusText = 'Invalid security status — action blocked';
            } else if (locked) {
              statusText = 'Security status: Locked';
            } else {
              statusText = 'Security status: Active';
            }

            final canChange = profileReady && securityReady && !loading;

            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      username,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 5),
                    Text(role),
                    Text(
                      'Registration ID: ' +
                          (data['id'] ?? 'Not provided').toString(),
                    ),
                    if (email.isNotEmpty) Text(email),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Icon(
                          locked && profileReady ? Icons.lock : Icons.lock_open,
                          size: 18,
                          color: locked && profileReady
                              ? Colors.red
                              : Colors.green,
                        ),
                        const SizedBox(width: 7),
                        Expanded(child: Text(statusText)),
                      ],
                    ),
                    if (locked && profileReady && reason.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text('Lock reason: ' + reason),
                    ],
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerRight,
                      child: OutlinedButton.icon(
                        onPressed: canChange
                            ? () => _showChangeDialog(context, account, !locked)
                            : null,
                        icon: Icon(locked ? Icons.lock_open : Icons.lock),
                        label: Text(locked ? 'Unlock account' : 'Lock account'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _adminFuture,
      builder: (context, adminSnapshot) {
        if (adminSnapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (adminSnapshot.data != true) {
          return const Center(child: Text('Admin permission is required.'));
        }

        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance.collection('users').snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(
                child: Text(
                  'Could not load accounts: ' + snapshot.error.toString(),
                ),
              );
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            final accounts = snapshot.data!.docs.where((doc) {
              final role = (doc.data()['role'] ?? '').toString();
              return role == 'Agent' || role == 'Liquidity Officer';
            }).toList();

            return ListView(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  'Account Security Management',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                const Text(
                  'Manage security locks separately from account authorization. '
                  'A security lock does not change the account approval status.',
                ),
                const SizedBox(height: 16),
                if (accounts.isEmpty) const Text('No customer accounts found.'),
                ...accounts.map((account) => _accountCard(context, account)),
              ],
            );
          },
        );
      },
    );
  }
}
