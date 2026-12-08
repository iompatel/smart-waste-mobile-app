import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_theme.dart';
import '../../core/widgets/civic_ui.dart';

/// Admin Ops Hub (`Ops` bottom nav tab) linking Citizens, Workers, Leaves, and Hire Dispatch.
class AdminOpsScreen extends StatelessWidget {
  const AdminOpsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.paletteOf(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: [
        const SectionHeader(
          title: 'Operations & Workforce',
          subtitle: 'Manage field crews, citizen accounts, leaves, and hire requests',
        ),
        const SizedBox(height: 14),
        SurfaceCard(
          onTap: () => context.go('/admin-leaves'),
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(backgroundColor: p.warningSoft, child: Icon(Icons.event_note_outlined, color: p.warningInk)),
            title: const Text('Leave Approvals', style: TextStyle(fontWeight: FontWeight.w800)),
            subtitle: const Text('Review pending operative leaves & coverage'),
            trailing: const Icon(Icons.chevron_right),
          ),
        ),
        const SizedBox(height: 10),
        SurfaceCard(
          onTap: () => context.go('/admin-panel/workers'),
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(backgroundColor: p.brandSoft, child: Icon(Icons.engineering_outlined, color: p.brandInk)),
            title: const Text('Field Workers', style: TextStyle(fontWeight: FontWeight.w800)),
            subtitle: const Text('Create operatives, inspect ratings & online telemetry'),
            trailing: const Icon(Icons.chevron_right),
          ),
        ),
        const SizedBox(height: 10),
        SurfaceCard(
          onTap: () => context.go('/admin-panel/users'),
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(backgroundColor: p.primarySoft, child: Icon(Icons.people_outline, color: p.primary)),
            title: const Text('Citizen Accounts', style: TextStyle(fontWeight: FontWeight.w800)),
            subtitle: const Text('Search, edit, or manage resident accounts'),
            trailing: const Icon(Icons.chevron_right),
          ),
        ),
        const SizedBox(height: 10),
        SurfaceCard(
          onTap: () => context.go('/hire-worker'),
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(backgroundColor: p.subtleCard, child: Icon(Icons.handyman_outlined, color: p.fg)),
            title: const Text('Hire Dispatch', style: TextStyle(fontWeight: FontWeight.w800)),
            subtitle: const Text('Assign dedicated workers to scheduled hire bookings'),
            trailing: const Icon(Icons.chevron_right),
          ),
        ),
        const SizedBox(height: 10),
        SurfaceCard(
          onTap: () => context.go('/tickets'),
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(backgroundColor: p.subtleCard, child: Icon(Icons.confirmation_number_outlined, color: p.fg)),
            title: const Text('All Dispatch Tickets', style: TextStyle(fontWeight: FontWeight.w800)),
            subtitle: const Text('Inspect all tickets, chats, photos & SLA overdue status'),
            trailing: const Icon(Icons.chevron_right),
          ),
        ),
      ],
    );
  }
}

/// Admin More Hub (`More` bottom nav tab) linking PDF Reports, Broadcast Desk, Audit & Settings.
class AdminMoreScreen extends StatelessWidget {
  const AdminMoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.paletteOf(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: [
        const SectionHeader(
          title: 'Reporting, Broadcast & System',
          subtitle: 'PDF exports, role-targeted announcements, and security logs',
        ),
        const SizedBox(height: 14),
        SurfaceCard(
          onTap: () => context.go('/admin-reports'),
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(backgroundColor: p.brandSoft, child: Icon(Icons.picture_as_pdf_outlined, color: p.brandInk)),
            title: const Text('PDF Registers', style: TextStyle(fontWeight: FontWeight.w800)),
            subtitle: const Text('Download Citizens & Workers PDF tables'),
            trailing: const Icon(Icons.chevron_right),
          ),
        ),
        const SizedBox(height: 10),
        SurfaceCard(
          onTap: () => context.go('/broadcast-desk'),
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(backgroundColor: p.primarySoft, child: Icon(Icons.campaign_outlined, color: p.primary)),
            title: const Text('Broadcast Desk', style: TextStyle(fontWeight: FontWeight.w800)),
            subtitle: const Text('Push announcements to All, Citizens, Workers, or 1 User'),
            trailing: const Icon(Icons.chevron_right),
          ),
        ),
        const SizedBox(height: 10),
        SurfaceCard(
          onTap: () => context.go('/admin-activity'),
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(backgroundColor: p.warningSoft, child: Icon(Icons.history_rounded, color: p.warningInk)),
            title: const Text('Audit & Activity Log', style: TextStyle(fontWeight: FontWeight.w800)),
            subtitle: const Text('Filterable account actions and admin audit events'),
            trailing: const Icon(Icons.chevron_right),
          ),
        ),
        const SizedBox(height: 10),
        SurfaceCard(
          onTap: () => context.go('/settings'),
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(backgroundColor: p.subtleCard, child: Icon(Icons.settings_outlined, color: p.fg)),
            title: const Text('Theme & API Settings', style: TextStyle(fontWeight: FontWeight.w800)),
            subtitle: const Text('Switch Dark/Light mode or customize portal endpoints'),
            trailing: const Icon(Icons.chevron_right),
          ),
        ),
      ],
    );
  }
}
