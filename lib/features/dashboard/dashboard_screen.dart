import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/app_theme.dart';
import '../../core/widgets/civic_ui.dart';
import '../../models/hire_request.dart';
import '../../models/ticket.dart';
import '../../models/user.dart';
import '../../services/portal_api.dart';
import '../auth/auth_controller.dart';
import '../tickets/report_waste_sheet.dart';
import '../tickets/ticket_detail_sheet.dart';
import '../tickets/worker_handover_sheet.dart';
import '../worker/worker_duty_controller.dart';

/// Role-aware Home screen: Citizen Overview (`07`) or Worker Field Cockpit (`14`).
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  List<Ticket> _tickets = [];
  List<HireRequest> _hires = [];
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
        api.getTickets(includeMedia: true),
        api.getHireRequests(),
      ]);
      if (!mounted) return;
      setState(() {
        _tickets = results[0] as List<Ticket>;
        _hires = results[1] as List<HireRequest>;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openReport() async {
    final user = context.read<AuthController>().currentUser;
    final ok = await ReportWasteSheet.show(context, defaultAddress: user?.address ?? '');
    if (ok == true && mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.paletteOf(context);
    final auth = context.watch<AuthController>();
    final user = auth.currentUser;

    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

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

    if (user?.role == 'worker') {
      return _WorkerCockpitBody(
        user: user!,
        tickets: _tickets,
        hires: _hires,
        onRefresh: _load,
        p: p,
      );
    }

    return _CitizenOverviewBody(
      user: user,
      tickets: _tickets,
      hires: _hires,
      onRefresh: _load,
      onReportTap: _openReport,
      p: p,
    );
  }
}

class _CitizenOverviewBody extends StatelessWidget {
  const _CitizenOverviewBody({
    required this.user,
    required this.tickets,
    required this.hires,
    required this.onRefresh,
    required this.onReportTap,
    required this.p,
  });

  final User? user;
  final List<Ticket> tickets;
  final List<HireRequest> hires;
  final Future<void> Function() onRefresh;
  final Future<void> Function() onReportTap;
  final AppPalette p;

  @override
  Widget build(BuildContext context) {
    final active = tickets.where((t) => !t.isClosed).toList();
    final completed = tickets.where((t) => t.status == 'completed').toList();
    final ratio = tickets.isEmpty ? 1.0 : completed.length / tickets.length;
    final pctLabel = tickets.isEmpty ? '100%' : '${(ratio * 100).round()}%';
    final featured = active.isNotEmpty ? active.first : null;

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          // Calm Civic Hero Card (`07`)
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [p.heroStart, p.card],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(AppTheme.cardRadius),
              border: Border.all(color: p.border),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Hello, ${user?.firstName.isNotEmpty == true ? user!.firstName : 'Resident'}',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        active.isEmpty
                            ? 'All neighborhood pickups resolved.'
                            : '${active.length} active pickup${active.length == 1 ? '' : 's'} underway.',
                        style: TextStyle(fontSize: 13.5, color: p.mutedFg),
                      ),
                      const SizedBox(height: 14),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(backgroundColor: p.brand),
                        onPressed: onReportTap,
                        icon: const Icon(Icons.add_a_photo_outlined, size: 18),
                        label: const Text('Report Waste'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  children: [
                    ScoreRing(percent: ratio, centerLabel: pctLabel, size: 78),
                    const SizedBox(height: 4),
                    Text('Resolved', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: p.mutedFg)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: MetricCard(
                  label: 'Active',
                  value: '${active.length}',
                  icon: Icons.local_shipping_outlined,
                  accentColor: p.primary,
                  onTap: () => context.go('/tickets'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: MetricCard(
                  label: 'Completed',
                  value: '${completed.length}',
                  icon: Icons.verified_outlined,
                  accentColor: p.brand,
                  onTap: () => context.go('/tickets'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: MetricCard(
                  label: 'Hired',
                  value: '${hires.length}',
                  icon: Icons.handyman_outlined,
                  accentColor: p.warning,
                  onTap: () => context.go('/hire-worker'),
                ),
              ),
            ],
          ),
          if (featured != null) ...[
            const SizedBox(height: 18),
            SectionHeader(
              title: 'Live Pickup Spotlight',
              trailing: TextButton(
                onPressed: () => TicketDetailSheet.show(context, featured).then((_) => onRefresh()),
                child: const Text('Track Live'),
              ),
            ),
            const SizedBox(height: 8),
            SurfaceCard(
              onTap: () => TicketDetailSheet.show(context, featured).then((_) => onRefresh()),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(featured.ticketCode, style: AppTheme.monoStyle(context, size: 13)),
                      const Spacer(),
                      StatusBadge(status: featured.status),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${featured.wasteType} · ${featured.locationAddress}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
                  ),
                  if (featured.assignedWorker != null) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(Icons.engineering_outlined, size: 15, color: p.primary),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Assigned: ${featured.assignedWorker!.fullName}',
                            style: TextStyle(fontSize: 12.5, color: p.mutedFg),
                          ),
                        ),
                        if (featured.assignedWorker!.mobile.isNotEmpty)
                          IconButton(
                            tooltip: 'Call Worker',
                            onPressed: () => launchUrl(Uri(scheme: 'tel', path: featured.assignedWorker!.mobile)),
                            icon: Icon(Icons.call_rounded, size: 18, color: p.brandInk),
                          ),
                      ],
                    ),
                  ],
                  if (featured.status == 'in_progress' && (featured.completionCode?.isNotEmpty ?? false)) ...[
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: p.heroStart,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: p.brand),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.key_rounded, size: 16, color: p.brandInk),
                          const SizedBox(width: 8),
                          Text('Handover OTP: ', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: p.brandInk)),
                          Text(
                            featured.completionCode!,
                            style: AppTheme.monoStyle(context, size: 15, weight: FontWeight.w800, color: p.brandInk),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: 18),
          const SectionHeader(title: 'Quick Actions'),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _QuickActionTile(
                  icon: Icons.add_circle_outline_rounded,
                  label: 'New Report',
                  color: p.brand,
                  onTap: onReportTap,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _QuickActionTile(
                  icon: Icons.handyman_outlined,
                  label: 'Hire Crew',
                  color: p.primary,
                  onTap: () => context.go('/hire-worker'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _QuickActionTile(
                  icon: Icons.help_outline_rounded,
                  label: 'Help & SLA',
                  color: p.warning,
                  onTap: () => context.go('/help'),
                ),
              ),
            ],
          ),
          if (tickets.isNotEmpty) ...[
            const SizedBox(height: 18),
            SectionHeader(
              title: 'Recent Activity',
              trailing: TextButton(onPressed: () => context.go('/tickets'), child: const Text('See All')),
            ),
            const SizedBox(height: 8),
            ...tickets.take(3).map((t) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: SurfaceCard(
                    onTap: () => TicketDetailSheet.show(context, t).then((_) => onRefresh()),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${t.ticketCode} · ${t.wasteType}', style: const TextStyle(fontWeight: FontWeight.w700)),
                              const SizedBox(height: 2),
                              Text(t.locationAddress, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, color: p.mutedFg)),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        StatusBadge(status: t.status),
                      ],
                    ),
                  ),
                )),
          ],
        ],
      ),
    );
  }
}

class _WorkerCockpitBody extends StatelessWidget {
  const _WorkerCockpitBody({
    required this.user,
    required this.tickets,
    required this.hires,
    required this.onRefresh,
    required this.p,
  });

  final User user;
  final List<Ticket> tickets;
  final List<HireRequest> hires;
  final Future<void> Function() onRefresh;
  final AppPalette p;

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthController>();
    final duty = context.watch<WorkerDutyController>();
    final api = context.read<PortalApi>();
    final openJobs = tickets.where((t) => !t.isClosed).toList();
    final activeHires = hires.where((h) => h.status == 'assigned').toList();
    final completed = tickets.where((t) => t.status == 'completed').length;
    final nextJob = openJobs.isNotEmpty ? openJobs.first : null;

    Future<void> toggleDuty(bool val) async {
      try {
        await duty.toggleDuty(auth, val);
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
          );
        }
      }
    }

    Future<void> advanceJob(Ticket job) async {
      try {
        if (job.status == 'in_progress') {
          final done = await WorkerHandoverSheet.show(context, job);
          if (done != null) await onRefresh();
          return;
        }
        final next = (job.status == 'pending' || job.status == 'assigned') ? 'accepted' : 'in_progress';
        await api.updateTicketStatus(ticketId: job.id, status: next);
        await onRefresh();
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
          );
        }
      }
    }

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          // Duty Status Card (`14`)
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [duty.online ? p.heroStart : p.subtleCard, p.card],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(AppTheme.cardRadius),
              border: Border.all(color: duty.online ? p.brand : p.border),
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
                          Text(
                            duty.online ? 'On Duty · Dispatch Ready' : 'Off Duty',
                            style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Operative #${user.id} · ${user.fullName}',
                            style: TextStyle(fontSize: 13, color: p.mutedFg),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: duty.online,
                      onChanged: duty.toggling ? null : toggleDuty,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Icon(
                      duty.online ? Icons.gps_fixed_rounded : Icons.gps_off_rounded,
                      size: 16,
                      color: duty.online ? p.brandInk : p.mutedFg,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        duty.gpsStatus ??
                            (duty.online
                                ? 'Live GPS + 20s heartbeat streaming'
                                : 'Toggle On Duty to receive pickups and share GPS'),
                        style: TextStyle(fontSize: 12, color: p.mutedFg, fontWeight: FontWeight.w600),
                      ),
                    ),
                    if (duty.online)
                      TextButton(
                        onPressed: duty.refreshGpsNow,
                        child: const Text('Ping GPS'),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: MetricCard(
                  label: 'Queue',
                  value: '${openJobs.length}',
                  icon: Icons.route_outlined,
                  accentColor: p.primary,
                  onTap: () => context.go('/tickets'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: MetricCard(
                  label: 'Done',
                  value: '$completed',
                  icon: Icons.task_alt_rounded,
                  accentColor: p.brand,
                  onTap: () => context.go('/tickets'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: MetricCard(
                  label: 'Rating',
                  value: user.ratingCount > 0 ? user.ratingAverage.toStringAsFixed(1) : '—',
                  icon: Icons.star_rounded,
                  accentColor: p.warning,
                ),
              ),
            ],
          ),
          if (activeHires.isNotEmpty) ...[
            const SizedBox(height: 16),
            SurfaceCard(
              color: p.primarySoft,
              borderColor: p.primary,
              onTap: () => context.go('/hire-worker'),
              child: Row(
                children: [
                  Icon(Icons.handyman_rounded, color: p.primary),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Assigned Personal Hire (${activeHires.first.requestCode}): ${activeHires.first.title ?? activeHires.first.purpose}',
                      style: TextStyle(fontWeight: FontWeight.w700, color: p.fg, fontSize: 13.5),
                    ),
                  ),
                  const Icon(Icons.chevron_right),
                ],
              ),
            ),
          ],
          const SizedBox(height: 18),
          SectionHeader(
            title: 'Priority Pickup',
            trailing: TextButton(onPressed: () => context.go('/tickets'), child: const Text('Full Queue')),
          ),
          const SizedBox(height: 8),
          if (nextJob == null)
            SurfaceCard(
              child: Text(
                duty.online
                    ? 'No open jobs right now. New city reports will appear automatically.'
                    : 'Turn On Duty above to receive automated nearby ticket assignments.',
                style: TextStyle(color: p.mutedFg),
              ),
            )
          else
            SurfaceCard(
              onTap: () => TicketDetailSheet.show(context, nextJob).then((_) => onRefresh()),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(nextJob.ticketCode, style: AppTheme.monoStyle(context, size: 13)),
                      const Spacer(),
                      PriorityBadge(priority: nextJob.priority),
                      const SizedBox(width: 6),
                      StatusBadge(status: nextJob.status),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    '${nextJob.wasteType} · ${nextJob.description}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  Text(nextJob.locationAddress, style: TextStyle(fontSize: 13, color: p.mutedFg)),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          style: nextJob.status == 'in_progress'
                              ? FilledButton.styleFrom(backgroundColor: p.success)
                              : null,
                          onPressed: () => advanceJob(nextJob),
                          icon: Icon(
                            nextJob.status == 'in_progress'
                                ? Icons.verified_rounded
                                : Icons.play_arrow_rounded,
                          ),
                          label: Text(
                            nextJob.status == 'in_progress'
                                ? 'OTP + Photo Handover'
                                : nextJob.status == 'accepted'
                                    ? 'Start Collection'
                                    : 'Accept Job',
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        onPressed: () async {
                          final dest = nextJob.hasCoordinates
                              ? '${nextJob.locationLatitude},${nextJob.locationLongitude}'
                              : Uri.encodeQueryComponent(nextJob.locationAddress);
                          await launchUrl(
                            Uri.parse('https://www.google.com/maps/dir/?api=1&destination=$dest'),
                            mode: LaunchMode.externalApplication,
                          );
                        },
                        icon: const Icon(Icons.directions_rounded, size: 18),
                        label: const Text('Go'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
