import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../app/app_theme.dart';
import '../../core/widgets/civic_ui.dart';
import '../../models/ticket.dart';
import '../../models/user.dart';
import '../../services/portal_api.dart';
import '../auth/auth_controller.dart';
import 'report_waste_sheet.dart';
import 'ticket_detail_sheet.dart';
import 'worker_handover_sheet.dart';

/// Unified Tickets (Citizen `08`), Route Queue (Worker `15`), and Dispatch Oversight (Admin).
class TicketsScreen extends StatefulWidget {
  const TicketsScreen({super.key});

  @override
  State<TicketsScreen> createState() => _TicketsScreenState();
}

class _TicketsScreenState extends State<TicketsScreen> {
  List<Ticket> _tickets = [];
  List<User> _workers = [];
  bool _loading = true;
  String _error = '';
  String _filter = 'all';
  String _search = '';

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
      final role = context.read<AuthController>().currentUser?.role;
      final tickets = await api.getTickets(includeMedia: true);
      final workers = role == 'admin' ? await api.getUsers(role: 'worker') : const <User>[];
      if (!mounted) return;
      setState(() {
        _tickets = tickets;
        _workers = workers;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<Ticket> get _filtered {
    final q = _search.trim().toLowerCase();
    return _tickets.where((t) {
      final matchesFilter = switch (_filter) {
        'open' => t.status == 'pending' || t.status == 'assigned' || t.status == 'accepted',
        'in_progress' => t.status == 'in_progress',
        'completed' => t.status == 'completed',
        'cancelled' => t.status == 'cancelled',
        _ => true,
      };
      if (!matchesFilter) return false;
      if (q.isEmpty) return true;
      return [
        t.ticketCode,
        t.wasteType,
        t.description,
        t.locationAddress,
      ].join(' ').toLowerCase().contains(q);
    }).toList();
  }

  Future<void> _openCreateOrEdit([Ticket? existing]) async {
    final user = context.read<AuthController>().currentUser;
    final changed = await ReportWasteSheet.show(
      context,
      existingTicket: existing,
      defaultAddress: user?.address ?? '',
    );
    if (changed == true && mounted) {
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(existing == null ? 'Report submitted' : 'Ticket updated')),
        );
      }
    }
  }

  Future<void> _workerTransition(Ticket ticket, String nextStatus) async {
    try {
      if (nextStatus == 'completed') {
        final done = await WorkerHandoverSheet.show(context, ticket);
        if (done != null && mounted) {
          await _load();
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('${ticket.ticketCode} completed with OTP & after-photo')),
            );
          }
        }
        return;
      }
      if (nextStatus == 'cancelled') {
        final cancelled = await WorkerCancelSheet.show(context, ticket);
        if (cancelled != null && mounted) {
          await _load();
        }
        return;
      }

      await context.read<PortalApi>().updateTicketStatus(
            ticketId: ticket.id,
            status: nextStatus,
          );
      if (!mounted) return;
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${ticket.ticketCode} marked $nextStatus')),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    }
  }

  Future<void> _citizenCancel(Ticket ticket) async {
    final reasonController = TextEditingController();
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Cancel ${ticket.ticketCode}?'),
        content: TextField(
          controller: reasonController,
          decoration: const InputDecoration(labelText: 'Optional reason'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Back')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Cancel Ticket')),
        ],
      ),
    );
    if (confirm != true || !mounted) return;

    try {
      await context.read<PortalApi>().cancelTicket(
            ticketId: ticket.id,
            reason: reasonController.text.trim(),
          );
      if (mounted) await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
        );
      }
    }
  }

  Future<void> _adminAssignWorker(Ticket ticket) async {
    if (_workers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No workers available to assign.')),
      );
      return;
    }

    final workerId = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      builder: (context) => ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          Text('Assign Worker to ${ticket.ticketCode}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          ..._workers.map((w) => ListTile(
                leading: CircleAvatar(child: Text(w.initials)),
                title: Text(w.fullName),
                subtitle: Text('ID #${w.id} · ${w.isWorkerOnlineRecent ? 'Online' : 'Offline'}'),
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
    final role = context.watch<AuthController>().currentUser?.role ?? 'user';
    final isWorker = role == 'worker';
    final isCitizen = role == 'user';
    final isAdmin = role == 'admin';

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

    final items = _filtered;
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          SectionHeader(
            title: isWorker ? 'Field Route Queue' : isAdmin ? 'All Dispatch Tickets' : 'My Reports',
            subtitle: '${items.length} ticket${items.length == 1 ? '' : 's'} shown',
            trailing: isCitizen
                ? FilledButton.icon(
                    onPressed: () => _openCreateOrEdit(),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Report'),
                  )
                : null,
          ),
          const SizedBox(height: 12),
          TextField(
            onChanged: (v) => setState(() => _search = v),
            decoration: const InputDecoration(
              hintText: 'Search ticket code, waste type, or street...',
              prefixIcon: Icon(Icons.search_rounded),
              isDense: true,
            ),
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _filterChip('all', 'All (${_tickets.length})'),
                const SizedBox(width: 8),
                _filterChip('open', 'Open'),
                const SizedBox(width: 8),
                _filterChip('in_progress', 'In Progress'),
                const SizedBox(width: 8),
                _filterChip('completed', 'Completed'),
                const SizedBox(width: 8),
                _filterChip('cancelled', 'Cancelled'),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (items.isEmpty)
            SurfaceCard(
              child: Column(
                children: [
                  Icon(Icons.inbox_outlined, size: 34, color: p.mutedFg),
                  const SizedBox(height: 8),
                  Text('No matching tickets found.', style: TextStyle(color: p.mutedFg, fontWeight: FontWeight.w600)),
                ],
              ),
            )
          else
            ...items.map((ticket) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _TicketCard(
                    ticket: ticket,
                    role: role,
                    onTap: () => TicketDetailSheet.show(context, ticket).then((_) => _load()),
                    onEdit: isCitizen && (ticket.status == 'pending' || ticket.status == 'assigned')
                        ? () => _openCreateOrEdit(ticket)
                        : null,
                    onCitizenCancel: isCitizen && (ticket.status == 'pending' || ticket.status == 'assigned')
                        ? () => _citizenCancel(ticket)
                        : null,
                    onWorkerAccept: isWorker && (ticket.status == 'pending' || ticket.status == 'assigned')
                        ? () => _workerTransition(ticket, 'accepted')
                        : null,
                    onWorkerStart: isWorker && ticket.status == 'accepted'
                        ? () => _workerTransition(ticket, 'in_progress')
                        : null,
                    onWorkerComplete: isWorker && ticket.status == 'in_progress'
                        ? () => _workerTransition(ticket, 'completed')
                        : null,
                    onWorkerCancel: isWorker && !ticket.isClosed
                        ? () => _workerTransition(ticket, 'cancelled')
                        : null,
                    onAdminAssign: isAdmin && (ticket.status == 'pending' || ticket.status == 'assigned')
                        ? () => _adminAssignWorker(ticket)
                        : null,
                  ),
                )),
        ],
      ),
    );
  }

  Widget _filterChip(String id, String label) {
    return ChoiceChip(
      label: Text(label),
      selected: _filter == id,
      onSelected: (_) => setState(() => _filter = id),
    );
  }
}

class _TicketCard extends StatelessWidget {
  const _TicketCard({
    required this.ticket,
    required this.role,
    required this.onTap,
    this.onEdit,
    this.onCitizenCancel,
    this.onWorkerAccept,
    this.onWorkerStart,
    this.onWorkerComplete,
    this.onWorkerCancel,
    this.onAdminAssign,
  });

  final Ticket ticket;
  final String role;
  final VoidCallback onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onCitizenCancel;
  final VoidCallback? onWorkerAccept;
  final VoidCallback? onWorkerStart;
  final VoidCallback? onWorkerComplete;
  final VoidCallback? onWorkerCancel;
  final VoidCallback? onAdminAssign;

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.paletteOf(context);
    final showOtp = role == 'user' &&
        ticket.status == 'in_progress' &&
        (ticket.completionCode?.isNotEmpty ?? false);
    final scheduledDt = DateTime.tryParse(ticket.scheduledFor ?? '');

    return SurfaceCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  ticket.ticketCode,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.monoStyle(context, size: 12.5),
                ),
              ),
              PriorityBadge(priority: ticket.priority),
              const SizedBox(width: 6),
              StatusBadge(status: ticket.status),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            '${ticket.wasteType} · ${ticket.description}',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Icon(Icons.location_on_outlined, size: 15, color: p.mutedFg),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  ticket.locationAddress,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12.5, color: p.mutedFg),
                ),
              ),
            ],
          ),
          if (scheduledDt != null) ...[
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(color: p.primarySoft, borderRadius: BorderRadius.circular(999)),
              child: Text(
                'Scheduled ${DateFormat('MMM d').format(scheduledDt)}${ticket.scheduledSlot != null ? ' · ${ticket.scheduledSlot}' : ''}',
                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: p.primary),
              ),
            ),
          ],
          if (showOtp) ...[
            const SizedBox(height: 10),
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
                  const SizedBox(width: 6),
                  Text('Completion OTP: ', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: p.brandInk)),
                  Text(ticket.completionCode!, style: AppTheme.monoStyle(context, size: 14, weight: FontWeight.w800, color: p.brandInk)),
                ],
              ),
            ),
          ],
          if (onWorkerAccept != null ||
              onWorkerStart != null ||
              onWorkerComplete != null ||
              onEdit != null ||
              onAdminAssign != null) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (onWorkerAccept != null)
                  FilledButton.icon(
                    onPressed: onWorkerAccept,
                    icon: const Icon(Icons.check_rounded, size: 17),
                    label: const Text('Accept Job'),
                  ),
                if (onWorkerStart != null)
                  FilledButton.icon(
                    onPressed: onWorkerStart,
                    icon: const Icon(Icons.play_arrow_rounded, size: 18),
                    label: const Text('Start Collection'),
                  ),
                if (onWorkerComplete != null)
                  FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: p.success),
                    onPressed: onWorkerComplete,
                    icon: const Icon(Icons.verified_rounded, size: 17),
                    label: const Text('OTP + Photo Handover'),
                  ),
                if (onWorkerCancel != null)
                  OutlinedButton(
                    onPressed: onWorkerCancel,
                    child: Text('Query / Cancel', style: TextStyle(color: p.dangerInk)),
                  ),
                if (onEdit != null)
                  OutlinedButton.icon(
                    onPressed: onEdit,
                    icon: const Icon(Icons.edit_outlined, size: 16),
                    label: const Text('Edit'),
                  ),
                if (onCitizenCancel != null)
                  OutlinedButton(
                    onPressed: onCitizenCancel,
                    child: Text('Cancel', style: TextStyle(color: p.dangerInk)),
                  ),
                if (onAdminAssign != null)
                  FilledButton.tonalIcon(
                    onPressed: onAdminAssign,
                    icon: const Icon(Icons.engineering_outlined, size: 17),
                    label: const Text('Assign Worker'),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
