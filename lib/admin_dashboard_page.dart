import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'announcements_page.dart';
import 'dashboard_controls_page.dart';
import 'support_inbox_page.dart';
import 'chat_moderation_page.dart';
import 'registration_controls_page.dart';
import 'security_management_page.dart';
import 'security_records_pages.dart';

class AdminDashboardPage extends StatefulWidget {
  final VoidCallback onSignOut;

  const AdminDashboardPage({super.key, required this.onSignOut});

  @override
  State<AdminDashboardPage> createState() => _AdminDashboardPageState();
}

class _AdminDashboardPageState extends State<AdminDashboardPage> {
  int selectedIndex = 0;

  static const navy = Color(0xFF172338);
  static const gold = Color(0xFFC6A45A);
  static const muted = Color(0xFF788397);

  final sections = const [
    (Icons.dashboard_outlined, 'Overview'),
    (Icons.people_outline, 'Agents'),
    (Icons.account_balance_outlined, 'Liquidity Officers'),
    (Icons.campaign_outlined, 'Announcements'),
    (Icons.tune_outlined, 'Dashboard Controls'),
    (Icons.verified_user_outlined, 'Registration Controls'),
    (Icons.forum_outlined, 'Chat Moderation'),
    (Icons.support_agent, 'Support Inbox'),
    (Icons.security_outlined, 'Security'),
    (Icons.history, 'Audit Logs'),
    (Icons.notifications_outlined, 'Security Notifications'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F5F8),
      drawer: MediaQuery.of(context).size.width < 850
          ? Drawer(child: _sidebar())
          : null,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 850;
          return Row(
            children: [
              if (wide) _sidebar(),
              Expanded(
                child: Column(
                  children: [
                    _topBar(wide),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(22),
                        child: selectedIndex == 1
                            ? _agentsPage()
                            : selectedIndex == 2
                            ? _liquidityOfficersPage()
                            : selectedIndex == 3
                            ? const AnnouncementsPage()
                            : selectedIndex == 4
                            ? const DashboardControlsPage()
                            : selectedIndex == 5
                            ? const RegistrationControlsPage()
                            : selectedIndex == 6
                            ? const ChatModerationPage()
                            : selectedIndex == 7
                            ? const SupportInboxPage()
                            : selectedIndex == 8
                            ? const SecurityManagementPage()
                            : selectedIndex == 9
                            ? const SecurityAuditLogsPage()
                            : selectedIndex == 10
                            ? const SecurityNotificationsPage()
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Platform Overview',
                                    style: TextStyle(
                                      fontSize: 23,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF202B3C),
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  const Text(
                                    'Monitor and manage the AltraFloat platform.',
                                    style: TextStyle(
                                      color: muted,
                                      fontSize: 13,
                                    ),
                                  ),
                                  const SizedBox(height: 22),
                                  _statistics(),
                                  const SizedBox(height: 22),
                                  if (wide)
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Expanded(flex: 3, child: _chart()),
                                        const SizedBox(width: 18),
                                        Expanded(child: _quickActions()),
                                      ],
                                    )
                                  else ...[
                                    _chart(),
                                    const SizedBox(height: 18),
                                    _quickActions(),
                                  ],
                                  const SizedBox(height: 22),
                                  if (wide)
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Expanded(flex: 3, child: _activity()),
                                        const SizedBox(width: 18),
                                        Expanded(child: _systemStatus()),
                                      ],
                                    )
                                  else ...[
                                    _activity(),
                                    const SizedBox(height: 18),
                                    _systemStatus(),
                                  ],
                                  const SizedBox(height: 18),
                                  const Text(
                                    'Charts and activity are sample placeholders; statistics are live.',
                                    style: TextStyle(
                                      color: muted,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _sidebar() {
    return Container(
      width: 245,
      color: navy,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.all(22),
              child: Row(
                children: [
                  Icon(Icons.water_drop, color: gold, size: 34),
                  SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'ALTRAFLOAT',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.2,
                        ),
                      ),
                      Text(
                        'ADMIN CONSOLE',
                        style: TextStyle(color: gold, fontSize: 10),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(22, 0, 12, 12),
              child: Text(
                'MAIN MENU',
                style: TextStyle(color: Color(0xFF8995A8), fontSize: 10),
              ),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: sections.length,
                itemBuilder: (context, index) {
                  final item = sections[index];
                  final active = selectedIndex == index;
                  return Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 3,
                    ),
                    child: ListTile(
                      dense: true,
                      selected: active,
                      selectedTileColor: const Color(0xFF2B3A52),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(9),
                      ),
                      leading: Icon(
                        item.$1,
                        size: 20,
                        color: active ? gold : const Color(0xFFB7C0CD),
                      ),
                      title: Text(
                        item.$2,
                        style: TextStyle(
                          fontSize: 12,
                          color: active
                              ? Colors.white
                              : const Color(0xFFB7C0CD),
                        ),
                      ),
                      onTap: () {
                        setState(() => selectedIndex = index);
                        if (MediaQuery.of(context).size.width < 850) {
                          Navigator.pop(context);
                        }
                        if (index < 0 || index > 10) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                '${item.$2} will be connected later.',
                              ),
                            ),
                          );
                        }
                      },
                    ),
                  );
                },
              ),
            ),
            const Divider(color: Color(0xFF39465A)),
            const Padding(
              padding: EdgeInsets.all(18),
              child: Row(
                children: [
                  Icon(Icons.shield_outlined, color: gold, size: 18),
                  SizedBox(width: 9),
                  Text(
                    'Administrator access',
                    style: TextStyle(color: Colors.white70, fontSize: 11),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _topBar(bool wide) {
    return Container(
      height: 68,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Color(0xFFE9EBEF))),
      ),
      child: Row(
        children: [
          if (!wide)
            Builder(
              builder: (context) => IconButton(
                onPressed: () => Scaffold.of(context).openDrawer(),
                icon: const Icon(Icons.menu),
              ),
            ),
          const Expanded(
            child: Text(
              'Administrator Dashboard',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
            ),
          ),
          IconButton(
            tooltip: 'Security notifications',
            onPressed: () => setState(() => selectedIndex = 10),
            icon: const Icon(Icons.notifications_outlined),
          ),
          const Icon(Icons.circle, color: Color(0xFF35A66F), size: 9),
          const SizedBox(width: 7),
          const Text('Secure session', style: TextStyle(fontSize: 11)),
          const SizedBox(width: 14),
          IconButton(
            tooltip: 'Sign out',
            onPressed: widget.onSignOut,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
    );
  }

  Widget _agentsPage() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .where('role', isEqualTo: 'Agent')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _section(
            'Agents',
            const Text(
              'Unable to load Agents. Check the administrator access and deployed Firestore rules.',
              style: TextStyle(color: Colors.red),
            ),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return _section(
            'Agents',
            const Center(child: CircularProgressIndicator()),
          );
        }

        final agents = snapshot.data!.docs.toList()
          ..sort((a, b) {
            final nameA = a.data()['username'] is String
                ? (a.data()['username'] as String).toLowerCase()
                : '';
            final nameB = b.data()['username'] is String
                ? (b.data()['username'] as String).toLowerCase()
                : '';
            return nameA.compareTo(nameB);
          });

        if (agents.isEmpty) {
          return _section('Agents', const Text('No Agent records were found.'));
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _section(
              'Agents',
              Row(
                children: [
                  const Icon(Icons.people_outline, color: navy, size: 22),
                  const SizedBox(width: 10),
                  Text(
                    '${agents.length} Agent records',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            ...agents.map((document) {
              final data = document.data();

              String field(String key, [String fallback = 'Not provided']) {
                final value = data[key];
                return value is String && value.trim().isNotEmpty
                    ? value
                    : fallback;
              }

              final authorized = data['authorized'] == true;

              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _panel(
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const CircleAvatar(
                            backgroundColor: Color(0xFFE9EEF7),
                            child: Icon(Icons.person_outline, color: navy),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              field('username', 'Unnamed Agent'),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: authorized
                                  ? const Color(0xFFE5F4EC)
                                  : const Color(0xFFFFF1DC),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              authorized ? 'Authorized' : 'Not authorized',
                              style: TextStyle(
                                fontSize: 10,
                                color: authorized
                                    ? const Color(0xFF237A4B)
                                    : const Color(0xFF9A681E),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 24),
                      _agentDetail('Registration ID', field('id')),
                      _agentDetail('Email', field('email')),
                      _agentDetail('Category', field('category')),
                    ],
                  ),
                ),
              );
            }),
          ],
        );
      },
    );
  }

  Widget _liquidityOfficersPage() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .where('role', isEqualTo: 'Liquidity Officer')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _section(
            'Liquidity Officers',
            const Text(
              'Unable to load Liquidity Officers. Check administrator access and deployed Firestore rules.',
              style: TextStyle(color: Colors.red),
            ),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return _section(
            'Liquidity Officers',
            const Center(child: CircularProgressIndicator()),
          );
        }

        final officers = snapshot.data!.docs.toList()
          ..sort((a, b) {
            final nameA = a.data()['username'] is String
                ? (a.data()['username'] as String).toLowerCase()
                : '';
            final nameB = b.data()['username'] is String
                ? (b.data()['username'] as String).toLowerCase()
                : '';
            return nameA.compareTo(nameB);
          });

        if (officers.isEmpty) {
          return _section(
            'Liquidity Officers',
            const Text('No Liquidity Officer records were found.'),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _section(
              'Liquidity Officers',
              Row(
                children: [
                  const Icon(
                    Icons.account_balance_outlined,
                    color: navy,
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    '${officers.length} Liquidity Officer records',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            ...officers.map((document) {
              final data = document.data();

              String field(String key, [String fallback = 'Not provided']) {
                final value = data[key];
                return value is String && value.trim().isNotEmpty
                    ? value
                    : fallback;
              }

              final authorized = data['authorized'] == true;

              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _panel(
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const CircleAvatar(
                            backgroundColor: Color(0xFFE9EEF7),
                            child: Icon(
                              Icons.account_balance_outlined,
                              color: navy,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              field('username', 'Unnamed Liquidity Officer'),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: authorized
                                  ? const Color(0xFFE5F4EC)
                                  : const Color(0xFFFFF1DC),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              authorized ? 'Authorized' : 'Not authorized',
                              style: TextStyle(
                                fontSize: 10,
                                color: authorized
                                    ? const Color(0xFF237A4B)
                                    : const Color(0xFF9A681E),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 24),
                      _agentDetail('Registration ID', field('id')),
                      _agentDetail('Email', field('email')),
                      _agentDetail('Category', field('category')),
                    ],
                  ),
                ),
              );
            }),
          ],
        );
      },
    );
  }

  Widget _agentDetail(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 115,
            child: Text(
              label,
              style: const TextStyle(color: muted, fontSize: 11),
            ),
          ),
          Expanded(child: Text(value, style: const TextStyle(fontSize: 12))),
        ],
      ),
    );
  }

  Widget _statistics() {
    final firestore = FirebaseFirestore.instance;

    final agentsStream = firestore
        .collection('users')
        .where('role', isEqualTo: 'Agent')
        .snapshots();
    final presenceStream = firestore.collection('agentPresence').snapshots();
    final losStream = firestore
        .collection('users')
        .where('role', isEqualTo: 'Liquidity Officer')
        .where('authorized', isEqualTo: true)
        .snapshots();
    final reportsStream = firestore
        .collection('conversationReports')
        .where('status', isEqualTo: 'pending')
        .snapshots();

    Widget status(String message, {bool error = false}) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Text(
          message,
          style: TextStyle(color: error ? Colors.red : muted, fontSize: 12),
        ),
      );
    }

    Widget cards({
      required int totalAgents,
      required int activeAgents,
      required int inactiveAgents,
      required int pendingAgents,
      required int approvedLos,
      required int pendingReports,
    }) {
      final items = [
        (
          totalAgents.toString(),
          'Total Agents',
          Icons.people_outline,
          const Color(0xFF4778C7),
        ),
        (
          activeAgents.toString(),
          'Active Agents',
          Icons.person_outline,
          const Color(0xFF2B9A75),
        ),
        (
          inactiveAgents.toString(),
          'Inactive Agents',
          Icons.person_off_outlined,
          const Color(0xFF788397),
        ),
        (
          pendingAgents.toString(),
          'Pending Agents',
          Icons.hourglass_empty,
          const Color(0xFFD49A42),
        ),
        (
          approvedLos.toString(),
          'Approved LOs',
          Icons.account_balance_outlined,
          const Color(0xFF9270C5),
        ),
        (
          pendingReports.toString(),
          'Pending Reports',
          Icons.flag_outlined,
          const Color(0xFFD49A42),
        ),
      ];

      return LayoutBuilder(
        builder: (context, constraints) {
          final count = constraints.maxWidth >= 900
              ? 3
              : constraints.maxWidth >= 520
              ? 2
              : 1;
          final width = (constraints.maxWidth - (count - 1) * 12) / count;

          return Wrap(
            spacing: 12,
            runSpacing: 12,
            children: items.map((item) {
              return SizedBox(
                width: width,
                child: _panel(
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(item.$3, color: item.$4, size: 23),
                      const SizedBox(height: 12),
                      Text(
                        item.$1,
                        style: const TextStyle(
                          fontSize: 25,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        item.$2,
                        style: const TextStyle(color: muted, fontSize: 11),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          );
        },
      );
    }

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: agentsStream,
      builder: (context, agentsSnapshot) {
        if (agentsSnapshot.hasError) {
          return status('Could not load Agent statistics.', error: true);
        }
        if (!agentsSnapshot.hasData) {
          return status('Loading dashboard statistics...');
        }

        final agents = agentsSnapshot.data!.docs;
        final authorizedAgentIds = agents
            .where((doc) => doc.data()['authorized'] == true)
            .map((doc) => doc.id)
            .toSet();

        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: presenceStream,
          builder: (context, presenceSnapshot) {
            if (presenceSnapshot.hasError) {
              return status('Could not load Agent presence.', error: true);
            }
            if (!presenceSnapshot.hasData) {
              return status('Loading dashboard statistics...');
            }

            return StreamBuilder<int>(
              stream: Stream<int>.periodic(
                const Duration(minutes: 1),
                (tick) => tick,
              ),
              initialData: 0,
              builder: (context, _) {
                final now = DateTime.now();
                final cutoff = now.subtract(const Duration(minutes: 5));

                final activeIds = presenceSnapshot.data!.docs
                    .where((doc) {
                      final data = doc.data();
                      final uid = data['uid'];
                      final lastSeen = data['lastSeen'];

                      if (uid is! String ||
                          uid != doc.id ||
                          data['role'] != 'Agent' ||
                          data['online'] != true ||
                          !authorizedAgentIds.contains(uid) ||
                          lastSeen is! Timestamp) {
                        return false;
                      }

                      final seenAt = lastSeen.toDate();
                      return !seenAt.isBefore(cutoff) && !seenAt.isAfter(now);
                    })
                    .map((doc) => doc.id)
                    .toSet();

                return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: losStream,
                  builder: (context, losSnapshot) {
                    if (losSnapshot.hasError) {
                      return status(
                        'Could not load Approved LO statistics.',
                        error: true,
                      );
                    }
                    if (!losSnapshot.hasData) {
                      return status('Loading dashboard statistics...');
                    }

                    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                      stream: reportsStream,
                      builder: (context, reportsSnapshot) {
                        if (reportsSnapshot.hasError) {
                          return status(
                            'Could not load Pending Reports.',
                            error: true,
                          );
                        }
                        if (!reportsSnapshot.hasData) {
                          return status('Loading dashboard statistics...');
                        }

                        final authorizedCount = authorizedAgentIds.length;
                        final activeCount = activeIds.length;

                        return cards(
                          totalAgents: authorizedCount,
                          activeAgents: activeCount,
                          inactiveAgents: authorizedCount - activeCount,
                          pendingAgents: agents.length - authorizedCount,
                          approvedLos: losSnapshot.data!.docs.length,
                          pendingReports: reportsSnapshot.data!.docs.length,
                        );
                      },
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _chart() {
    return _section(
      'Platform Overview',
      SizedBox(
        height: 220,
        child: CustomPaint(
          painter: _ChartPainter(),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }

  Widget _quickActions() {
    const actions = [
      (Icons.person_add_alt_1, 'Review Agents'),
      (Icons.fact_check_outlined, 'Review LOs'),
      (Icons.campaign_outlined, 'Announcement'),
      (Icons.flag_outlined, 'Moderation'),
    ];

    return _section(
      'Quick Actions',
      GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        childAspectRatio: 1.65,
        children: actions.map((item) {
          return InkWell(
            onTap: () {
              final index = switch (item.$2) {
                'Review Agents' => 1,
                'Review LOs' => 2,
                'Announcement' => 3,
                'Moderation' => 6,
                _ => -1,
              };
              if (index >= 0) {
                setState(() => selectedIndex = index);
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('${item.$2} will be connected later.'),
                  ),
                );
              }
            },
            child: Container(
              margin: const EdgeInsets.all(5),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFF5F6F9),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(item.$1, color: navy, size: 23),
                  const SizedBox(height: 7),
                  Text(
                    item.$2,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 11),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _activity() {
    const rows = [
      ('Agent registration', 'New account submitted', 'Today', 'Pending'),
      ('LO verification', 'Profile approved', 'Today', 'Approved'),
      ('Chat report', 'Report received', 'Yesterday', 'Review'),
      ('Account activity', 'User signed in', 'Yesterday', 'Logged'),
    ];

    return _section(
      'Recent Activity',
      Column(
        children: rows.map((row) {
          return Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: Color(0xFFEDEFF2))),
            ),
            child: Row(
              children: [
                Expanded(
                  flex: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        row.$1,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        row.$2,
                        style: const TextStyle(fontSize: 10, color: muted),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Text(
                    row.$3,
                    style: const TextStyle(fontSize: 10, color: muted),
                  ),
                ),
                Text(
                  row.$4,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _systemStatus() {
    const statuses = [
      ('Firebase Authentication', 'Connected'),
      ('Cloud Firestore', 'Connected'),
      ('Security rules', 'Not verified live'),
      ('Dashboard data', 'Sample data only'),
    ];

    return _section(
      'System Status',
      Column(
        children: statuses.map((item) {
          final connected = item.$2 == 'Connected';
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 11),
            child: Row(
              children: [
                Icon(
                  connected ? Icons.check_circle : Icons.info_outline,
                  color: connected ? const Color(0xFF2B9A75) : gold,
                  size: 17,
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(item.$1, style: const TextStyle(fontSize: 11)),
                ),
                Text(
                  item.$2,
                  style: TextStyle(
                    fontSize: 10,
                    color: connected ? const Color(0xFF2B9A75) : muted,
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _section(String title, Widget child) {
    return _panel(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 15),
          child,
        ],
      ),
    );
  }

  Widget _panel(Widget child) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: const Color(0xFFE9EBEF)),
      ),
      child: child,
    );
  }
}

class _ChartPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = const Color(0xFFE9ECF1)
      ..strokeWidth = 1;

    for (var i = 0; i < 5; i++) {
      final y = size.height * i / 4;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    void drawLine(List<double> values, Color color) {
      final paint = Paint()
        ..color = color
        ..strokeWidth = 2.5
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;

      final path = Path();
      for (var i = 0; i < values.length; i++) {
        final point = Offset(
          size.width * i / (values.length - 1),
          size.height * (1 - values[i]),
        );
        if (i == 0) {
          path.moveTo(point.dx, point.dy);
        } else {
          path.lineTo(point.dx, point.dy);
        }
      }
      canvas.drawPath(path, paint);
    }

    drawLine([
      0.28,
      0.38,
      0.34,
      0.53,
      0.48,
      0.68,
      0.73,
    ], const Color(0xFF4778C7));
    drawLine([
      0.16,
      0.22,
      0.30,
      0.26,
      0.40,
      0.46,
      0.52,
    ], const Color(0xFFC6A45A));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
