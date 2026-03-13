import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../features/auth/auth_controller.dart';
import '../../models/hire_request.dart';
import '../../models/user.dart';
import '../../services/portal_api.dart';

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
      final workers =
          user?.role == 'admin' ? (await api.getUsers()).where((u) => u.role == 'worker').toList() : <User>[];

      if (!mounted) return;
      setState(() {
        _requests = requests;
        _workers = workers;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  Future<void> _createRequest() async {
    final api = context.read<PortalApi>();
    final result = await showModalBottomSheet<_HireRequestFormResult>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: const HireRequestForm(),
      ),
    );

    if (result == null) return;

    try {
      await api.createHireRequest(
            title: result.title,
            purpose: result.purpose,
            workAddress: result.workAddress,
          );
      if (!mounted) return;
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Hire request submitted')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _assignRequest(HireRequest request) async {
    final api = context.read<PortalApi>();
    final selectedWorkerId = await showDialog<int>(
      context: context,
      builder: (context) => _WorkerPickerDialog(workers: _workers),
    );

    if (selectedWorkerId == null) return;

    try {
      await api.assignHireRequest(
            requestId: request.id,
            workerId: selectedWorkerId,
          );
      if (!mounted) return;
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Worker assigned')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _completeRequest(HireRequest request) async {
    final api = context.read<PortalApi>();
    try {
      await api.completeHireRequest(requestId: request.id);
      if (!mounted) return;
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Marked completed')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _deleteRequest(HireRequest request) async {
    final api = context.read<PortalApi>();
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete request?'),
        content: Text('Delete ${request.requestCode}?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await api.deleteHireRequest(requestId: request.id);
      if (!mounted) return;
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Deleted')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _openDirections(String address) async {
    final query = Uri.encodeComponent(address);
    final url = Uri.parse('https://www.google.com/maps/search/?api=1&query=$query');
    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to open Google Maps.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthController>().currentUser;
    final role = user?.role ?? '';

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
              FilledButton.icon(
                onPressed: _load,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    final canCreate = role == 'user';

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _requests.length + 1,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          if (index == 0) {
            return Row(
              children: [
                Expanded(
                  child: Text(
                    role == 'admin' ? 'Assign Worker' : (role == 'worker' ? 'Hired Task' : 'Hire Worker'),
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                if (canCreate)
                  FilledButton.icon(
                    onPressed: _createRequest,
                    icon: const Icon(Icons.add),
                    label: const Text('New'),
                  ),
              ],
            );
          }

          final request = _requests[index - 1];
          final canDelete = role == 'admin' || (role == 'user' && request.status == 'pending');
          final canAssign = role == 'admin' && request.status == 'pending';
          final canComplete = role == 'worker' && request.status == 'assigned' && request.assignedWorkerId == user?.id;

          return Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          request.requestCode,
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                      _StatusChip(status: request.status),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    request.title?.trim().isNotEmpty == true ? request.title!.trim() : 'Personal Work',
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 6),
                  Text(request.purpose),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Icon(Icons.place_outlined, size: 18),
                      const SizedBox(width: 6),
                      Expanded(child: Text(request.workAddress)),
                      if (role != 'user')
                        IconButton(
                          tooltip: 'Directions',
                          onPressed: () => _openDirections(request.workAddress),
                          icon: const Icon(Icons.directions_outlined),
                        ),
                    ],
                  ),
                  if (request.assignedWorker != null) ...[
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        const Icon(Icons.badge_outlined, size: 18),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Assigned: ${request.assignedWorker!.firstName} ${request.assignedWorker!.lastName} (${request.assignedWorker!.mobile})',
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Spacer(),
                      if (canAssign)
                        FilledButton(
                          onPressed: () => _assignRequest(request),
                          child: const Text('Assign'),
                        ),
                      if (canComplete)
                        FilledButton(
                          onPressed: () => _completeRequest(request),
                          child: const Text('Complete'),
                        ),
                      if (canDelete)
                        IconButton(
                          tooltip: 'Delete',
                          onPressed: () => _deleteRequest(request),
                          icon: const Icon(Icons.delete_outline),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final normalized = status.replaceAll('_', ' ');
    final color = switch (status) {
      'pending' => scheme.tertiary,
      'assigned' => scheme.primary,
      'completed' => scheme.secondary,
      'cancelled' => scheme.error,
      _ => scheme.outline,
    };

    return Chip(
      label: Text(normalized),
      labelStyle: TextStyle(color: color),
      side: BorderSide(color: color.withValues(alpha: 0.5)),
      backgroundColor: color.withValues(alpha: 0.08),
    );
  }
}

class _HireRequestFormResult {
  const _HireRequestFormResult({
    required this.title,
    required this.purpose,
    required this.workAddress,
  });

  final String title;
  final String purpose;
  final String? workAddress;
}

class HireRequestForm extends StatefulWidget {
  const HireRequestForm({super.key});

  @override
  State<HireRequestForm> createState() => _HireRequestFormState();
}

class _HireRequestFormState extends State<HireRequestForm> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController(text: 'Personal Work');
  final _purpose = TextEditingController();
  final _workAddress = TextEditingController();

  @override
  void dispose() {
    _title.dispose();
    _purpose.dispose();
    _workAddress.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    Navigator.pop(
      context,
      _HireRequestFormResult(
        title: _title.text.trim(),
        purpose: _purpose.text.trim(),
        workAddress: _workAddress.text.trim().isEmpty ? null : _workAddress.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Request a worker',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _title,
              decoration: const InputDecoration(labelText: 'Title'),
              validator: (v) => (v ?? '').trim().isEmpty ? 'Title is required.' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _purpose,
              minLines: 3,
              maxLines: 6,
              decoration: const InputDecoration(labelText: 'Purpose'),
              validator: (v) => (v ?? '').trim().isEmpty ? 'Purpose is required.' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _workAddress,
              decoration: const InputDecoration(labelText: 'Work address (optional)'),
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: _submit,
              icon: const Icon(Icons.send_outlined),
              label: const Text('Submit'),
            ),
          ],
        ),
      ),
    );
  }
}

class _WorkerPickerDialog extends StatefulWidget {
  const _WorkerPickerDialog({required this.workers});

  final List<User> workers;

  @override
  State<_WorkerPickerDialog> createState() => _WorkerPickerDialogState();
}

class _WorkerPickerDialogState extends State<_WorkerPickerDialog> {
  int? _selectedWorkerId;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Select worker'),
      content: SizedBox(
        width: 420,
        child: DropdownButtonFormField<int>(
          initialValue: _selectedWorkerId,
          decoration: const InputDecoration(labelText: 'Worker'),
          items: widget.workers
              .map(
                (worker) => DropdownMenuItem<int>(
                  value: worker.id,
                  child: Text('${worker.firstName} ${worker.lastName} (${worker.mobile})'),
                ),
              )
              .toList(),
          onChanged: (value) => setState(() => _selectedWorkerId = value),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(
          onPressed: _selectedWorkerId == null ? null : () => Navigator.pop(context, _selectedWorkerId),
          child: const Text('Assign'),
        ),
      ],
    );
  }
}
