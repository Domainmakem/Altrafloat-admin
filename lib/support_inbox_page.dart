import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class SupportInboxPage extends StatelessWidget {
  const SupportInboxPage({super.key});

  static const navy = Color(0xFF172338);
  static const gold = Color(0xFFC6A45A);

  CollectionReference<Map<String, dynamic>> get _conversations =>
      FirebaseFirestore.instance.collection('supportConversations');

  static String _formatDate(dynamic value) {
    if (value is! Timestamp) return '';
    final date = value.toDate().toLocal();
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Support Inbox',
          style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 5),
        const Text(
          'Messages from Agents and Liquidity Officers.',
          style: TextStyle(color: Colors.black54),
        ),
        const SizedBox(height: 20),
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _conversations
              .orderBy('lastMessageAt', descending: true)
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const Text(
                'Could not load support conversations. '
                'Check Firestore permissions.',
                style: TextStyle(color: Colors.red),
              );
            }

            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            final conversations = snapshot.data!.docs;

            if (conversations.isEmpty) {
              return const Card(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(
                    child: Text('There are no support conversations yet.'),
                  ),
                ),
              );
            }

            return Column(
              children: conversations.map((document) {
                final data = document.data();
                final role = data['role']?.toString() ?? 'User';
                final uid = document.id;
                final preview =
                    data['lastMessage']?.toString() ?? 'No messages yet';
                final status = data['status']?.toString() ?? 'open';
                final date = _formatDate(data['lastMessageAt']);
                final shortUid = uid.length > 16
                    ? '${uid.substring(0, 8)}...${uid.substring(uid.length - 4)}'
                    : uid;

                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    leading: CircleAvatar(
                      backgroundColor: const Color(0xFFE9EEF7),
                      child: Icon(
                        role == 'Agent'
                            ? Icons.person_outline
                            : Icons.account_balance_outlined,
                        color: navy,
                      ),
                    ),
                    title: Text(
                      role,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 5),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'User: $shortUid',
                            style: const TextStyle(
                              fontSize: 11,
                              color: Colors.black54,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            preview,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 5),
                          Text(
                            'Status: $status',
                            style: const TextStyle(
                              fontSize: 11,
                              color: Colors.black54,
                            ),
                          ),
                        ],
                      ),
                    ),
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          date,
                          style: const TextStyle(
                            fontSize: 10,
                            color: Colors.black54,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Icon(Icons.chevron_right),
                      ],
                    ),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => SupportConversationPage(
                            uid: uid,
                            role: role,
                          ),
                        ),
                      );
                    },
                  ),
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }
}

class SupportConversationPage extends StatefulWidget {
  const SupportConversationPage({
    super.key,
    required this.uid,
    required this.role,
  });

  final String uid;
  final String role;

  @override
  State<SupportConversationPage> createState() =>
      _SupportConversationPageState();
}

class _SupportConversationPageState extends State<SupportConversationPage> {
  static const navy = Color(0xFF172338);
  static const gold = Color(0xFFC6A45A);

  final _controller = TextEditingController();
  bool _sending = false;

  DocumentReference<Map<String, dynamic>> get _conversation =>
      FirebaseFirestore.instance
          .collection('supportConversations')
          .doc(widget.uid);

  CollectionReference<Map<String, dynamic>> get _messages =>
      _conversation.collection('messages');

  String _formatTime(dynamic value) {
    if (value is! Timestamp) return '';
    final date = value.toDate().toLocal();
    final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
    final minute = date.minute.toString().padLeft(2, '0');
    return '$hour:$minute ${date.hour < 12 ? 'AM' : 'PM'}';
  }

  Future<void> _sendReply() async {
    final message = _controller.text.trim();
    if (message.isEmpty || _sending) return;

    if (message.length > 4000) return;

    final admin = FirebaseAuth.instance.currentUser;
    if (admin == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Admin session is unavailable.')),
      );
      return;
    }

    setState(() => _sending = true);

    try {
      final messageRef = _messages.doc();
      final batch = FirebaseFirestore.instance.batch();

      batch.set(messageRef, {
        'senderUid': admin.uid,
        'senderRole': 'Admin',
        'text': message,
        'createdAt': FieldValue.serverTimestamp(),
      });

      batch.update(_conversation, {
        'lastMessage': message,
        'lastMessageAt': FieldValue.serverTimestamp(),
        'lastSenderUid': admin.uid,
        'lastMessageId': messageRef.id,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      await batch.commit();

      if (mounted) _controller.clear();
    } on FirebaseException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Reply failed: ${error.code}'),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not send the reply.')),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F5F8),
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: navy,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Support Conversation',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            Text(
              '${widget.role} • ${widget.uid}',
              style: const TextStyle(fontSize: 10, color: Colors.black54),
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _messages.orderBy('createdAt').snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Center(
                    child: Text('Could not load conversation messages.'),
                  );
                }

                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final messages = snapshot.data!.docs;

                if (messages.isEmpty) {
                  return const Center(child: Text('No messages yet.'));
                }

                return ListView.builder(
                  reverse: true,
                  padding: const EdgeInsets.all(14),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final document = messages[messages.length - index - 1];
                    final data = document.data();
                    final isAdmin = data['senderRole'] == 'Admin';
                    final sender =
                        data['senderRole']?.toString() ?? 'User';
                    final text = data['text']?.toString() ?? '';

                    return Align(
                      alignment: isAdmin
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: Container(
                        constraints: BoxConstraints(
                          maxWidth: MediaQuery.of(context).size.width * 0.78,
                        ),
                        margin: const EdgeInsets.symmetric(vertical: 5),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isAdmin ? navy : Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: const Color(0xFFE2E5EA),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isAdmin ? 'AltraFloat Admin' : sender,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: isAdmin ? gold : navy,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              text,
                              style: TextStyle(
                                color: isAdmin ? Colors.white : Colors.black87,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              _formatTime(data['createdAt']),
                              style: TextStyle(
                                fontSize: 10,
                                color: isAdmin
                                    ? Colors.white70
                                    : Colors.black45,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          SafeArea(
            top: false,
            child: Container(
              color: Colors.white,
              padding: const EdgeInsets.all(10),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      minLines: 1,
                      maxLines: 4,
                      maxLength: 4000,
                      decoration: const InputDecoration(
                        hintText: 'Write an Admin reply...',
                        counterText: '',
                        border: OutlineInputBorder(),
                      ),
                      onSubmitted: (_) => _sendReply(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    onPressed: _sending ? null : _sendReply,
                    icon: _sending
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.send),
                    color: navy,
                    tooltip: 'Send reply',
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
