import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/app_theme.dart';
import '../../core/widgets/civic_ui.dart';
import '../../core/widgets/primary_button.dart';
import '../../models/user.dart';
import '../../services/portal_api.dart';

/// Admin Broadcast Desk (`Screen 22`) supporting Broadcast, Citizens, Workers, or Specific User.
class AdminBroadcastScreen extends StatefulWidget {
  const AdminBroadcastScreen({super.key});

  @override
  State<AdminBroadcastScreen> createState() => _AdminBroadcastScreenState();
}

class _AdminBroadcastScreenState extends State<AdminBroadcastScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _message = TextEditingController();

  bool _loading = true;
  bool _sending = false;
  String _error = '';
  String _audience = 'all'; // all, user, worker, single
  List<User> _users = [];
  int? _targetUserId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _title.dispose();
    _message.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final list = await context.read<PortalApi>().getUsers();
      if (mounted) setState(() => _users = list);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _send() async {
    if (!_formKey.currentState!.validate()) return;
    if (_audience == 'single' && _targetUserId == null) {
      setState(() => _error = 'Choose a recipient user or change audience.');
      return;
    }

    setState(() {
      _sending = true;
      _error = '';
    });

    try {
      await context.read<PortalApi>().sendNotification(
            title: _title.text.trim(),
            message: _message.text.trim(),
            userId: _audience == 'single' ? _targetUserId : null,
            targetRole: (_audience == 'user' || _audience == 'worker') ? _audience : null,
          );
      if (!mounted) return;
      _title.clear();
      _message.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Announcement dispatched!')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.paletteOf(context);
    if (_loading) return const Center(child: CircularProgressIndicator());

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: [
        const SectionHeader(
          title: 'Broadcast Desk',
          subtitle: 'Send citywide alerts, citizen notices, or worker crew bulletins',
        ),
        const SizedBox(height: 14),
        SurfaceCard(
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_error.isNotEmpty) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: p.dangerSoft, borderRadius: BorderRadius.circular(12)),
                    child: Text(_error, style: TextStyle(color: p.dangerInk, fontWeight: FontWeight.w600)),
                  ),
                  const SizedBox(height: 12),
                ],
                Text('Target Audience', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: p.mutedFg)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    _chip('all', 'All Users'),
                    _chip('user', 'Citizens Only'),
                    _chip('worker', 'Workers Only'),
                    _chip('single', 'Specific Account'),
                  ],
                ),
                if (_audience == 'single') ...[
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int?>(
                    initialValue: _targetUserId,
                    decoration: const InputDecoration(labelText: 'Select Recipient'),
                    items: _users
                        .map((u) => DropdownMenuItem<int?>(
                              value: u.id,
                              child: Text('#${u.id} · ${u.fullName} (${u.role})'),
                            ))
                        .toList(),
                    onChanged: (v) => setState(() => _targetUserId = v),
                  ),
                ],
                const SizedBox(height: 12),
                TextFormField(
                  controller: _title,
                  decoration: const InputDecoration(labelText: 'Alert Headline'),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter a title' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _message,
                  minLines: 3,
                  maxLines: 5,
                  decoration: const InputDecoration(labelText: 'Message Content'),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter a message' : null,
                ),
                const SizedBox(height: 18),
                PrimaryButton(
                  label: 'Send Announcement',
                  icon: Icons.campaign_rounded,
                  loading: _sending,
                  onPressed: _send,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _chip(String value, String label) {
    return ChoiceChip(
      label: Text(label),
      selected: _audience == value,
      onSelected: (_) => setState(() => _audience = value),
    );
  }
}
