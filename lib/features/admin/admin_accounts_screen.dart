import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/app_theme.dart';
import '../../core/widgets/civic_ui.dart';
import '../../models/user.dart';
import '../../services/portal_api.dart';
import 'admin_create_account_screen.dart';

/// Admin Citizens / Field Workers Roster (`Screen 21` accounts view).
class AdminAccountsScreen extends StatefulWidget {
  const AdminAccountsScreen({super.key, required this.managedRole});

  final String managedRole;

  @override
  State<AdminAccountsScreen> createState() => _AdminAccountsScreenState();
}

class _AdminAccountsScreenState extends State<AdminAccountsScreen> {
  List<User> _users = [];
  bool _loading = true;
  String _error = '';
  String _query = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final list = await context.read<PortalApi>().getUsers(role: widget.managedRole);
      if (!mounted) return;
      setState(() => _users = list.where((u) => u.role == widget.managedRole).toList());
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<User> get _filtered {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return _users;
    return _users.where((u) {
      return [
        '#${u.id}',
        u.fullName,
        u.email,
        u.mobile,
        u.address,
        u.workerSkills.join(' '),
      ].join(' ').toLowerCase().contains(q);
    }).toList();
  }

  Future<void> _create() async {
    final created = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => AdminCreateAccountScreen(managedRole: widget.managedRole),
      ),
    );
    if (created == true && mounted) await _load();
  }

  Future<void> _edit(User user) async {
    final firstCtrl = TextEditingController(text: user.firstName);
    final lastCtrl = TextEditingController(text: user.lastName);
    final mobileCtrl = TextEditingController(text: user.mobile);
    final addrCtrl = TextEditingController(text: user.address);
    final skillsCtrl = TextEditingController(text: user.workerSkills.join(', '));

    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Edit ${user.fullName}'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: firstCtrl, decoration: const InputDecoration(labelText: 'First Name')),
              const SizedBox(height: 8),
              TextField(controller: lastCtrl, decoration: const InputDecoration(labelText: 'Last Name')),
              const SizedBox(height: 8),
              TextField(controller: mobileCtrl, decoration: const InputDecoration(labelText: 'Mobile')),
              const SizedBox(height: 8),
              TextField(controller: addrCtrl, decoration: const InputDecoration(labelText: 'Address')),
              if (user.role == 'worker') ...[
                const SizedBox(height: 8),
                TextField(
                  controller: skillsCtrl,
                  decoration: const InputDecoration(labelText: 'Skills (comma separated)'),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Save')),
        ],
      ),
    );
    if (saved != true || !mounted) return;
    try {
      await context.read<PortalApi>().updateUser(user.id, {
        'firstName': firstCtrl.text.trim(),
        'lastName': lastCtrl.text.trim(),
        'mobile': mobileCtrl.text.trim(),
        'address': addrCtrl.text.trim(),
        if (user.role == 'worker')
          'workerSkills': skillsCtrl.text
              .split(',')
              .map((s) => s.trim())
              .where((s) => s.isNotEmpty)
              .toList(),
      });
      if (mounted) await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
        );
      }
    }
  }

  Future<void> _delete(User user) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete account?'),
        content: Text('Delete ${user.fullName} (#${user.id})?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
        ],
      ),
    );
    if (confirm != true || !mounted) return;
    try {
      await context.read<PortalApi>().deleteUser(user.id);
      if (mounted) await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.paletteOf(context);
    final isWorker = widget.managedRole == 'worker';
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error.isNotEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton.icon(onPressed: _load, icon: const Icon(Icons.refresh), label: const Text('Retry')),
            ],
          ),
        ),
      );
    }

    final items = _filtered;
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
          SectionHeader(
            title: isWorker ? 'Field Workers (${_users.length})' : 'Citizen Accounts (${_users.length})',
            trailing: FilledButton.icon(
              onPressed: _create,
              icon: const Icon(Icons.person_add_alt_1_outlined, size: 18),
              label: const Text('Create'),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            onChanged: (v) => setState(() => _query = v),
            decoration: const InputDecoration(
              hintText: 'Search name, email, phone, or ID...',
              prefixIcon: Icon(Icons.search_rounded),
              isDense: true,
            ),
          ),
          const SizedBox(height: 12),
          if (items.isEmpty)
            SurfaceCard(child: Text('No matching accounts.', style: TextStyle(color: p.mutedFg)))
          else
            ...items.map((u) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: SurfaceCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 19,
                              backgroundColor: isWorker ? p.brandSoft : p.primarySoft,
                              child: Text(
                                u.initials,
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: isWorker ? p.brandInk : p.primary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('${u.fullName} (#${u.id})', style: const TextStyle(fontWeight: FontWeight.w800)),
                                  Text('${u.email} · ${u.mobile}', style: TextStyle(fontSize: 12, color: p.mutedFg)),
                                ],
                              ),
                            ),
                            if (isWorker) StatusBadge(status: u.isWorkerOnlineRecent ? 'online' : 'offline'),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(u.address, style: TextStyle(fontSize: 12.5, color: p.mutedFg)),
                        if (isWorker && (u.ratingCount > 0 || u.workerSkills.isNotEmpty)) ...[
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              if (u.ratingCount > 0)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(color: p.warningSoft, borderRadius: BorderRadius.circular(999)),
                                  child: Text(
                                    '★ ${u.ratingAverage.toStringAsFixed(1)} (${u.ratingCount})',
                                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: p.warningInk),
                                  ),
                                ),
                              ...u.workerSkills.map((s) => Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(color: p.subtleCard, borderRadius: BorderRadius.circular(999)),
                                    child: Text(s, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                                  )),
                            ],
                          ),
                        ],
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            OutlinedButton.icon(
                              onPressed: () => _edit(u),
                              icon: const Icon(Icons.edit_outlined, size: 16),
                              label: const Text('Edit'),
                            ),
                            const SizedBox(width: 8),
                            OutlinedButton.icon(
                              onPressed: () => _delete(u),
                              icon: Icon(Icons.delete_outline, size: 16, color: p.dangerInk),
                              label: Text('Delete', style: TextStyle(color: p.dangerInk)),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                )),
        ],
      ),
    );
  }
}
