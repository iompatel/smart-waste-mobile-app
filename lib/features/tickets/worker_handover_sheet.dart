import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../app/app_theme.dart';
import '../../core/widgets/civic_ui.dart';
import '../../core/widgets/primary_button.dart';
import '../../models/ticket.dart';
import '../../services/portal_api.dart';

/// Worker Verified Handover Bottom Sheet (`Screen 16`) requiring 6-digit OTP + after-photo.
class WorkerHandoverSheet extends StatefulWidget {
  const WorkerHandoverSheet({super.key, required this.ticket});

  final Ticket ticket;

  static Future<Ticket?> show(BuildContext context, Ticket ticket) {
    return showModalBottomSheet<Ticket>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => WorkerHandoverSheet(ticket: ticket),
    );
  }

  @override
  State<WorkerHandoverSheet> createState() => _WorkerHandoverSheetState();
}

class _WorkerHandoverSheetState extends State<WorkerHandoverSheet> {
  final _otpController = TextEditingController();
  final _picker = ImagePicker();
  String? _afterPhoto;
  bool _submitting = false;
  String _error = '';

  @override
  void dispose() {
    _otpController.dispose();
    super.dispose();
  }

  Future<void> _captureAfterPhoto(ImageSource source) async {
    try {
      final file = await _picker.pickImage(
        source: source,
        maxWidth: 1400,
        maxHeight: 1400,
        imageQuality: 78,
      );
      if (file == null) return;
      final dataUrl = await ImageDataHelper.xFileToDataUrl(file);
      if (!mounted) return;
      setState(() {
        _afterPhoto = dataUrl;
        _error = '';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    }
  }

  Future<void> _submit() async {
    final otp = _otpController.text.trim();
    if (!RegExp(r'^\d{6}$').hasMatch(otp)) {
      setState(() => _error = 'Enter the exact 6-digit completion OTP shown on the citizen phone.');
      return;
    }
    if (_afterPhoto == null) {
      setState(() => _error = 'Attach a clear after-cleanup photo before completing.');
      return;
    }

    setState(() {
      _submitting = true;
      _error = '';
    });

    try {
      final updated = await context.read<PortalApi>().updateTicketStatus(
            ticketId: widget.ticket.id,
            status: 'completed',
            completionCode: otp,
            completionMediaData: _afterPhoto,
          );
      if (!mounted) return;
      Navigator.pop(context, updated);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _submitting = false);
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
            Row(
              children: [
                StatusBadge(status: 'in_progress'),
                const SizedBox(width: 8),
                Text(widget.ticket.ticketCode, style: AppTheme.monoStyle(context, size: 13)),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              'Verified Job Handover',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(
              'Ask the resident for their 6-digit completion OTP and capture a clean after-photo.',
              style: TextStyle(fontSize: 13, color: p.mutedFg),
            ),
            const SizedBox(height: 16),
            if (_error.isNotEmpty) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: p.dangerSoft, borderRadius: BorderRadius.circular(12)),
                child: Text(_error, style: TextStyle(color: p.dangerInk, fontWeight: FontWeight.w600)),
              ),
              const SizedBox(height: 12),
            ],
            TextField(
              controller: _otpController,
              keyboardType: TextInputType.number,
              maxLength: 6,
              textAlign: TextAlign.center,
              style: AppTheme.monoStyle(context, size: 24, weight: FontWeight.w800),
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                labelText: '6-Digit Resident OTP',
                hintText: '• • • • • •',
                counterText: '',
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'After-Cleanup Photo (Required)',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: p.mutedFg),
            ),
            const SizedBox(height: 8),
            if (_afterPhoto != null) ...[
              SmartMediaImage(source: _afterPhoto!, height: 170),
              const SizedBox(height: 10),
            ],
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _captureAfterPhoto(ImageSource.camera),
                    icon: const Icon(Icons.camera_alt_rounded, size: 18),
                    label: const Text('Take After Photo'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _captureAfterPhoto(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library_outlined, size: 18),
                    label: const Text('Gallery'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            PrimaryButton(
              label: 'Verify OTP & Complete Pickup',
              icon: Icons.verified_rounded,
              backgroundColor: p.success,
              loading: _submitting,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}

/// Worker Query / Cancel Bottom Sheet (`Screen 17`).
class WorkerCancelSheet extends StatefulWidget {
  const WorkerCancelSheet({super.key, required this.ticket});

  final Ticket ticket;

  static Future<Ticket?> show(BuildContext context, Ticket ticket) {
    return showModalBottomSheet<Ticket>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => WorkerCancelSheet(ticket: ticket),
    );
  }

  @override
  State<WorkerCancelSheet> createState() => _WorkerCancelSheetState();
}

class _WorkerCancelSheetState extends State<WorkerCancelSheet> {
  static const _reasons = [
    'Unreachable or inaccurate address',
    'Resident unavailable at pickup window',
    'Hazardous material requires specialist team',
    'Road blocked or gate access denied',
    'Duplicate ticket already cleared',
  ];

  final _reasonController = TextEditingController();
  bool _submitting = false;
  String _error = '';

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final reason = _reasonController.text.trim();
    if (reason.isEmpty) {
      setState(() => _error = 'Select or enter a cancellation query note.');
      return;
    }
    setState(() {
      _submitting = true;
      _error = '';
    });
    try {
      final updated = await context.read<PortalApi>().updateTicketStatus(
            ticketId: widget.ticket.id,
            status: 'cancelled',
            reason: reason,
          );
      if (!mounted) return;
      Navigator.pop(context, updated);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _submitting = false);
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
            Text(
              'Cancel / Raise Field Query',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(
              '${widget.ticket.ticketCode} · Citizens and Admins are notified with your reason.',
              style: TextStyle(fontSize: 13, color: p.mutedFg),
            ),
            const SizedBox(height: 14),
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
              runSpacing: 8,
              children: _reasons.map((item) {
                return ActionChip(
                  label: Text(item),
                  onPressed: () {
                    setState(() => _reasonController.text = item);
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _reasonController,
              minLines: 2,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Field Cancellation Reason (Required)',
                hintText: 'Explain the obstruction or field query...',
              ),
            ),
            const SizedBox(height: 18),
            PrimaryButton(
              label: 'Submit Cancellation Note',
              icon: Icons.cancel_outlined,
              backgroundColor: p.danger,
              loading: _submitting,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
