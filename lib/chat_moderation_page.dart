import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class ChatModerationPage extends StatefulWidget {
  const ChatModerationPage({super.key});

  @override
  State<ChatModerationPage> createState() => _ChatModerationPageState();
}

class _ChatModerationPageState extends State<ChatModerationPage> {
  static const navy = Color(0xFF172338);
  bool working = false;

  Future<String?> askNotes(String action) async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('$action report'),
        content: TextField(
          controller: controller,
          maxLength: 2000,
          maxLines: 4,
          decoration: const InputDecoration(
            labelText: 'Review notes',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final notes = controller.text.trim();
              if (notes.isNotEmpty) Navigator.pop(ctx, notes);
            },
            child: const Text('Continue'),
          ),
        ],
      ),
    );
    controller.dispose();
    return result;
  }

  Future<void> reviewReport(
    String reportId,
    String newStatus,
  ) async {
    if (working) return;

    final action = newStatus == 'reviewed'
        ? 'Mark reviewed'
        : newStatus == 'resolved'
            ? 'Resolve'
            : 'Dismiss';

    final notes = await askNotes(action);
    if (notes == null || !mounted) return;

    setState(() => working = true);

    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) throw StateError('Admin session expired.');

      final db = FirebaseFirestore.instance;
      final reportRef =
          db.collection('conversationReports').doc(reportId);

      await db.runTransaction((transaction) async {
        final reportSnapshot = await transaction.get(reportRef);

        if (!reportSnapshot.exists) {
          throw StateError('Report no longer exists.');
        }

        final currentReport = reportSnapshot.data()!;
        final currentStatus = currentReport['status'];
        final requestId = currentReport['requestId'];

        if (requestId is! String || requestId.isEmpty) {
          throw StateError('Invalid request ID.');
        }

        final allowedTransition =
            (currentStatus == 'pending' &&
                ['reviewed', 'resolved', 'dismissed']
                    .contains(newStatus)) ||
            (currentStatus == 'reviewed' &&
                ['resolved', 'dismissed'].contains(newStatus));

        if (!allowedTransition) {
          throw StateError(
            'This report has already been changed. Refresh the report list.',
          );
        }

        DocumentReference<Map<String, dynamic>>? markerRef;
        DocumentSnapshot<Map<String, dynamic>>? markerSnapshot;
        int? remaining;

        if (newStatus == 'resolved' || newStatus == 'dismissed') {
          markerRef = db.collection('moderationAccess').doc(requestId);
          markerSnapshot = await transaction.get(markerRef);

          if (!markerSnapshot.exists) {
            throw StateError('Moderation marker is missing. No changes made.');
          }

          final marker = markerSnapshot.data()!;
          final count = marker['activeCount'];

          if (marker['active'] != true ||
              count is! int ||
              count <= 0) {
            throw StateError(
              'Moderation marker is not active. No changes made.',
            );
          }

          remaining = count - 1;
        }

        transaction.update(reportRef, {
          'status': newStatus,
          'reviewedBy': uid,
          'reviewedAt': FieldValue.serverTimestamp(),
          'resolution': notes,
        });

        if (markerRef != null && remaining != null) {
          transaction.update(markerRef, {
            'activeCount': remaining,
            'active': remaining > 0,
            'lastReportId': reportId,
            'lastAction': 'report_closed',
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Report $newStatus successfully.')),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not update report: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => working = false);
    }
  }

  Widget reportCard(String id, Map<String, dynamic> report) {
    final status = report['status']?.toString() ?? 'unknown';
    final canReview = status == 'pending' || status == 'reviewed';

    Widget detail(String label, dynamic value) => Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Text('$label: ${value ?? 'Not provided'}'),
    );

    String identity(String nameKey, String roleKey, String uidKey) {
      final name = report[nameKey];
      final role = report[roleKey];

      if (name is String && name.trim().isNotEmpty) {
        return role is String && role.trim().isNotEmpty
            ? '$name ($role)'
            : name;
      }

      return report[uidKey]?.toString() ?? 'Not captured';
    }

    String formattedDate(dynamic value) {
      return value is Timestamp
          ? value.toDate().toLocal().toString()
          : 'Date unavailable';
    }

    final createdAt = report['createdAt'];
    final messageCreatedAt = report['messageCreatedAt'];
    final messageText = report['messageText'];

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.flag_outlined, color: navy),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Report $id',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: navy,
                    ),
                  ),
                ),
                Chip(label: Text(status.toUpperCase())),
              ],
            ),
            detail('Request ID', report['requestId']),
            detail(
              'Reporter',
              identity('reporterName', 'reporterRole', 'reporterUid'),
            ),
            detail('Reporter UID', report['reporterUid']),
            detail(
              'Reported user',
              identity('reportedName', 'reportedRole', 'reportedUid'),
            ),
            detail('Reported user UID', report['reportedUid']),
            detail('Reason', report['reason']),
            detail('Submitted', formattedDate(createdAt)),
            if (report['messageId'] != null)
              detail('Message ID', report['messageId']),
            const SizedBox(height: 12),
            const Text(
              'Reported message',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: Text(
                messageText is String && messageText.isNotEmpty
                    ? messageText
                    : 'Original message not captured on this older report.',
              ),
            ),
            if (messageCreatedAt != null)
              detail('Message sent', formattedDate(messageCreatedAt)),
            const SizedBox(height: 12),
            const Text(
              'Description',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            Text(report['description']?.toString() ?? 'No description'),
            if (report['resolution'] is String) ...[
              const SizedBox(height: 8),
              const Text(
                'Review notes',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              Text(report['resolution']),
            ],
            if (canReview) ...[
              const Divider(height: 24),
              Wrap(
                spacing: 8,
                children: [
                  if (status == 'pending')
                    OutlinedButton(
                      onPressed: working
                          ? null
                          : () => reviewReport(id, 'reviewed'),
                      child: const Text('Mark reviewed'),
                    ),
                  FilledButton(
                    onPressed: working
                        ? null
                        : () => reviewReport(id, 'resolved'),
                    child: const Text('Resolve'),
                  ),
                  OutlinedButton(
                    onPressed: working
                        ? null
                        : () => reviewReport(id, 'dismissed'),
                    child: const Text('Dismiss'),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final query = FirebaseFirestore.instance
        .collection('conversationReports')
        .orderBy('createdAt', descending: true);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Chat Moderation',
          style: TextStyle(
            fontSize: 23,
            fontWeight: FontWeight.bold,
            color: navy,
          ),
        ),
        const SizedBox(height: 5),
        const Text('Review reports submitted by Agents and Liquidity Officers.'),
        const SizedBox(height: 18),
        if (working) const LinearProgressIndicator(),
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: query.snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Text('Could not load reports: ${snapshot.error}');
            }
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            final docs = snapshot.data?.docs ?? [];
            if (docs.isEmpty) {
              return const Card(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: Center(child: Text('There are no reports yet.')),
                ),
              );
            }

            return Column(
              children: docs.map((doc) => reportCard(doc.id, doc.data())).toList(),
            );
          },
        ),
      ],
    );
  }
}
