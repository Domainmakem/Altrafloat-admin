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
    Map<String, dynamic> report,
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

      final requestId = report['requestId'];
      if (requestId is! String || requestId.isEmpty) {
        throw StateError('Invalid request ID.');
      }

      final db = FirebaseFirestore.instance;
      final batch = db.batch();

      batch.update(db.collection('conversationReports').doc(reportId), {
        'status': newStatus,
        'reviewedBy': uid,
        'reviewedAt': FieldValue.serverTimestamp(),
        'resolution': notes,
      });

      if (newStatus == 'resolved' || newStatus == 'dismissed') {
        final markerRef = db.collection('moderationAccess').doc(requestId);
        final markerSnapshot = await markerRef.get();

        if (!markerSnapshot.exists) {
          throw StateError('Moderation marker is missing. No changes made.');
        }

        final marker = markerSnapshot.data()!;
        final count = marker['activeCount'];

        if (marker['active'] != true || count is! int || count <= 0) {
          throw StateError('Moderation marker is not active. No changes made.');
        }

        final remaining = count - 1;
        batch.update(markerRef, {
          'activeCount': remaining,
          'active': remaining > 0,
          'lastReportId': reportId,
          'lastAction': 'report_closed',
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }

      await batch.commit();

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

    final createdAt = report['createdAt'];
    final date = createdAt is Timestamp
        ? createdAt.toDate().toLocal().toString()
        : 'Date unavailable';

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
            detail('Reporter', report['reporterUid']),
            detail('Reported user', report['reportedUid']),
            detail('Reason', report['reason']),
            if (report['messageId'] != null)
              detail('Message ID', report['messageId']),
            detail('Submitted', date),
            const SizedBox(height: 8),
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
                          : () => reviewReport(id, report, 'reviewed'),
                      child: const Text('Mark reviewed'),
                    ),
                  FilledButton(
                    onPressed: working
                        ? null
                        : () => reviewReport(id, report, 'resolved'),
                    child: const Text('Resolve'),
                  ),
                  OutlinedButton(
                    onPressed: working
                        ? null
                        : () => reviewReport(id, report, 'dismissed'),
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
