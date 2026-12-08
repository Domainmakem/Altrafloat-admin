import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class DashboardControlsPage extends StatefulWidget {
  const DashboardControlsPage({super.key});

  @override
  State<DashboardControlsPage> createState() =>
      _DashboardControlsPageState();
}

class _DashboardControlsPageState extends State<DashboardControlsPage> {
  static const navy = Color(0xFF172338);
  static const gold = Color(0xFFC6A45A);

  final _noticeController = TextEditingController();

  bool _noticeEnabled = true;
  bool _loading = true;
  bool _saving = false;

  final Map<String, bool> _features = {
    'agentHome': true,
    'agentRequests': true,
    'agentChat': true,
    'agentMore': true,
    'loHome': true,
    'loRequests': true,
    'loHistory': true,
    'loChat': true,
    'loMore': true,
  };

  DocumentReference<Map<String, dynamic>> get _settings =>
      FirebaseFirestore.instance
          .collection('platformConfig')
          .doc('dashboardControls');

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    try {
      final snapshot = await _settings.get();
      final data = snapshot.data();

      if (data != null) {
        _noticeEnabled = data['noticeEnabled'] as bool? ?? true;
        _noticeController.text = data['noticeText'] as String? ?? '';
        final savedFeatures = data['features'];

        if (savedFeatures is Map) {
          for (final key in _features.keys) {
            _features[key] = savedFeatures[key] as bool? ?? true;
          }
        }
      }
    } catch (_) {
      if (mounted) {
        _showMessage('Could not load saved settings.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _saveSettings() async {
    setState(() => _saving = true);
    try {
      await _settings.set({
        'noticeEnabled': _noticeEnabled,
        'noticeText': _noticeController.text.trim(),
        'features': _features,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (mounted) _showMessage('Dashboard controls saved.');
    } catch (_) {
      if (mounted) {
        _showMessage('Could not save. Firestore admin permission is not connected yet.');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Widget _featureSwitch(String title, String key) {
    return SwitchListTile(
      title: Text(title, style: const TextStyle(fontSize: 14)),
      value: _features[key] ?? true,
      activeThumbColor: gold,
      onChanged: (value) {
        setState(() => _features[key] = value);
      },
    );
  }

  Widget _section(String title, List<Widget> children) {
    return Card(
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Color(0xFFE9EBEF)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(
              color: navy,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            )),
            const Divider(),
            ...children,
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _noticeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Dashboard Controls', style: TextStyle(
            fontSize: 23, fontWeight: FontWeight.bold, color: navy,
          )),
          const SizedBox(height: 6),
          const Text('Manage dashboard notices and features for each user role.'),
          const SizedBox(height: 20),
          _section('Dashboard Notice', [
            SwitchListTile(
              title: const Text('Show dashboard notice'),
              value: _noticeEnabled,
              activeThumbColor: gold,
              onChanged: (value) => setState(() => _noticeEnabled = value),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: TextField(
                controller: _noticeController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Notice message',
                  border: OutlineInputBorder(),
                ),
              ),
            ),
          ]),
          const SizedBox(height: 16),
          _section('Agent Dashboard Features', [
            _featureSwitch('Home', 'agentHome'),
            _featureSwitch('Requests', 'agentRequests'),
            _featureSwitch('Chat', 'agentChat'),
            _featureSwitch('More', 'agentMore'),
          ]),
          const SizedBox(height: 16),
          _section('Liquidity Officer Dashboard Features', [
            _featureSwitch('Home', 'loHome'),
            _featureSwitch('Requests', 'loRequests'),
            _featureSwitch('History', 'loHistory'),
            _featureSwitch('Chat', 'loChat'),
            _featureSwitch('More', 'loMore'),
          ]),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _saving ? null : _saveSettings,
              icon: const Icon(Icons.save_outlined),
              label: Text(_saving ? 'Saving...' : 'Save Dashboard Controls'),
              style: FilledButton.styleFrom(
                backgroundColor: navy,
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
          ),
        ],
    );
  }
}
