import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/app_theme.dart';
import '../../core/widgets/address_autocomplete_field.dart';
import '../../core/widgets/civic_ui.dart';
import '../../core/widgets/primary_button.dart';
import '../../features/auth/auth_controller.dart';
import '../../models/hire_request.dart';
import '../../models/user.dart';
import '../../services/portal_api.dart';

/// Hire a Worker Screen (`Screen 11`) synced with `scheduledFor` / `scheduledSlot` and role actions.
class HireRequestsScreen extends StatefulWidget {
  const HireRequestsScreen({super.key});

  @override
  State<HireRequestsScreen> createState() => _HireRequestsScreenState();
}

class _HireRequestsScreenState extends State<HireRequestsScreen> {
  List<HireRequest> _requests = [];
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
      final user = context.read<AuthController>().currentUser;
      final requests = await api.getHireRequests();
      final workers = user?.role == 'admin' ? await api.getUsers(role: 'worker') : const <User>[];
      if (!mounted) return;
      setState(() {
        _requests = requests;
        _workers = workers;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _createRequest() async {
    final user = context.read<AuthController>().currentUser;
    final created = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => _HireFormSheet(defaultAddress: user?.address ?? ''),
    );
    if (created == true && mounted) {
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Worker hire request submitted')),
        );
      }
    }
  }

  Future<void> _assignWorker(HireRequest req) async {
    final workerId = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      builder: (context) => ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          Text('Assign Worker to ${req.requestCode}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          ..._workers.map((w) => ListTile(
                leading: CircleAvatar(child: Text(w.initials)),
                title: Text(w.fullName),
                subtitle: Text('ID #${w.id} · ${w.mobile}'),
                trailing: StatusBadge(status: w.isWorkerOnlineRecent ? 'online' : 'offline'),
                onTap: () => Navigator.pop(context, w.id),
              )),
        ],
      ),
    );
    if (workerId == null || !mounted) return;
    try {
      await context.read<PortalApi>().assignHireRequest(requestId: req.id, workerId: workerId);
      if (mounted) await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
        );
      }
    }
  }

  Future<void> _completeRequest(HireRequest req) async {
    try {
      await context.read<PortalApi>().completeHireRequest(requestId: req.id);
      if (mounted) await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
        );
      }
    }
  }

  Future<void> _deleteRequest(HireRequest req) async {
    try {
      await context.read<PortalApi>().deleteHireRequest(requestId: req.id);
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
            title: role == 'admin'
                ? 'Hire Dispatch Queue'
                : role == 'worker'
                    ? 'Assigned Hired Tasks'
                    : 'Hire Dedicated Worker',
            subtitle: role == 'user' ? 'Book vetted cleanup specialists for private estates & events' : null,
            trailing: role == 'user'
                ? FilledButton.icon(
                    onPressed: _createRequest,
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Book'),
                  )
                : null,
          ),
          const SizedBox(height: 14),
          if (_requests.isEmpty)
            SurfaceCard(
              child: Text('No worker hire requests found.', style: TextStyle(color: p.mutedFg)),
            )
          else
            ..._requests.map((req) {
              final sched = DateTime.tryParse(req.scheduledFor ?? '');
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: SurfaceCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(req.requestCode, style: AppTheme.monoStyle(context, size: 12.5)),
                          const Spacer(),
                          StatusBadge(status: req.status),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(req.title ?? 'Personal Work', style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 4),
                      Text(req.purpose, style: TextStyle(fontSize: 13.5, color: p.mutedFg)),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Icon(Icons.location_on_outlined, size: 15, color: p.mutedFg),
                          const SizedBox(width: 4),
                          Expanded(child: Text(req.workAddress, style: TextStyle(fontSize: 12.5, color: p.mutedFg))),
                        ],
                      ),
                      if (sched != null) ...[
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(color: p.primarySoft, borderRadius: BorderRadius.circular(999)),
                          child: Text(
                            '${DateFormat('MMM d, yyyy').format(sched)}${req.scheduledSlot != null ? ' · ${req.scheduledSlot}' : ''}',
                            style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: p.primary),
                          ),
                        ),
                      ],
                      if (req.assignedWorker != null) ...[
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Icon(Icons.engineering_outlined, size: 16, color: p.brandInk),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'Assigned: ${req.assignedWorker!.fullName}',
                                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                              ),
                            ),
                            if (req.assignedWorker!.mobile.isNotEmpty)
                              FilledButton.tonalIcon(
                                onPressed: () => launchUrl(Uri(scheme: 'tel', path: req.assignedWorker!.mobile)),
                                icon: const Icon(Icons.call_rounded, size: 16),
                                label: const Text('Call'),
                              ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          if (role == 'admin' && req.status != 'completed')
                            FilledButton.tonalIcon(
                              onPressed: () => _assignWorker(req),
                              icon: const Icon(Icons.assignment_ind_outlined, size: 17),
                              label: Text(req.assignedWorkerId == null ? 'Assign Worker' : 'Reassign'),
                            ),
                          if (role == 'worker' && req.status == 'assigned')
                            FilledButton.icon(
                              style: FilledButton.styleFrom(backgroundColor: p.success),
                              onPressed: () => _completeRequest(req),
                              icon: const Icon(Icons.check_rounded, size: 17),
                              label: const Text('Mark Completed'),
                            ),
                          if ((role == 'user' && req.status == 'pending') || role == 'admin')
                            OutlinedButton(
                              onPressed: () => _deleteRequest(req),
                              child: Text('Delete', style: TextStyle(color: p.dangerInk)),
                            ),
                        ],
                      ),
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

class _HireFormSheet extends StatefulWidget {
  const _HireFormSheet({required this.defaultAddress});

  final String defaultAddress;

  @override
  State<_HireFormSheet> createState() => _HireFormSheetState();
}

class _HireFormSheetState extends State<_HireFormSheet> {
  static const _presets = [
    'Deep Yard Cleanup',
    'Post-Event Waste Haul',
    'Garden & Bulk Pruning',
    'Garage / Move-Out Clearout',
  ];
  static const _slots = ['08:00 - 11:00', '11:00 - 14:00', '15:00 - 18:00'];

  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController(text: 'Deep Yard Cleanup');
  final _purpose = TextEditingController();
  late final TextEditingController _address;
  DateTime _date = DateTime.now().add(const Duration(days: 1));
  String _slot = _slots.first;
  bool _saving = false;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _address = TextEditingController(text: widget.defaultAddress);
  }

  @override
  void dispose() {
    _title.dispose();
    _purpose.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = '';
    });
    try {
      await context.read<PortalApi>().createHireRequest(
            title: _title.text.trim(),
            purpose: _purpose.text.trim(),
            workAddress: _address.text.trim(),
            scheduledFor: DateFormat('yyyy-MM-dd').format(_date),
            scheduledSlot: _slot,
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
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Book a Cleanup Specialist', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              if (_error.isNotEmpty) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: p.dangerSoft, borderRadius: BorderRadius.circular(12)),
                  child: Text(_error, style: TextStyle(color: p.dangerInk, fontWeight: FontWeight.w600)),
                ),
                const SizedBox(height: 12),
              ],
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: _presets.map((preset) {
                  return ChoiceChip(
                    label: Text(preset),
                    selected: _title.text == preset,
                    onSelected: (_) => setState(() => _title.text = preset),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _title,
                decoration: const InputDecoration(labelText: 'Service Title'),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter a service title.' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _purpose,
                minLines: 2,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'Work Scope / Requirements'),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Describe the work needed.' : null,
              ),
              const SizedBox(height: 12),
              AddressAutocompleteField(
                controller: _address,
                labelText: 'Work Address',
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter the service address.' : null,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _date,
                        firstDate: DateTime.now(),
                        lastDate: DateTime.now().add(const Duration(days: 60)),
                      );
                      if (picked != null && mounted) setState(() => _date = picked);
                    },
                    icon: const Icon(Icons.calendar_today_outlined, size: 17),
                    label: Text(DateFormat('MMM d, yyyy').format(_date)),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: _slots.map((s) {
                  return ChoiceChip(
                    label: Text(s),
                    selected: _slot == s,
                    onSelected: (_) => setState(() => _slot = s),
                  );
                }).toList(),
              ),
              const SizedBox(height: 18),
              PrimaryButton(label: 'Submit Hire Request', loading: _saving, onPressed: _submit),
            ],
          ),
        ),
      ),
    );
  }
}
