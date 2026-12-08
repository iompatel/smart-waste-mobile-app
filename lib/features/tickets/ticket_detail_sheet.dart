import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/app_theme.dart';
import '../../core/widgets/civic_ui.dart';
import '../../models/ticket.dart';
import '../../models/ticket_message.dart';
import '../../models/ticket_tracking.dart';
import '../../services/portal_api.dart';
import '../auth/auth_controller.dart';

/// Full Ticket Detail, Live Route Tracking, OTP Box, Photos, Chat & Review Modal (`Screen 10`).
class TicketDetailSheet extends StatefulWidget {
  const TicketDetailSheet({super.key, required this.initialTicket});

  final Ticket initialTicket;

  static Future<void> show(BuildContext context, Ticket ticket) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => TicketDetailSheet(initialTicket: ticket),
    );
  }

  @override
  State<TicketDetailSheet> createState() => _TicketDetailSheetState();
}

class _TicketDetailSheetState extends State<TicketDetailSheet> {
  late Ticket _ticket;
  TicketTrackingSnapshot? _tracking;
  List<TicketMessage> _messages = const [];
  bool _loadingMessages = true;
  bool _sendingMessage = false;
  int _selectedRating = 5;
  bool _submittingReview = false;
  final _messageController = TextEditingController();
  final _reviewController = TextEditingController();
  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    _ticket = widget.initialTicket;
    _refreshLive();
    _pollTimer = Timer.periodic(const Duration(seconds: 3), (_) => _refreshLive());
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _messageController.dispose();
    _reviewController.dispose();
    super.dispose();
  }

  Future<void> _refreshLive() async {
    if (!mounted) return;
    final api = context.read<PortalApi>();

    try {
      final msgs = await api.getTicketMessages(_ticket.id);
      if (mounted) {
        setState(() {
          _messages = msgs;
          _loadingMessages = false;
        });
      }
    } catch (_) {
      if (mounted && _loadingMessages) {
        setState(() => _loadingMessages = false);
      }
    }

    if (!_ticket.isClosed && _ticket.workerId != null) {
      try {
        final track = await api.getTicketWorkerLocation(_ticket.id);
        if (mounted) {
          setState(() {
            _tracking = track;
            if (track.ticket != null) _ticket = track.ticket!;
          });
        }
      } catch (_) {}
    } else {
      try {
        final fresh = await api.getTicket(_ticket.id);
        if (mounted) setState(() => _ticket = fresh);
      } catch (_) {}
    }
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty || _sendingMessage) return;
    setState(() => _sendingMessage = true);
    try {
      final sent = await context.read<PortalApi>().sendTicketMessage(
            ticketId: _ticket.id,
            message: text,
          );
      _messageController.clear();
      if (!mounted) return;
      setState(() => _messages = [..._messages, sent]);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    } finally {
      if (mounted) setState(() => _sendingMessage = false);
    }
  }

  Future<void> _submitReview() async {
    if (_submittingReview) return;
    setState(() => _submittingReview = true);
    try {
      final review = await context.read<PortalApi>().submitTicketReview(
            ticketId: _ticket.id,
            rating: _selectedRating,
            comment: _reviewController.text.trim(),
          );
      final fresh = await context.read<PortalApi>().getTicket(_ticket.id);
      if (!mounted) return;
      setState(() => _ticket = fresh);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Submitted ${review.rating}-star rating!')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    } finally {
      if (mounted) setState(() => _submittingReview = false);
    }
  }

  Future<void> _callPhone(String phone) async {
    final clean = phone.trim();
    if (clean.isEmpty) return;
    await launchUrl(Uri(scheme: 'tel', path: clean));
  }

  Future<void> _openGoogleMaps() async {
    final dest = _ticket.hasCoordinates
        ? '${_ticket.locationLatitude},${_ticket.locationLongitude}'
        : Uri.encodeQueryComponent(_ticket.locationAddress);
    final url = Uri.parse('https://www.google.com/maps/dir/?api=1&destination=$dest');
    await launchUrl(url, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.paletteOf(context);
    final currentUser = context.watch<AuthController>().currentUser;
    final role = currentUser?.role ?? 'user';
    final worker = _ticket.assignedWorker;
    final requester = _ticket.requester;
    final showOtp = role == 'user' &&
        _ticket.status == 'in_progress' &&
        (_ticket.completionCode?.isNotEmpty ?? false);

    return DraggableScrollableSheet(
      initialChildSize: 0.9,
      minChildSize: 0.6,
      maxChildSize: 0.96,
      expand: false,
      builder: (context, scrollController) {
        return ListView(
          controller: scrollController,
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
          children: [
            Row(
              children: [
                Text(_ticket.ticketCode, style: AppTheme.monoStyle(context, size: 14)),
                const SizedBox(width: 8),
                StatusBadge(status: _ticket.status),
                const SizedBox(width: 6),
                PriorityBadge(priority: _ticket.priority),
                if (_ticket.slaOverdue) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(color: p.dangerSoft, borderRadius: BorderRadius.circular(999)),
                    child: Text('SLA Overdue', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: p.dangerInk)),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 10),
            Text(
              '${_ticket.wasteType} Collection',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(_ticket.locationAddress, style: TextStyle(fontSize: 13.5, color: p.mutedFg)),
            const SizedBox(height: 10),
            Text(_ticket.description, style: const TextStyle(fontSize: 14, height: 1.4)),

            // 500m Proximity Banner
            if (_tracking?.nearby == true) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: p.brandSoft,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: p.brand),
                ),
                child: Row(
                  children: [
                    Icon(Icons.notifications_active_rounded, color: p.brandInk),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Operative Nearby! Your assigned collector is within 500 meters.',
                        style: TextStyle(fontWeight: FontWeight.w700, color: p.brandInk, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            // Citizen 6-digit Completion OTP
            if (showOtp) ...[
              const SizedBox(height: 14),
              SurfaceCard(
                color: p.heroStart,
                borderColor: p.brand,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.verified_user_rounded, color: p.brandInk, size: 18),
                        const SizedBox(width: 8),
                        Text(
                          'Private Handover OTP',
                          style: TextStyle(fontWeight: FontWeight.w800, color: p.brandInk, fontSize: 14),
                        ),
                        const Spacer(),
                        IconButton(
                          tooltip: 'Copy OTP',
                          onPressed: () {
                            Clipboard.setData(ClipboardData(text: _ticket.completionCode!));
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Completion OTP copied')),
                            );
                          },
                          icon: Icon(Icons.copy_rounded, size: 18, color: p.brandInk),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: _ticket.completionCode!.split('').map((digit) {
                        return Container(
                          width: 42,
                          height: 48,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: p.card,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: p.brand),
                          ),
                          child: Text(
                            digit,
                            style: AppTheme.monoStyle(context, size: 20, weight: FontWeight.w800),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Share this code with the operative ONLY after the cleanup is complete.',
                      style: TextStyle(fontSize: 12, color: p.mutedFg),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ],

            // Live Route Map
            if (!_ticket.isClosed && _ticket.workerId != null) ...[
              const SizedBox(height: 16),
              SectionHeader(
                title: 'Live Operative Route',
                subtitle: 'Auto-refreshes every 3 seconds',
                trailing: TextButton.icon(
                  onPressed: _openGoogleMaps,
                  icon: const Icon(Icons.directions_rounded, size: 17),
                  label: const Text('Maps'),
                ),
              ),
              const SizedBox(height: 8),
              RouteMapCanvas(
                available: _tracking?.available ?? false,
                workerLat: _tracking?.latitude,
                workerLng: _tracking?.longitude,
                destLat: _ticket.locationLatitude,
                destLng: _ticket.locationLongitude,
                distanceMeters: _tracking?.distanceMeters,
                etaMinutes: _tracking?.estimatedEtaMinutes,
                nearby: _tracking?.nearby ?? false,
              ),
            ],

            // Contact Card (Worker for Citizen, or Requester for Worker)
            if (role != 'worker' && worker != null) ...[
              const SizedBox(height: 14),
              SurfaceCard(
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 22,
                      backgroundColor: p.primarySoft,
                      child: Text(worker.initials, style: TextStyle(fontWeight: FontWeight.w800, color: p.primary)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(worker.fullName, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                          Text(
                            'Worker #${worker.id}${worker.ratingCount > 0 ? ' · ★ ${worker.ratingAverage.toStringAsFixed(1)}' : ''}',
                            style: TextStyle(fontSize: 12, color: p.mutedFg),
                          ),
                        ],
                      ),
                    ),
                    if (worker.mobile.isNotEmpty)
                      FilledButton.tonalIcon(
                        onPressed: () => _callPhone(worker.mobile),
                        icon: const Icon(Icons.call_rounded, size: 17),
                        label: const Text('Call'),
                      ),
                  ],
                ),
              ),
            ] else if (role == 'worker' && requester != null) ...[
              const SizedBox(height: 14),
              SurfaceCard(
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 22,
                      backgroundColor: p.brandSoft,
                      child: Text(requester.initials, style: TextStyle(fontWeight: FontWeight.w800, color: p.brandInk)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(requester.fullName, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                          Text(requester.mobile, style: TextStyle(fontSize: 12, color: p.mutedFg)),
                        ],
                      ),
                    ),
                    if (requester.mobile.isNotEmpty)
                      FilledButton.tonalIcon(
                        onPressed: () => _callPhone(requester.mobile),
                        icon: const Icon(Icons.call_rounded, size: 17),
                        label: const Text('Call Citizen'),
                      ),
                    const SizedBox(width: 6),
                    IconButton(
                      tooltip: 'Directions',
                      onPressed: _openGoogleMaps,
                      icon: const Icon(Icons.directions_outlined),
                    ),
                  ],
                ),
              ),
            ],

            // Before / After Photos
            if (_ticket.mediaData != null || _ticket.completionMediaData != null) ...[
              const SizedBox(height: 16),
              const SectionHeader(title: 'Verification Photos'),
              const SizedBox(height: 8),
              Row(
                children: [
                  if (_ticket.mediaData != null)
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Before', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: p.mutedFg)),
                          const SizedBox(height: 4),
                          SmartMediaImage(source: _ticket.mediaData!, height: 130),
                        ],
                      ),
                    ),
                  if (_ticket.mediaData != null && _ticket.completionMediaData != null)
                    const SizedBox(width: 10),
                  if (_ticket.completionMediaData != null)
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('After (Verified)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: p.successInk)),
                          const SizedBox(height: 4),
                          SmartMediaImage(source: _ticket.completionMediaData!, height: 130),
                        ],
                      ),
                    ),
                ],
              ),
            ],

            // Cancellation Note
            if (_ticket.cancellationReason != null && _ticket.cancellationReason!.isNotEmpty) ...[
              const SizedBox(height: 14),
              SurfaceCard(
                color: p.dangerSoft,
                borderColor: p.danger,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Cancellation Reason', style: TextStyle(fontWeight: FontWeight.w800, color: p.dangerInk)),
                    const SizedBox(height: 4),
                    Text(_ticket.cancellationReason!, style: TextStyle(color: p.fg, fontSize: 13)),
                  ],
                ),
              ),
            ],

            // Citizen Star Review Widget
            if (role == 'user' && _ticket.status == 'completed' && _ticket.workerId != null) ...[
              const SizedBox(height: 16),
              if (_ticket.review != null)
                SurfaceCard(
                  color: p.successSoft,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text('Your Rating: ', style: TextStyle(fontWeight: FontWeight.w700, color: p.successInk)),
                          ...List.generate(
                            5,
                            (i) => Icon(
                              i < _ticket.review!.rating ? Icons.star_rounded : Icons.star_border_rounded,
                              size: 18,
                              color: p.warning,
                            ),
                          ),
                        ],
                      ),
                      if (_ticket.review!.comment.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(_ticket.review!.comment, style: const TextStyle(fontSize: 13)),
                      ],
                    ],
                  ),
                )
              else
                SurfaceCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text('Rate Service Quality', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5)),
                      const SizedBox(height: 6),
                      Row(
                        children: List.generate(5, (i) {
                          final star = i + 1;
                          return IconButton(
                            onPressed: () => setState(() => _selectedRating = star),
                            icon: Icon(
                              star <= _selectedRating ? Icons.star_rounded : Icons.star_border_rounded,
                              color: p.warning,
                              size: 28,
                            ),
                          );
                        }),
                      ),
                      TextField(
                        controller: _reviewController,
                        decoration: const InputDecoration(hintText: 'Optional feedback comment...'),
                      ),
                      const SizedBox(height: 10),
                      FilledButton(
                        onPressed: _submittingReview ? null : _submitReview,
                        child: Text(_submittingReview ? 'Submitting...' : 'Submit Rating'),
                      ),
                    ],
                  ),
                ),
            ],

            // Status History Timeline
            if (_ticket.statusHistory.isNotEmpty) ...[
              const SizedBox(height: 18),
              const SectionHeader(title: 'Timeline'),
              const SizedBox(height: 8),
              SurfaceCard(
                child: Column(
                  children: _ticket.statusHistory.reversed.map((event) {
                    final dt = DateTime.tryParse(event.createdAt)?.toLocal();
                    final timeText = dt != null ? DateFormat('MMM d, HH:mm').format(dt) : '';
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          StatusBadge(status: event.status),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(event.note ?? event.status, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                                if (timeText.isNotEmpty)
                                  Text(timeText, style: TextStyle(fontSize: 11.5, color: p.mutedFg)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],

            // Ticket Chat
            const SizedBox(height: 18),
            const SectionHeader(title: 'Ticket Chat', subtitle: 'Direct thread with assigned operative & admin'),
            const SizedBox(height: 8),
            SurfaceCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_loadingMessages)
                    const Center(child: Padding(padding: EdgeInsets.all(12), child: CircularProgressIndicator()))
                  else if (_messages.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Text(
                        'No messages yet. Send an arrival note or access instruction below.',
                        style: TextStyle(fontSize: 13, color: p.mutedFg),
                      ),
                    )
                  else
                    ..._messages.map((m) {
                      final isMine = m.senderId == currentUser?.id;
                      return Align(
                        alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          constraints: const BoxConstraints(maxWidth: 280),
                          decoration: BoxDecoration(
                            color: isMine ? p.primary : p.subtleCard,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                m.senderRole.toUpperCase(),
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: isMine ? Colors.white70 : p.mutedFg,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                m.message,
                                style: TextStyle(fontSize: 13.5, color: isMine ? Colors.white : p.fg),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _messageController,
                          textInputAction: TextInputAction.send,
                          onSubmitted: (_) => _sendMessage(),
                          decoration: const InputDecoration(
                            hintText: 'Write a message...',
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filled(
                        onPressed: _sendingMessage ? null : _sendMessage,
                        icon: _sendingMessage
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                            : const Icon(Icons.send_rounded),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
