import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class AnnouncementsPage extends StatefulWidget {
  const AnnouncementsPage({super.key});

  @override
  State<AnnouncementsPage> createState() => _AnnouncementsPageState();
}

class _AnnouncementsPageState extends State<AnnouncementsPage> {
  final _title = TextEditingController();
  final _body = TextEditingController();
  String _audience = 'All';
  String? _editingId;
  bool _saving = false;

  CollectionReference<Map<String, dynamic>> get _announcements =>
      FirebaseFirestore.instance.collection('announcements');

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  Future<void> _save({required bool publish}) async {
    final title = _title.text.trim();
    final body = _body.text.trim();
    final user = FirebaseAuth.instance.currentUser;

    if (title.isEmpty || body.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter an announcement title and message.')),
      );
      return;
    }

    if (user == null) return;

    setState(() => _saving = true);
    try {
      final now = FieldValue.serverTimestamp();
      final data = <String, dynamic>{
        'title': title,
        'body': body,
        'audience': _audience,
        'updatedAt': now,
        'updatedBy': user.uid,
        'isActive': publish,
      };

      if (_editingId == null) {
        data['createdAt'] = now;
        data['createdBy'] = user.uid;
      }

      if (publish) data['publishedAt'] = now;

      if (_editingId == null) {
        await _announcements.add(data);
      } else {
        await _announcements.doc(_editingId).set(
          data,
          SetOptions(merge: true),
        );
      }

      _clearForm();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(publish ? 'Announcement published.' : 'Draft saved.')),
        );
      }
    } on FirebaseException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Firestore error: ${e.code} — ${e.message ?? ''}')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _clearForm() {
    _title.clear();
    _body.clear();
    setState(() {
      _editingId = null;
      _audience = 'All';
    });
  }

  void _edit(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    setState(() {
      _editingId = doc.id;
      _title.text = data['title']?.toString() ?? '';
      _body.text = data['body']?.toString() ?? '';
      _audience = ['All', 'Agent', 'Liquidity Officer']
              .contains(data['audience'])
          ? data['audience'] as String
          : 'All';
    });
  }

  Future<void> _toggle(DocumentSnapshot<Map<String, dynamic>> doc) async {
    final data = doc.data() ?? {};
    final active = data['isActive'] == true;
    try {
      await doc.reference.update({
        'isActive': !active,
        'updatedAt': FieldValue.serverTimestamp(),
        'updatedBy': FirebaseAuth.instance.currentUser?.uid,
        if (!active) 'publishedAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Firestore error: ${e.code}')),
        );
      }
    }
  }

  Future<void> _delete(DocumentSnapshot<Map<String, dynamic>> doc) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete announcement?'),
        content: const Text('This announcement will be permanently deleted.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    try {
      await doc.reference.delete();
      if (_editingId == doc.id) _clearForm();
    } on FirebaseException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Firestore error: ${e.code}')),
        );
      }
    }
  }

  String _audienceLabel(String value) => switch (value) {
        'Agent' => 'Agents',
        'Liquidity Officer' => 'Liquidity Officers',
        _ => 'Everyone',
      };

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Announcements',
          style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 5),
        const Text(
          'Create and manage platform announcements.',
          style: TextStyle(color: Colors.black54),
        ),
        const SizedBox(height: 20),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  _editingId == null ? 'New announcement' : 'Edit announcement',
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _title,
                  maxLength: 120,
                  decoration: const InputDecoration(
                    labelText: 'Announcement title',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _body,
                  minLines: 4,
                  maxLines: 8,
                  maxLength: 3000,
                  decoration: const InputDecoration(
                    labelText: 'Announcement message',
                    alignLabelWithHint: true,
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _audience,
                  decoration: const InputDecoration(
                    labelText: 'Audience',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'All', child: Text('Everyone')),
                    DropdownMenuItem(value: 'Agent', child: Text('Agents')),
                    DropdownMenuItem(
                      value: 'Liquidity Officer',
                      child: Text('Liquidity Officers'),
                    ),
                  ],
                  onChanged: _saving
                      ? null
                      : (value) {
                          if (value != null) setState(() => _audience = value);
                        },
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    FilledButton.icon(
                      onPressed: _saving ? null : () => _save(publish: true),
                      icon: const Icon(Icons.campaign_outlined),
                      label: Text(_saving ? 'Saving...' : 'Publish'),
                    ),
                    OutlinedButton(
                      onPressed: _saving ? null : () => _save(publish: false),
                      child: const Text('Save draft'),
                    ),
                    if (_editingId != null)
                      TextButton(
                        onPressed: _saving ? null : _clearForm,
                        child: const Text('Cancel edit'),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 22),
        const Text(
          'Existing announcements',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 10),
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _announcements.orderBy('createdAt', descending: true).snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const Text(
                'Could not load announcements. Check Firestore permissions.',
                style: TextStyle(color: Colors.red),
              );
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final docs = snapshot.data!.docs;
            if (docs.isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(18),
                child: Text('No announcements have been created yet.'),
              );
            }

            return Column(
              children: docs.map((doc) {
                final data = doc.data();
                final active = data['isActive'] == true;
                final title = data['title']?.toString() ?? 'Untitled';
                final body = data['body']?.toString() ?? '';
                final audience = data['audience']?.toString() ?? 'All';

                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                title,
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ),
                            Chip(
                              label: Text(active ? 'Published' : 'Draft'),
                              visualDensity: VisualDensity.compact,
                            ),
                          ],
                        ),
                        Text(_audienceLabel(audience),
                            style: const TextStyle(color: Colors.black54)),
                        const SizedBox(height: 8),
                        Text(body),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 4,
                          children: [
                            TextButton.icon(
                              onPressed: () => _edit(doc),
                              icon: const Icon(Icons.edit_outlined),
                              label: const Text('Edit'),
                            ),
                            TextButton.icon(
                              onPressed: () => _toggle(doc),
                              icon: Icon(active ? Icons.pause : Icons.publish),
                              label: Text(active ? 'Unpublish' : 'Publish'),
                            ),
                            TextButton.icon(
                              onPressed: () => _delete(doc),
                              icon: const Icon(Icons.delete_outline),
                              label: const Text('Delete'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            );
          },
        ),
        const SizedBox(height: 18),
        const Text(
          'Publishing also requires matching admin-only Firestore security rules. '
          'The main app must separately implement an announcements reader.',
          style: TextStyle(fontSize: 12, color: Colors.black54),
        ),
      ],
    );
  }
}
