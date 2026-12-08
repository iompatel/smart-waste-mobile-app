import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../app/app_theme.dart';
import '../../core/widgets/civic_ui.dart';
import '../../models/leave_application.dart';
import '../../services/portal_api.dart';

/// Admin Leave Approval Desk (`Screen 21`).
class AdminLeavesScreen extends StatefulWidget {
  const AdminLeavesScreen({super.key});

  @override
  State<AdminLeavesScreen> createState() => _AdminLeavesScreenState();
}

class _AdminLeavesScreenState extends State<AdminLeavesScreen> {
  List<LeaveApplication> _leaves = [];
  List<int> _onLeaveIds = [];
  bool _loading = true;
  String _statusFilter = '';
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
        api.getAdminLeaves(status: _statusFilter.isEmpty ? null : _statusFilter),
        api.getWorkersOnLeave(),
      ]);
      if (!mounted) return;
      setState(() {
        _leaves = results[0] as List<LeaveApplication>;
        _onLeaveIds = results[1] as List<int>;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _approve(LeaveApplication item) async {
    try {
      await context.read<PortalApi>().reviewAdminLeave(leaveId: item.id, status: 'approved');
      if (mounted) await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
        );
      }
    }
  }

  Future<void> _reject(LeaveApplication item) async {
    final reasonCtrl = TextEditingController();
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reject Leave Request'),
        content: TextField(
          controller: reasonCtrl,
          decoration: const InputDecoration(labelText: 'Rejection Reason (Required)'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Reject')),
        ],
      ),
    );
    if (confirm != true || reasonCtrl.text.trim().isEmpty || !mounted) return;
    try {
      await context.read<PortalApi>().reviewAdminLeave(
            leaveId: item.id,
            status: 'rejected',
            rejectionReason: reasonCtrl.text.trim(),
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
          const SectionHeader(
            title: 'Leave Approvals',
            subtitle: 'Approving sets the operative off-duty & exempts auto-dispatch',
          ),
          if (_onLeaveIds.isNotEmpty) ...[
            const SizedBox(height: 12),
            SurfaceCard(
              color: p.warningSoft,
              borderColor: p.warning,
              child: Text(
                'Currently On Approved Leave Today: Worker IDs ${_onLeaveIds.map((id) => '#$id').join(', ')}',
                style: TextStyle(fontWeight: FontWeight.w700, color: p.warningInk, fontSize: 13),
              ),
            ),
          ],
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _chip('', 'All'),
                const SizedBox(width: 8),
                _chip('pending', 'Pending'),
                const SizedBox(width: 8),
                _chip('approved', 'Approved'),
                const SizedBox(width: 8),
                _chip('rejected', 'Rejected'),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (_leaves.isEmpty)
            SurfaceCard(child: Text('No leave requests found.', style: TextStyle(color: p.mutedFg)))
          else
            ..._leaves.map((item) {
              final start = DateTime.tryParse(item.startDate)?.toLocal();
              final end = DateTime.tryParse(item.endDate)?.toLocal();
              final dates = (start != null && end != null)
                  ? '${DateFormat('MMM d').format(start)} – ${DateFormat('MMM d, yyyy').format(end)}'
                  : '${item.startDate} – ${item.endDate}';
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: SurfaceCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            item.worker != null ? '${item.worker!.fullName} (#${item.workerId})' : 'Worker #${item.workerId}',
                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                          ),
                          const Spacer(),
                          StatusBadge(status: item.status),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text('${item.leaveType} · $dates', style: TextStyle(color: p.primary, fontWeight: FontWeight.w700, fontSize: 13)),
                      const SizedBox(height: 4),
                      Text(item.reason, style: TextStyle(color: p.mutedFg, fontSize: 13.5)),
                      if (item.status == 'pending') ...[
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: FilledButton.icon(
                                style: FilledButton.styleFrom(backgroundColor: p.success),
                                onPressed: () => _approve(item),
                                icon: const Icon(Icons.check_rounded, size: 17),
                                label: const Text('Approve'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () => _reject(item),
                                icon: Icon(Icons.close_rounded, size: 17, color: p.dangerInk),
                                label: Text('Reject', style: TextStyle(color: p.dangerInk)),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _chip(String status, String label) {
    return ChoiceChip(
      label: Text(label),
      selected: _statusFilter == status,
      onSelected: (_) {
        setState(() => _statusFilter = status);
        _load();
      },
    );
  }
}
