import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../features/auth/auth_controller.dart';
import '../../models/hire_request.dart';
import '../../models/ticket.dart';
import '../../models/dashboard_summary.dart';
import '../../services/portal_api.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  DashboardSummary? _summary;
  int _workerPendingTasks = 0;
  int _workerHiringRequests = 0;
  List<Ticket> _userTickets = [];
  List<HireRequest> _userHireRequests = [];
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
      final role = context.read<AuthController>().currentUser?.role;
      final summary = await api.getSummary();
      var pendingTasks = 0;
      var hiringRequests = 0;
      var userTickets = <Ticket>[];
      var userHireRequests = <HireRequest>[];

      if (role == 'worker' || role == 'user') {
        final tickets = await api.getTickets();
        final requests = await api.getHireRequests();

        if (role == 'worker') {
          pendingTasks = tickets.where((t) => t.status != 'completed').length;
          hiringRequests = requests.where((r) => r.status == 'assigned').length;
        } else {
          userTickets = tickets;
          userHireRequests = requests;
        }
      }
      if (!mounted) return;
      setState(() {
        _summary = summary;
        _workerPendingTasks = pendingTasks;
        _workerHiringRequests = hiringRequests;
        _userTickets = userTickets;
        _userHireRequests = userHireRequests;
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
    final user = context.watch<AuthController>().currentUser;
    final theme = Theme.of(context);

    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error.isNotEmpty) {
      return _ErrorState(message: _error, onRetry: _load);
    }

    final summary = _summary;
    if (summary == null) {
      return _ErrorState(message: 'No dashboard data.', onRetry: _load);
    }

    final role = user?.role ?? '';

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            user == null ? 'Dashboard' : 'Hello, ${user.firstName}',
            style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            user == null ? '' : 'Role: ${user.role.toUpperCase()}',
            style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 16),
          if (role == 'user') ...[
            Text(
              'Updates',
              style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            _SectionHeader(title: 'Tickets'),
            const SizedBox(height: 6),
            if (_userTickets.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('No tickets yet.'),
                ),
              )
            else
              ..._userTickets.map((ticket) => _TicketUpdateCard(ticket: ticket)),
            const SizedBox(height: 16),
            _SectionHeader(title: 'Hiring Requests'),
            const SizedBox(height: 6),
            if (_userHireRequests.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('No hiring requests yet.'),
                ),
              )
            else
              ..._userHireRequests.map((request) => _HireUpdateCard(request: request)),
          ] else ...[
            LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 520;
                final cards = <Widget>[
                  if (role == 'worker') ...[
                    _StatCard(
                      label: 'Pending Tasks',
                      value: _workerPendingTasks.toString(),
                      icon: Icons.assignment_outlined,
                    ),
                    _StatCard(
                      label: 'Hiring Requests',
                      value: _workerHiringRequests.toString(),
                      icon: Icons.handyman_outlined,
                    ),
                  ] else if (role == 'admin') ...[
                    _StatCard(
                      label: 'Total Users',
                      value: summary.totalUsers.toString(),
                      icon: Icons.people_outline,
                    ),
                    _StatCard(
                      label: 'Total Workers',
                      value: summary.totalWorkers.toString(),
                      icon: Icons.badge_outlined,
                    ),
                  ],
                  _StatCard(
                    label: 'Total Tickets',
                    value: summary.totalTickets.toString(),
                    icon: Icons.confirmation_number_outlined,
                  ),
                  _StatCard(
                    label: 'Pending Tickets',
                    value: summary.pendingTickets.toString(),
                    icon: Icons.pending_actions,
                  ),
                ];

                if (!isWide) {
                  return Column(
                    children: [
                      for (final card in cards) ...[
                        card,
                        const SizedBox(height: 12),
                      ],
                    ],
                  );
                }

                return Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: cards
                      .map(
                        (card) => SizedBox(
                          width: (constraints.maxWidth - 12) / 2,
                          child: card,
                        ),
                      )
                      .toList(),
                );
              },
            ),
            const SizedBox(height: 20),
          ],
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(
              radius: 22,
              backgroundColor: theme.colorScheme.primaryContainer,
              foregroundColor: theme.colorScheme.onPrimaryContainer,
              child: Icon(icon),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    label,
                    style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off_outlined, size: 44, color: scheme.error),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
    );
  }
}

class _TicketUpdateCard extends StatelessWidget {
  const _TicketUpdateCard({required this.ticket});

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
            Text('Waste: ${ticket.wasteType}'),
            Text('Priority: ${ticket.priority}'),
            Text('Address: ${ticket.locationAddress}'),
            Text('Updated: ${ticket.updatedAt}'),
          ],
        ),
      ),
    );
  }
}

class _HireUpdateCard extends StatelessWidget {
  const _HireUpdateCard({required this.request});

  final HireRequest request;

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
            Text('Address: ${request.workAddress}'),
            Text('Updated: ${request.updatedAt}'),
          ],
        ),
      ),
    );
  }
}
