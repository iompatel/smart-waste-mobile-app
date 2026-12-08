import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../app/app_theme.dart';
import '../../core/widgets/civic_ui.dart';
import '../../core/widgets/primary_button.dart';
import '../../models/leave_application.dart';
import '../../services/portal_api.dart';

/// Worker My Leaves Screen (`Screen 18`).
class WorkerLeavesScreen extends StatefulWidget {
  const WorkerLeavesScreen({super.key});

  @override
  State<WorkerLeavesScreen> createState() => _WorkerLeavesScreenState();
}

class _WorkerLeavesScreenState extends State<WorkerLeavesScreen> {
  List<LeaveApplication> _leaves = [];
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
      final list = await context.read<PortalApi>().getWorkerLeaves();
      if (!mounted) return;
      setState(() => _leaves = list);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _applyLeave() async {
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => const _ApplyLeaveSheet(),
    );
    if (ok == true && mounted) await _load();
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
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          SectionHeader(
            title: 'My Leave Requests',
            subtitle: 'Approved leaves automatically pause dispatch assignments',
            trailing: FilledButton.icon(
              onPressed: _applyLeave,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Apply'),
            ),
          ),
          const SizedBox(height: 14),
          if (_leaves.isEmpty)
            SurfaceCard(
              child: Text(
                'No leave applications submitted yet.',
                style: TextStyle(color: p.mutedFg),
              ),
            )
          else
            ..._leaves.map((item) {
              final start = DateTime.tryParse(item.startDate)?.toLocal();
              final end = DateTime.tryParse(item.endDate)?.toLocal();
              final dateRange = (start != null && end != null)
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
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(color: p.primarySoft, borderRadius: BorderRadius.circular(999)),
                            child: Text(item.leaveType, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: p.primary)),
                          ),
                          const Spacer(),
                          StatusBadge(status: item.status),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(dateRange, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                      const SizedBox(height: 4),
                      Text(item.reason, style: TextStyle(fontSize: 13.5, color: p.mutedFg)),
                      if (item.status == 'rejected' && (item.rejectionReason?.isNotEmpty ?? false)) ...[
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(color: p.dangerSoft, borderRadius: BorderRadius.circular(12)),
                          child: Text(
                            'Admin Note: ${item.rejectionReason!}',
                            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: p.dangerInk),
                          ),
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
}

class _ApplyLeaveSheet extends StatefulWidget {
  const _ApplyLeaveSheet();

  @override
  State<_ApplyLeaveSheet> createState() => _ApplyLeaveSheetState();
}

class _ApplyLeaveSheetState extends State<_ApplyLeaveSheet> {
  DateTime _start = DateTime.now().add(const Duration(days: 1));
  DateTime _end = DateTime.now().add(const Duration(days: 1));
  String _type = LeaveApplication.validTypes.first;
  final _reason = TextEditingController();
  bool _saving = false;
  String _error = '';

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _pickDates() async {
    final now = DateTime.now();
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 180)),
      initialDateRange: DateTimeRange(start: _start, end: _end),
    );
    if (range != null && mounted) {
      setState(() {
        _start = range.start;
        _end = range.end;
      });
    }
  }

  Future<void> _submit() async {
    if (_reason.text.trim().isEmpty) {
      setState(() => _error = 'Provide a reason for your leave request.');
      return;
    }
    setState(() {
      _saving = true;
      _error = '';
    });
    try {
      await context.read<PortalApi>().applyLeave(
            startDate: DateFormat('yyyy-MM-dd').format(_start),
            endDate: DateFormat('yyyy-MM-dd').format(_end),
            leaveType: _type,
            reason: _reason.text.trim(),
          );
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.paletteOf(context);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Apply for Leave', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            if (_error.isNotEmpty) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: p.dangerSoft, borderRadius: BorderRadius.circular(12)),
                child: Text(_error, style: TextStyle(color: p.dangerInk, fontWeight: FontWeight.w600)),
              ),
              const SizedBox(height: 12),
            ],
            OutlinedButton.icon(
              onPressed: _pickDates,
              icon: const Icon(Icons.date_range_outlined),
              label: Text('${DateFormat('MMM d').format(_start)} – ${DateFormat('MMM d, yyyy').format(_end)}'),
            ),
            const SizedBox(height: 14),
            Text('Leave Type', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: p.mutedFg)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: LeaveApplication.validTypes.map((type) {
                return ChoiceChip(
                  label: Text(type),
                  selected: _type == type,
                  onSelected: (_) => setState(() => _type = type),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _reason,
              minLines: 2,
              maxLines: 4,
              decoration: const InputDecoration(labelText: 'Reason / Coverage Notes'),
            ),
            const SizedBox(height: 18),
            PrimaryButton(label: 'Submit Leave Application', loading: _saving, onPressed: _submit),
          ],
        ),
      ),
    );
  }
}
