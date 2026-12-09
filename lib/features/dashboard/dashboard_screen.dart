import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/app_flavor.dart';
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

/// Role-tailored Home screen: Redesigned Citizen Studio (`SmartWaste Citizen`)
/// or Tactical Worker Cockpit (`SmartWaste Worker`).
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

    if (AppFlavorConfig.isWorker || user?.role == 'worker') {
      if (user == null) {
        return const Center(child: Text('Sign in to open Field Cockpit.'));
      }
      return _WorkerCockpitBody(
        user: user,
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
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
        children: [
          // Redesigned Emerald Studio Hero Banner
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: AppTheme.brandHeroGradient(AppFlavor.citizen),
              borderRadius: BorderRadius.circular(26),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF065F46).withValues(alpha: 0.24),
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
                              color: Colors.white.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              active.isEmpty
                                  ? 'All pickups clear'
                                  : '${active.length} active request${active.length == 1 ? '' : 's'}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Hello, ${user?.firstName.isNotEmpty == true ? user!.firstName : 'Resident'}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 23,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.4,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Report waste in seconds and verify handover via 6-digit OTP.',
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.white.withValues(alpha: 0.88),
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      children: [
                        ScoreRing(
                          percent: ratio,
                          centerLabel: pctLabel,
                          size: 80,
                          color: Colors.white,
                          trackColor: Colors.white.withValues(alpha: 0.22),
                          textColor: Colors.white,
                        ),
                        const SizedBox(height: 5),
                        Text(
                          'Resolved',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: Colors.white.withValues(alpha: 0.9),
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
                          foregroundColor: const Color(0xFF065F46),
                        ),
                        onPressed: onReportTap,
                        icon: const Icon(Icons.add_a_photo_outlined, size: 18),
                        label: const Text('Report Waste'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: BorderSide(color: Colors.white.withValues(alpha: 0.45)),
                        ),
                        onPressed: () => context.go('/hire-worker'),
                        icon: const Icon(Icons.handyman_outlined, size: 18),
                        label: const Text('Hire Crew'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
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
            const SizedBox(height: 20),
            SectionHeader(
              title: 'Live Pickup Spotlight',
              subtitle: 'Real-time operative dispatch & verification code',
              trailing: TextButton(
                onPressed: () => TicketDetailSheet.show(context, featured).then((_) => onRefresh()),
                child: const Text('Track Live'),
              ),
            ),
            const SizedBox(height: 8),
            SurfaceCard(
              borderColor: p.brand.withValues(alpha: 0.5),
              onTap: () => TicketDetailSheet.show(context, featured).then((_) => onRefresh()),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                        decoration: BoxDecoration(
                          color: p.subtleCard,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(featured.ticketCode, style: AppTheme.monoStyle(context, size: 12.5)),
                      ),
                      const Spacer(),
                      StatusBadge(status: featured.status),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    '${featured.wasteType} · ${featured.locationAddress}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                  ),
                  if (featured.assignedWorker != null) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: p.subtleCard,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.engineering_outlined, size: 16, color: p.primary),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Operative: ${featured.assignedWorker!.fullName}',
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                            ),
                          ),
                          if (featured.assignedWorker!.mobile.isNotEmpty)
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              tooltip: 'Call Worker',
                              onPressed: () =>
                                  launchUrl(Uri(scheme: 'tel', path: featured.assignedWorker!.mobile)),
                              icon: Icon(Icons.call_rounded, size: 18, color: p.brandInk),
                            ),
                        ],
                      ),
                    ),
                  ],
                  if (featured.status == 'in_progress' &&
                      (featured.completionCode?.isNotEmpty ?? false)) ...[
                    const SizedBox(height: 10),
                    InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () {
                        Clipboard.setData(ClipboardData(text: featured.completionCode!));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Handover OTP copied')),
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: p.heroStart,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: p.brand),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.key_rounded, size: 17, color: p.brandInk),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                'Share OTP after pickup: ',
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: p.brandInk),
                              ),
                            ),
                            Text(
                              featured.completionCode!,
                              style: AppTheme.monoStyle(
                                context,
                                size: 16,
                                weight: FontWeight.w800,
                                color: p.brandInk,
                              ),
                            ),
                            const Spacer(),
                            Icon(Icons.copy_rounded, size: 16, color: p.brandInk),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: 20),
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
                  icon: Icons.receipt_long_outlined,
                  label: 'My Reports',
                  color: p.primary,
                  onTap: () => context.go('/tickets'),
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
            const SizedBox(height: 20),
            SectionHeader(
              title: 'Recent Activity',
              trailing: TextButton(onPressed: () => context.go('/tickets'), child: const Text('See All')),
            ),
            const SizedBox(height: 8),
            ...tickets.take(4).map((t) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: SurfaceCard(
                    onTap: () => TicketDetailSheet.show(context, t).then((_) => onRefresh()),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: p.brandSoft,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(Icons.delete_outline_rounded, color: p.brandInk, size: 20),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${t.ticketCode} · ${t.wasteType}',
                                  style: const TextStyle(fontWeight: FontWeight.w700)),
                              const SizedBox(height: 2),
                              Text(
                                t.locationAddress,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 12.5, color: p.mutedFg),
                              ),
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
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
        children: [
          // Tactical Worker Duty Banner
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: duty.online ? AppTheme.brandHeroGradient(AppFlavor.worker) : null,
              color: duty.online ? null : p.card,
              borderRadius: BorderRadius.circular(26),
              border: Border.all(
                color: duty.online ? Colors.white.withValues(alpha: 0.16) : p.border,
              ),
              boxShadow: duty.online
                  ? [
                      BoxShadow(
                        color: const Color(0xFF0F172A).withValues(alpha: 0.24),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ]
                  : null,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: duty.online
                            ? Colors.white.withValues(alpha: 0.16)
                            : p.subtleCard,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: duty.online ? const Color(0xFF34D399) : p.mutedFg,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            duty.online ? 'ON DUTY · GPS LIVE' : 'OFF DUTY',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.7,
                              color: duty.online ? Colors.white : p.mutedFg,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    Switch(
                      value: duty.online,
                      activeThumbColor: Colors.white,
                      activeTrackColor: p.brand,
                      onChanged: duty.toggling ? null : toggleDuty,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  'Operative #${user.id} · ${user.fullName}',
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                    color: duty.online ? Colors.white : p.fg,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Icon(
                      duty.online ? Icons.gps_fixed_rounded : Icons.gps_off_rounded,
                      size: 16,
                      color: duty.online ? Colors.white.withValues(alpha: 0.9) : p.mutedFg,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        duty.gpsStatus ??
                            (duty.online
                                ? 'Live GPS + 20s dispatch heartbeat active'
                                : 'Toggle switch On Duty to stream live GPS and claim routes'),
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: duty.online ? Colors.white.withValues(alpha: 0.88) : p.mutedFg,
                        ),
                      ),
                    ),
                    if (duty.online)
                      TextButton(
                        style: TextButton.styleFrom(foregroundColor: Colors.white),
                        onPressed: duty.refreshGpsNow,
                        child: const Text('Sync GPS'),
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
                  label: 'Active Queue',
                  value: '${openJobs.length}',
                  icon: Icons.route_outlined,
                  accentColor: p.primary,
                  onTap: () => context.go('/tickets'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: MetricCard(
                  label: 'Completed',
                  value: '$completed',
                  icon: Icons.task_alt_rounded,
                  accentColor: p.brand,
                  onTap: () => context.go('/tickets'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: MetricCard(
                  label: 'Hired Jobs',
                  value: '${activeHires.length}',
                  icon: Icons.handyman_outlined,
                  accentColor: p.primary,
                  onTap: () => context.go('/hire-worker'),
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
              color: p.warningSoft,
              borderColor: p.warning,
              onTap: () => context.go('/hire-worker'),
              child: Row(
                children: [
                  Icon(Icons.handyman_rounded, color: p.warningInk),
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
            title: 'Priority Pickup Stop',
            trailing: TextButton(onPressed: () => context.go('/tickets'), child: const Text('Full Queue')),
          ),
          const SizedBox(height: 8),
          if (nextJob == null)
            SurfaceCard(
              child: Text(
                duty.online
                    ? 'No open jobs right now. New city reports will route to you automatically.'
                    : 'Toggle On Duty above to receive nearby waste collection assignments.',
                style: TextStyle(color: p.mutedFg),
              ),
            )
          else
            SurfaceCard(
              borderColor: p.primary.withValues(alpha: 0.45),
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
                    style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(Icons.location_on_outlined, size: 16, color: p.mutedFg),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          nextJob.locationAddress,
                          style: TextStyle(fontSize: 13, color: p.mutedFg),
                        ),
                      ),
                    ],
                  ),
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
                      if (nextJob.requester?.mobile.isNotEmpty ?? false) ...[
                        const SizedBox(width: 6),
                        IconButton.outlined(
                          tooltip: 'Call Resident',
                          onPressed: () => launchUrl(
                            Uri(scheme: 'tel', path: nextJob.requester!.mobile),
                          ),
                          icon: Icon(Icons.call_rounded, size: 18, color: p.primary),
                        ),
                      ],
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
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 21),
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
