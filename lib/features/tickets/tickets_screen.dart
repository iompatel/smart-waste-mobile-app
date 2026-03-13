import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'dart:convert';
import 'dart:typed_data';
import 'package:url_launcher/url_launcher.dart';

import '../../features/auth/auth_controller.dart';
import '../../models/ticket.dart';
import '../../services/portal_api.dart';

class TicketsScreen extends StatefulWidget {
  const TicketsScreen({super.key});

  @override
  State<TicketsScreen> createState() => _TicketsScreenState();
}

class _TicketsScreenState extends State<TicketsScreen> {
  List<Ticket> _tickets = [];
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
      final tickets = await api.getTickets();
      if (!mounted) return;
      setState(() {
        _tickets = tickets;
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

  Future<void> _openTicketForm({Ticket? ticket}) async {
    final auth = context.read<AuthController>();
    final api = context.read<PortalApi>();
    final user = auth.currentUser;
    if (user == null) return;

    final result = await showModalBottomSheet<_TicketFormResult>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: SingleChildScrollView(
          child: TicketForm(
            initial: ticket,
            defaultLocation: user.address,
          ),
        ),
      ),
    );

    if (result == null) return;

    try {
      if (ticket == null) {
        await api.createTicket(result.payload);
      } else {
        await api.updateTicket(ticket.id, result.payload);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ticket saved')),
      );
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  Future<void> _deleteTicket(Ticket ticket) async {
    final api = context.read<PortalApi>();
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete ticket?'),
        content: Text('Delete ${ticket.ticketCode}? This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await api.deleteTicket(ticket.id);
      if (!mounted) return;
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ticket deleted')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  Future<void> _markCompleted(Ticket ticket) async {
    final api = context.read<PortalApi>();
    try {
      await api.updateTicket(ticket.id, {'status': 'completed'});
      if (!mounted) return;
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ticket marked completed')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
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
    final role = user?.role;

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

    return Stack(
      children: [
        RefreshIndicator(
          onRefresh: _load,
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: _tickets.length + 1,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              if (index == 0) {
                return _TicketsHeader(
                  canCreate: canCreate,
                  onCreate: () => _openTicketForm(),
                );
              }

              final ticket = _tickets[index - 1];
              final canEdit = role == 'user' && user != null && ticket.userId == user.id;
              final canDelete = role == 'admin' || (role == 'user' && user != null && ticket.userId == user.id);
              final canWorkerComplete = role == 'worker' && ticket.status != 'completed';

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
                              ticket.ticketCode,
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ),
                          _StatusChip(status: ticket.status),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        ticket.wasteType,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 4),
                      Text(ticket.description),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(Icons.place_outlined, size: 18),
                          const SizedBox(width: 6),
                          Expanded(child: Text(ticket.locationAddress)),
                          if (role != 'user')
                            IconButton(
                              tooltip: 'Directions',
                              onPressed: () => _openDirections(ticket.locationAddress),
                              icon: const Icon(Icons.directions_outlined),
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          _PriorityChip(priority: ticket.priority),
                          const Spacer(),
                          if (ticket.mediaData != null && ticket.mediaData!.isNotEmpty)
                            IconButton(
                              tooltip: 'View attachment',
                              onPressed: () => showDialog<void>(
                                context: context,
                                builder: (context) => _MediaPreviewDialog(dataUrl: ticket.mediaData!),
                              ),
                              icon: const Icon(Icons.image_outlined),
                            ),
                          if (canEdit)
                            IconButton(
                              tooltip: 'Edit',
                              onPressed: () => _openTicketForm(ticket: ticket),
                              icon: const Icon(Icons.edit_outlined),
                            ),
                          if (canDelete)
                            IconButton(
                              tooltip: 'Delete',
                              onPressed: () => _deleteTicket(ticket),
                              icon: const Icon(Icons.delete_outline),
                            ),
                          if (canWorkerComplete)
                            FilledButton(
                              onPressed: () => _markCompleted(ticket),
                              child: const Text('Complete'),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _TicketsHeader extends StatelessWidget {
  const _TicketsHeader({required this.canCreate, required this.onCreate});

  final bool canCreate;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            'Tickets',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
        if (canCreate)
          FilledButton.icon(
            onPressed: onCreate,
            icon: const Icon(Icons.add),
            label: const Text('New'),
          ),
      ],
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
      'in_progress' => scheme.primary,
      'completed' => scheme.secondary,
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

class _PriorityChip extends StatelessWidget {
  const _PriorityChip({required this.priority});

  final String priority;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = switch (priority) {
      'high' => scheme.error,
      'medium' => scheme.primary,
      'low' => scheme.secondary,
      _ => scheme.outline,
    };

    return Chip(
      label: Text(priority.toUpperCase()),
      labelStyle: TextStyle(color: color),
      side: BorderSide(color: color.withValues(alpha: 0.5)),
      backgroundColor: color.withValues(alpha: 0.08),
    );
  }
}

class _TicketFormResult {
  const _TicketFormResult(this.payload);

  final Map<String, dynamic> payload;
}

class TicketForm extends StatefulWidget {
  const TicketForm({super.key, this.initial, required this.defaultLocation});

  final Ticket? initial;
  final String defaultLocation;

  @override
  State<TicketForm> createState() => _TicketFormState();
}

class _TicketFormState extends State<TicketForm> {
  final _formKey = GlobalKey<FormState>();
  final _picker = ImagePicker();

  late final TextEditingController _wasteType;
  late final TextEditingController _description;
  late final TextEditingController _locationAddress;
  String _priority = 'medium';
  String? _mediaDataUrl;

  final _wasteTypes = const [
    'Dry Waste',
    'Wet Waste',
    'Mixed Waste',
    'Plastic Waste',
    'Paper Waste',
    'Glass Waste',
    'Metal Waste',
    'Organic Waste',
    'Medical Waste',
    'E-Waste',
    'Hazardous Waste',
    'Construction & Debris',
  ];

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    _wasteType = TextEditingController(text: initial?.wasteType ?? '');
    _description = TextEditingController(text: initial?.description ?? '');
    _locationAddress = TextEditingController(text: initial?.locationAddress ?? widget.defaultLocation);
    _priority = initial?.priority ?? 'medium';
    _mediaDataUrl = initial?.mediaData;
  }

  @override
  void dispose() {
    _wasteType.dispose();
    _description.dispose();
    _locationAddress.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    final file = await _picker.pickImage(source: source, imageQuality: 85);
    if (file == null) return;
    final bytes = await file.readAsBytes();
    final base64 = base64Encode(bytes);
    final mime = _guessMime(file.name);
    setState(() {
      _mediaDataUrl = 'data:$mime;base64,$base64';
    });
  }

  String _guessMime(String filename) {
    final lower = filename.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    return 'image/jpeg';
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final payload = <String, dynamic>{
      'wasteType': _wasteType.text.trim(),
      'description': _description.text.trim(),
      'locationAddress': _locationAddress.text.trim(),
      'priority': _priority,
      'mediaData': _mediaDataUrl,
    };

    Navigator.pop(context, _TicketFormResult(payload));
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.initial == null ? 'Create Ticket' : 'Edit Ticket',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _wasteTypes.contains(_wasteType.text) ? _wasteType.text : null,
              decoration: const InputDecoration(labelText: 'Waste type'),
              items: _wasteTypes
                  .map((type) => DropdownMenuItem(value: type, child: Text(type)))
                  .toList(),
              onChanged: (value) {
                _wasteType.text = value ?? '';
              },
              validator: (value) => (value ?? '').isEmpty ? 'Waste type is required.' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _description,
              minLines: 3,
              maxLines: 6,
              decoration: const InputDecoration(labelText: 'Description'),
              validator: (value) {
                final text = (value ?? '').trim();
                if (text.isEmpty) return 'Description is required.';
                if (text.length < 10) return 'Description must be at least 10 characters.';
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _locationAddress,
              decoration: const InputDecoration(labelText: 'Location address'),
              validator: (value) => (value ?? '').trim().isEmpty ? 'Location is required.' : null,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _priority,
              decoration: const InputDecoration(labelText: 'Priority'),
              items: const [
                DropdownMenuItem(value: 'low', child: Text('Low')),
                DropdownMenuItem(value: 'medium', child: Text('Medium')),
                DropdownMenuItem(value: 'high', child: Text('High')),
              ],
              onChanged: (value) => _priority = value ?? 'medium',
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                FilledButton.tonalIcon(
                  onPressed: () => _pickImage(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_outlined),
                  label: const Text('Gallery'),
                ),
                const SizedBox(width: 10),
                FilledButton.tonalIcon(
                  onPressed: () => _pickImage(ImageSource.camera),
                  icon: const Icon(Icons.photo_camera_outlined),
                  label: const Text('Camera'),
                ),
                const Spacer(),
                if (_mediaDataUrl != null && _mediaDataUrl!.isNotEmpty)
                  IconButton(
                    tooltip: 'Remove attachment',
                    onPressed: () => setState(() => _mediaDataUrl = null),
                    icon: Icon(Icons.close, color: scheme.error),
                  ),
              ],
            ),
            if (_mediaDataUrl != null && _mediaDataUrl!.isNotEmpty) ...[
              const SizedBox(height: 8),
              _MediaPreviewInline(dataUrl: _mediaDataUrl!),
            ],
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: _submit,
              icon: const Icon(Icons.save_outlined),
              label: const Text('Save'),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

class _MediaPreviewDialog extends StatelessWidget {
  const _MediaPreviewDialog({required this.dataUrl});

  final String dataUrl;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Attachment'),
      content: SizedBox(
        width: 360,
        child: _MediaPreviewInline(dataUrl: dataUrl),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
      ],
    );
  }
}

class _MediaPreviewInline extends StatelessWidget {
  const _MediaPreviewInline({required this.dataUrl});

  final String dataUrl;

  Uint8List? _decode() {
    final parts = dataUrl.split(',');
    if (parts.length < 2) return null;
    try {
      return base64Decode(parts.last);
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final bytes = _decode();
    if (bytes == null) {
      return const Text('Unable to preview attachment.');
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Image.memory(bytes, fit: BoxFit.cover),
    );
  }
}
