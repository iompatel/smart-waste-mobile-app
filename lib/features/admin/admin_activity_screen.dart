import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../app/app_theme.dart';
import '../../core/widgets/civic_ui.dart';
import '../../models/account_activity.dart';
import '../../models/admin_activity.dart';
import '../../services/portal_api.dart';

/// Combined Account Activity (`/api/activity`) & Admin Security Audit (`/api/admin-activities`).
class AdminActivityScreen extends StatefulWidget {
  const AdminActivityScreen({super.key});

  @override
  State<AdminActivityScreen> createState() => _AdminActivityScreenState();
}

class _AdminActivityScreenState extends State<AdminActivityScreen> {
  int _tab = 0; // 0: Account Activity, 1: Admin Audit
  String _roleFilter = '';
  int _page = 1;
  ActivityPage? _activityPage;
  List<AdminActivity> _adminItems = [];
  bool _loading = true;
  String _error = '';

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
      final api = context.read<PortalApi>();
      if (_tab == 0) {
        final page = await api.getActivity(
          role: _roleFilter.isEmpty ? null : _roleFilter,
          page: _page,
          limit: 25,
        );
        if (!mounted) return;
        setState(() => _activityPage = page);
      } else {
        final items = await api.getAdminActivities();
        if (!mounted) return;
        setState(() => _adminItems = items);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.paletteOf(context);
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

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
          const SectionHeader(title: 'Audit & Telemetry Logs'),
          const SizedBox(height: 10),
          SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 0, label: Text('Account Events')),
              ButtonSegment(value: 1, label: Text('Admin Security')),
            ],
            selected: {_tab},
            onSelectionChanged: (set) {
              setState(() => _tab = set.first);
              _load();
            },
          ),
          const SizedBox(height: 12),
          if (_tab == 0) ...[
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _roleChip('', 'All Roles'),
                  const SizedBox(width: 8),
                  _roleChip('user', 'Citizens'),
                  const SizedBox(width: 8),
                  _roleChip('worker', 'Workers'),
                  const SizedBox(width: 8),
                  _roleChip('admin', 'Admins'),
                ],
              ),
            ),
            const SizedBox(height: 12),
            if ((_activityPage?.items ?? []).isEmpty)
              SurfaceCard(child: Text('No events recorded.', style: TextStyle(color: p.mutedFg)))
            else
              ...(_activityPage!.items).map((item) {
                final dt = DateTime.tryParse(item.createdAt)?.toLocal();
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: SurfaceCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            StatusBadge(status: item.actorRole),
                            const SizedBox(width: 8),
                            Expanded(child: Text(item.action, style: const TextStyle(fontWeight: FontWeight.w800))),
                            if (dt != null)
                              Text(DateFormat('MMM d, HH:mm').format(dt), style: TextStyle(fontSize: 11.5, color: p.mutedFg)),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(item.summary, style: const TextStyle(fontSize: 13.5)),
                        const SizedBox(height: 4),
                        Text('${item.actorName} (${item.actorEmail})', style: TextStyle(fontSize: 12, color: p.mutedFg)),
                      ],
                    ),
                  ),
                );
              }),
            if (_activityPage != null && _activityPage!.total > _activityPage!.limit) ...[
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  OutlinedButton(
                    onPressed: _page > 1
                        ? () {
                            setState(() => _page -= 1);
                            _load();
                          }
                        : null,
                    child: const Text('Previous'),
                  ),
                  Text('Page $_page', style: TextStyle(fontWeight: FontWeight.w700, color: p.mutedFg)),
                  OutlinedButton(
                    onPressed: (_page * _activityPage!.limit) < _activityPage!.total
                        ? () {
                            setState(() => _page += 1);
                            _load();
                          }
                        : null,
                    child: const Text('Next'),
                  ),
                ],
              ),
            ],
          ] else ...[
            if (_adminItems.isEmpty)
              SurfaceCard(child: Text('No admin security events yet.', style: TextStyle(color: p.mutedFg)))
            else
              ..._adminItems.map((item) {
                final dt = DateTime.tryParse(item.createdAt)?.toLocal();
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: SurfaceCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(child: Text(item.action, style: const TextStyle(fontWeight: FontWeight.w800))),
                            if (dt != null)
                              Text(DateFormat('MMM d, HH:mm').format(dt), style: TextStyle(fontSize: 11.5, color: p.mutedFg)),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(item.summary, style: const TextStyle(fontSize: 13.5)),
                        const SizedBox(height: 4),
                        Text('By ${item.adminName}', style: TextStyle(fontSize: 12, color: p.mutedFg)),
                      ],
                    ),
                  ),
                );
              }),
          ],
        ],
      ),
    );
  }

  Widget _roleChip(String role, String label) {
    return ChoiceChip(
      label: Text(label),
      selected: _roleFilter == role,
      onSelected: (_) {
        setState(() {
          _roleFilter = role;
          _page = 1;
        });
        _load();
      },
    );
  }
}
