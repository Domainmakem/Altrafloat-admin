import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

Future<bool> _securityRecordsAdminCheck() async {
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) return false;
  final token = await user.getIdTokenResult(true);
  return token.claims?['admin'] == true;
}

String _securityRecordsDate(dynamic value) {
  if (value is Timestamp) return value.toDate().toLocal().toString();
  return 'Date unavailable';
}

class SecurityAuditLogsPage extends StatelessWidget {
  const SecurityAuditLogsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _securityRecordsAdminCheck(),
      builder: (context, admin) {
        if (admin.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (admin.data != true) {
          return const Center(child: Text('Admin permission is required.'));
        }

        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('accountSecurityAudit')
              .orderBy('performedAt', descending: true)
              .limit(200)
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const Text(
                'Unable to load security audit records. Check Admin access and Firestore Rules.',
              );
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            final records = snapshot.data!.docs;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Security Audit Logs',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 6),
                const Text(
                  'Recent account security changes. Records are displayed read-only.',
                ),
                const SizedBox(height: 16),
                if (records.isEmpty)
                  const Text('No security audit events have been recorded.')
                else
                  ...records.map((doc) {
                    final data = doc.data();
                    final locked = data['action'] == 'account_locked';
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        leading: Icon(
                          locked ? Icons.lock : Icons.lock_open,
                          color: locked ? Colors.red : Colors.green,
                        ),
                        title: Text(
                          locked ? 'Account locked' : 'Account unlocked',
                        ),
                        subtitle: Text(
                          '${data['username'] ?? 'Unknown account'} · '
                          '${data['role'] ?? 'Unknown role'}\n'
                          'Registration ID: ${data['registrationId'] ?? 'Not provided'}\n'
                          'Reason: ${data['reason'] ?? 'Not provided'}\n'
                          'Admin: ${data['performedByEmail'] ?? data['performedBy'] ?? 'Unknown'}\n'
                          'Date: ${_securityRecordsDate(data['performedAt'])}',
                        ),
                        isThreeLine: true,
                      ),
                    );
                  }),
              ],
            );
          },
        );
      },
    );
  }
}

class SecurityNotificationsPage extends StatelessWidget {
  const SecurityNotificationsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _securityRecordsAdminCheck(),
      builder: (context, admin) {
        if (admin.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (admin.data != true) {
          return const Center(child: Text('Admin permission is required.'));
        }

        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('accountSecurityNotifications')
              .orderBy('createdAt', descending: true)
              .limit(100)
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const Text(
                'Unable to load security notifications. Check Admin access and Firestore Rules.',
              );
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            final notifications = snapshot.data!.docs;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Security Notifications',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 6),
                const Text(
                  'Admin alerts for customer account security changes.',
                ),
                const SizedBox(height: 16),
                if (notifications.isEmpty)
                  const Text('There are no security notifications.')
                else
                  ...notifications.map((doc) {
                    final data = doc.data();
                    final locked = data['eventType'] == 'account_locked';
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        leading: Icon(
                          locked ? Icons.lock : Icons.lock_open,
                          color: locked ? Colors.red : Colors.green,
                        ),
                        title: Text(
                          (data['title'] ?? 'Security notification').toString(),
                        ),
                        subtitle: Text(
                          '${data['body'] ?? ''}\n'
                          '${data['username'] ?? 'Unknown account'} · '
                          '${data['role'] ?? 'Unknown role'}\n'
                          'Registration ID: ${data['registrationId'] ?? 'Not provided'}\n'
                          'Date: ${_securityRecordsDate(data['createdAt'])}',
                        ),
                        isThreeLine: true,
                        trailing: Icon(
                          data['isRead'] == true
                              ? Icons.mark_email_read_outlined
                              : Icons.mark_email_unread_outlined,
                        ),
                      ),
                    );
                  }),
              ],
            );
          },
        );
      },
    );
  }
}
