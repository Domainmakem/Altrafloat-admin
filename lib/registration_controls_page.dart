import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class RegistrationControlsPage extends StatelessWidget {
  const RegistrationControlsPage({super.key});

  static const navy = Color(0xFF172338);
  static const muted = Color(0xFF788397);
  static const gold = Color(0xFFC6A45A);

  Future<void> _changeAuthorization(
    BuildContext context,
    DocumentSnapshot<Map<String, dynamic>> document,
    bool authorize,
  ) async {
    final data = document.data() ?? {};
    final username = data['username'] is String
        ? data['username'] as String
        : 'this account';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(authorize ? 'Approve account?' : 'Revoke authorization?'),
        content: Text(
          authorize
              ? 'Approve $username? This will authorize the account.'
              : 'Revoke authorization for $username? The account and registration ID will remain.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(authorize ? 'Approve' : 'Revoke'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      // Change only this field. Never delete the account or registration ID.
      await document.reference.update({'authorized': authorize});

      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            authorize
                ? 'Account approved successfully.'
                : 'Authorization revoked. Account remains registered.',
          ),
        ),
      );
    } on FirebaseException catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not update account: ${error.message ?? error.code}'),
          backgroundColor: Colors.red,
        ),
      );
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not update account: $error'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('users').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _section(
            'Registration Controls',
            const Text(
              'Unable to load accounts. Check administrator access and deployed Firestore rules.',
              style: TextStyle(color: Colors.red),
            ),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return _section(
            'Registration Controls',
            const Center(child: CircularProgressIndicator()),
          );
        }

        final accounts = snapshot.data!.docs.where((document) {
          final data = document.data();
          return data['role'] == 'Agent' ||
              data['role'] == 'Liquidity Officer';
        }).toList();

        accounts.sort((a, b) {
          final nameA = (a.data()['username'] ?? '').toString().toLowerCase();
          final nameB = (b.data()['username'] ?? '').toString().toLowerCase();
          return nameA.compareTo(nameB);
        });

        final pending =
            accounts.where((doc) => doc.data()['authorized'] != true).toList();
        final approved =
            accounts.where((doc) => doc.data()['authorized'] == true).toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _section(
              'Registration Controls',
              const Text(
                'Approve pending registrations or revoke authorization from approved accounts. '
                'Revoking authorization does not delete an account or its registration ID.',
                style: TextStyle(color: muted, fontSize: 12),
              ),
            ),
            const SizedBox(height: 16),
            _section(
              'Pending Accounts (${pending.length})',
              pending.isEmpty
                  ? const Text('There are no pending accounts.')
                  : Column(
                      children: pending
                          .map((doc) => _accountCard(context, doc, false))
                          .toList(),
                    ),
            ),
            const SizedBox(height: 16),
            _section(
              'Approved Accounts (${approved.length})',
              approved.isEmpty
                  ? const Text('There are no approved accounts.')
                  : Column(
                      children: approved
                          .map((doc) => _accountCard(context, doc, true))
                          .toList(),
                    ),
            ),
          ],
        );
      },
    );
  }

  Widget _accountCard(
    BuildContext context,
    DocumentSnapshot<Map<String, dynamic>> document,
    bool authorized,
  ) {
    final data = document.data() ?? {};

    String field(String key) {
      final value = data[key];
      return value is String && value.trim().isNotEmpty
          ? value
          : 'Not provided';
    }

    final role = field('role');

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F8FA),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE9EBEF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            field('username'),
            style: const TextStyle(
              color: navy,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 5),
          Text(role, style: const TextStyle(color: muted, fontSize: 11)),
          const SizedBox(height: 10),
          _detail('Registration ID', field('id')),
          _detail('Email', field('email')),
          _detail('Category', field('category')),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerRight,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: authorized ? Colors.red.shade700 : navy,
                foregroundColor: Colors.white,
              ),
              onPressed: () => _changeAuthorization(
                context,
                document,
                !authorized,
              ),
              icon: Icon(
                authorized ? Icons.block : Icons.check_circle_outline,
                size: 17,
              ),
              label: Text(authorized ? 'Revoke authorization' : 'Approve account'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _detail(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 105,
            child: Text(
              label,
              style: const TextStyle(color: muted, fontSize: 11),
            ),
          ),
          Expanded(
            child: Text(value, style: const TextStyle(fontSize: 11)),
          ),
        ],
      ),
    );
  }

  Widget _section(String title, Widget child) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: const Color(0xFFE9EBEF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 13),
          child,
        ],
      ),
    );
  }
}
