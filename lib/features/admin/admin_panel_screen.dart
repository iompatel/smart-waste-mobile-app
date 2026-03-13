import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../models/hire_request.dart';
import '../../models/ticket.dart';
import '../../services/portal_api.dart';

class AdminPanelScreen extends StatefulWidget {
  const AdminPanelScreen({super.key});

  @override
  State<AdminPanelScreen> createState() => _AdminPanelScreenState();
}

class _AdminPanelScreenState extends State<AdminPanelScreen> {
  List<Ticket> _tickets = [];
  List<HireRequest> _hireRequests = [];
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
        api.getTickets(),
        api.getHireRequests(),
      ]);
      if (!mounted) return;
      setState(() {
        _tickets = results[0] as List<Ticket>;
        _hireRequests = results[1] as List<HireRequest>;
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

  @override
  Widget build(BuildContext context) {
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

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Admin Panel',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 16),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.people_outline),
                  title: const Text('Manage Users'),
                  subtitle: const Text('Create, update, delete user accounts'),
                  onTap: () => context.go('/admin-panel/users'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.badge_outlined),
                  title: const Text('Manage Workers'),
                  subtitle: const Text('Create and manage worker accounts'),
                  onTap: () => context.go('/admin-panel/workers'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.history),
                  title: const Text('Admin Activity'),
                  subtitle: const Text('Review audit trail'),
                  onTap: () => context.go('/admin-activity'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.campaign_outlined),
                  title: const Text('Broadcast Desk'),
                  subtitle: const Text('Send notifications to users'),
                  onTap: () => context.go('/broadcast-desk'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Tickets',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          if (_tickets.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('No tickets found.'),
              ),
            )
          else
            ..._tickets.map((ticket) => _TicketDetailsCard(ticket: ticket)),
          const SizedBox(height: 20),
          Text(
            'Hire Requests',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          if (_hireRequests.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('No hire requests found.'),
              ),
            )
          else
            ..._hireRequests.map((request) => _HireRequestDetailsCard(request: request)),
        ],
      ),
    );
  }
}

class _TicketDetailsCard extends StatelessWidget {
  const _TicketDetailsCard({required this.ticket});

  final Ticket ticket;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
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
                Chip(
                  label: Text(ticket.status.replaceAll('_', ' ')),
                  labelStyle: TextStyle(color: scheme.primary),
                  side: BorderSide(color: scheme.primary.withValues(alpha: 0.4)),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text('Waste type: ${ticket.wasteType}'),
            Text('Description: ${ticket.description}'),
            Text('Location: ${ticket.locationAddress}'),
            Text('Priority: ${ticket.priority}'),
            Text('User ID: ${ticket.userId}'),
            Text('Worker ID: ${ticket.workerId ?? '-'}'),
            Text('Created: ${ticket.createdAt}'),
            Text('Updated: ${ticket.updatedAt}'),
          ],
        ),
      ),
    );
  }
}

class _HireRequestDetailsCard extends StatelessWidget {
  const _HireRequestDetailsCard({required this.request});

  final HireRequest request;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final worker = request.assignedWorker;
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
                Chip(
                  label: Text(request.status.replaceAll('_', ' ')),
                  labelStyle: TextStyle(color: scheme.primary),
                  side: BorderSide(color: scheme.primary.withValues(alpha: 0.4)),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text('Title: ${request.title ?? 'Personal Work'}'),
            Text('Purpose: ${request.purpose}'),
            Text('Work address: ${request.workAddress}'),
            Text('Requester: ${request.requesterName} (${request.requesterMobile})'),
            Text('Requester email: ${request.requesterEmail}'),
            Text('Requester address: ${request.requesterAddress}'),
            Text('Assigned worker: ${worker == null ? '-' : '${worker.firstName} ${worker.lastName} (${worker.mobile})'}'),
            Text('Assigned at: ${request.assignedAt ?? '-'}'),
            Text('Completed at: ${request.completedAt ?? '-'}'),
            Text('Created: ${request.createdAt}'),
            Text('Updated: ${request.updatedAt}'),
          ],
        ),
      ),
    );
  }
}
