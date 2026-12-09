import 'dart:math';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../app/app_flavor.dart';
import '../../app/app_theme.dart';
import '../../core/widgets/civic_ui.dart';
import '../../models/dashboard_summary.dart';
import '../../models/hire_request.dart';
import '../../models/ticket.dart';
import '../../models/user.dart';
import '../../services/portal_api.dart';

/// Executive Admin Command Center (`SmartWaste Admin` APK) connected to shared WebPortal + MongoDB.
class AdminPanelScreen extends StatefulWidget {
  const AdminPanelScreen({super.key});

  @override
  State<AdminPanelScreen> createState() => _AdminPanelScreenState();
}

class _AdminPanelScreenState extends State<AdminPanelScreen> {
  DashboardSummary? _summary;
  List<Ticket> _tickets = [];
  List<HireRequest> _hires = [];
  List<User> _workers = [];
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
      final results = await Future.wait([
        api.getSummary(),
        api.getTickets(includeMedia: false),
        api.getHireRequests(),
        api.getUsers(role: 'worker'),
      ]);
      if (!mounted) return;
      setState(() {
        _summary = results[0] as DashboardSummary;
        _tickets = results[1] as List<Ticket>;
        _hires = results[2] as List<HireRequest>;
        _workers = results[3] as List<User>;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _assignTicket(Ticket ticket) async {
    if (_workers.isEmpty) return;
    final workerId = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      builder: (context) => ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          Text(
            'Assign ${ticket.ticketCode}',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          ..._workers.map((w) => ListTile(
                leading: CircleAvatar(child: Text(w.initials)),
                title: Text(w.fullName),
                subtitle: Text('ID #${w.id} · ${w.workerSkills.join(', ')}'),
                trailing: StatusBadge(status: w.isWorkerOnlineRecent ? 'online' : 'offline'),
                onTap: () => Navigator.pop(context, w.id),
              )),
        ],
      ),
    );
    if (workerId == null || !mounted) return;
    try {
      await context.read<PortalApi>().assignTicket(ticketId: ticket.id, workerId: workerId);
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
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error.isNotEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: SurfaceCard(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.cloud_off_rounded, size: 36, color: p.danger),
                const SizedBox(height: 10),
                Text(_error, textAlign: TextAlign.center),
                const SizedBox(height: 14),
                FilledButton.icon(
                  onPressed: _load,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final summary = _summary ??
        DashboardSummary(
          totalUsers: 0,
          totalWorkers: _workers.length,
          totalTickets: _tickets.length,
          pendingTickets: _tickets.where((t) => t.status == 'pending').length,
        );
    final openUrgent = _tickets.where((t) => !t.isClosed).toList();
    final overdueCount = openUrgent.where((t) => t.slaOverdue).length;
    final completedCount = _tickets.where((t) => t.status == 'completed').length;
    final completionRate = _tickets.isEmpty ? 1.0 : completedCount / _tickets.length;

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
        children: [
          // Executive Sapphire Command Banner
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: AppTheme.brandHeroGradient(AppFlavor.admin),
              borderRadius: BorderRadius.circular(26),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF0B1324).withValues(alpha: 0.28),
                  blurRadius: 22,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '${summary.onlineWorkers}/${summary.totalWorkers} OPERATIVES LIVE',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.7,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          const Text(
                            'City Command',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 23,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.4,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${summary.pendingTickets} awaiting dispatch · ${openUrgent.length} active total',
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.white.withValues(alpha: 0.88),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Column(
                      children: [
                        ScoreRing(
                          percent: completionRate,
                          centerLabel: '${(completionRate * 100).round()}%',
                          color: Colors.white,
                          trackColor: Colors.white.withValues(alpha: 0.22),
                          textColor: Colors.white,
                          size: 76,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'SLA Close',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: Colors.white.withValues(alpha: 0.88),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: const Color(0xFF0F3D7A),
                        ),
                        onPressed: () => context.go('/admin-live-map'),
                        icon: const Icon(Icons.map_rounded, size: 17),
                        label: const Text('Live Fleet Map'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: BorderSide(color: Colors.white.withValues(alpha: 0.42)),
                        ),
                        onPressed: () => context.go('/admin-leaves'),
                        icon: const Icon(Icons.event_note_outlined, size: 17),
                        label: const Text('Leaves Desk'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (overdueCount > 0) ...[
            const SizedBox(height: 12),
            SurfaceCard(
              color: p.dangerSoft,
              borderColor: p.danger,
              onTap: () => context.go('/tickets'),
              child: Row(
                children: [
                  Icon(Icons.warning_amber_rounded, color: p.dangerInk),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '$overdueCount SLA overdue ticket${overdueCount == 1 ? '' : 's'} require priority dispatch',
                      style: TextStyle(color: p.dangerInk, fontWeight: FontWeight.w700, fontSize: 13),
                    ),
                  ),
                  Icon(Icons.chevron_right, color: p.dangerInk),
                ],
              ),
            ),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: MetricCard(
                  label: 'Total Accounts',
                  value: '${summary.totalUsers}',
                  icon: Icons.people_outline_rounded,
                  accentColor: p.primary,
                  onTap: () => context.go('/admin-panel/users'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: MetricCard(
                  label: 'Online Crew',
                  value: '${summary.onlineWorkers}/${summary.totalWorkers}',
                  icon: Icons.engineering_outlined,
                  accentColor: p.brand,
                  onTap: () => context.go('/admin-panel/workers'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: MetricCard(
                  label: 'Total Tickets',
                  value: '${summary.totalTickets}',
                  icon: Icons.confirmation_number_outlined,
                  accentColor: p.primary,
                  onTap: () => context.go('/tickets'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: MetricCard(
                  label: 'Pending / Hires',
                  value:
                      '${summary.pendingTickets} / ${_hires.where((h) => h.status == 'pending').length}',
                  icon: Icons.pending_actions_rounded,
                  accentColor: p.warning,
                  onTap: () => context.go('/hire-worker'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          const SectionHeader(title: '7-Day Ticket Volume'),
          const SizedBox(height: 8),
          _WeeklyBarChart(tickets: _tickets),
          if (_tickets.isNotEmpty) ...[
            const SizedBox(height: 12),
            _WasteBreakdownStrip(tickets: _tickets),
          ],
          const SizedBox(height: 18),
          SectionHeader(
            title: 'Active Dispatch (${openUrgent.length})',
            trailing: TextButton(onPressed: () => context.go('/tickets'), child: const Text('View All')),
          ),
          const SizedBox(height: 8),
          if (openUrgent.isEmpty)
            SurfaceCard(
              child: Text(
                'Zero pending backlog — all city reports closed.',
                style: TextStyle(color: p.mutedFg),
              ),
            )
          else
            ...openUrgent.take(5).map((t) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: SurfaceCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(t.ticketCode, style: AppTheme.monoStyle(context, size: 12.5)),
                            const Spacer(),
                            PriorityBadge(priority: t.priority),
                            const SizedBox(width: 6),
                            StatusBadge(status: t.status),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${t.wasteType} · ${t.locationAddress}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        if (t.status == 'pending' || t.status == 'assigned') ...[
                          const SizedBox(height: 8),
                          FilledButton.tonalIcon(
                            onPressed: () => _assignTicket(t),
                            icon: const Icon(Icons.assignment_ind_outlined, size: 17),
                            label: Text(
                              t.workerId == null ? 'Assign Worker' : 'Reassign (#${t.workerId})',
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                )),
        ],
      ),
    );
  }
}

class _WasteBreakdownStrip extends StatelessWidget {
  const _WasteBreakdownStrip({required this.tickets});

  final List<Ticket> tickets;

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.paletteOf(context);
    final counts = <String, int>{};
    for (final t in tickets) {
      final key = t.wasteType.trim().isEmpty ? 'Other' : t.wasteType.trim();
      counts[key] = (counts[key] ?? 0) + 1;
    }
    final entries = counts.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    return SurfaceCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Waste Composition (${tickets.length})',
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: p.mutedFg),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: entries
                .take(5)
                .map((e) => Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: p.subtleCard,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: p.border),
                      ),
                      child: Text(
                        '${e.key}: ${e.value}',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                      ),
                    ))
                .toList(),
          ),
        ],
      ),
    );
  }
}

class _WeeklyBarChart extends StatelessWidget {
  const _WeeklyBarChart({required this.tickets});

  final List<Ticket> tickets;

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.paletteOf(context);
    final now = DateTime.now();
    final counts = List<int>.filled(7, 0);
    final labels = List<String>.generate(7, (i) {
      final day = now.subtract(Duration(days: 6 - i));
      return DateFormat('E').format(day).substring(0, 2);
    });

    for (final t in tickets) {
      final dt = DateTime.tryParse(t.createdAt)?.toLocal();
      if (dt == null) continue;
      final diff = DateTime(now.year, now.month, now.day)
          .difference(DateTime(dt.year, dt.month, dt.day))
          .inDays;
      if (diff >= 0 && diff < 7) {
        counts[6 - diff] += 1;
      }
    }

    final maxVal = max(1, counts.reduce(max));
    return SurfaceCard(
      child: SizedBox(
        height: 112,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: List.generate(7, (i) {
            final ratio = counts[i] / maxVal;
            return Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    '${counts[i]}',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: p.mutedFg),
                  ),
                  const SizedBox(height: 4),
                  Flexible(
                    child: FractionallySizedBox(
                      heightFactor: max(0.14, ratio),
                      child: Container(
                        width: 18,
                        decoration: BoxDecoration(
                          color: i == 6 ? p.brand : p.primary,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    labels[i],
                    style: TextStyle(fontSize: 11.5, color: p.mutedFg, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            );
          }),
        ),
      ),
    );
  }
}
