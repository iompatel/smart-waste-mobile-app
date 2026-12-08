import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/app_theme.dart';
import '../../app/theme_controller.dart';
import '../../features/auth/auth_controller.dart';
import '../../features/worker/worker_duty_controller.dart';
import '../../models/user.dart';
import '../../services/portal_api.dart';
import '../storage/app_storage.dart';
import 'civic_ui.dart';
import 'nature_logo.dart';

/// Shared application shell with sticky top bar, drawer, and role-aware floating bottom navigation.
class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.child});

  final Widget child;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  Future<int>? _unreadFuture;
  String? _lastLocation;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final enabled = context.read<AppStorage>().getNotificationsEnabled();
    final loc = GoRouterState.of(context).matchedLocation;
    if (enabled && (_unreadFuture == null || loc != _lastLocation)) {
      _lastLocation = loc;
      _unreadFuture = _loadUnreadCount();
    }
  }

  Future<int> _loadUnreadCount() async {
    try {
      final list = await context.read<PortalApi>().getNotifications();
      return list.where((n) => !n.read).length;
    } catch (_) {
      return 0;
    }
  }

  List<_BottomNavTarget> _bottomItemsForRole(String? role) {
    if (role == 'admin') {
      return const [
        _BottomNavTarget(label: 'Command', path: '/admin-panel', icon: Icons.shield_outlined, activeIcon: Icons.shield_rounded),
        _BottomNavTarget(label: 'Live Map', path: '/admin-live-map', icon: Icons.map_outlined, activeIcon: Icons.map_rounded),
        _BottomNavTarget(label: 'Ops', path: '/admin-ops', icon: Icons.assignment_ind_outlined, activeIcon: Icons.assignment_ind_rounded),
        _BottomNavTarget(label: 'More', path: '/admin-more', icon: Icons.grid_view_outlined, activeIcon: Icons.grid_view_rounded),
      ];
    }
    if (role == 'worker') {
      return const [
        _BottomNavTarget(label: 'Cockpit', path: '/dashboard', icon: Icons.dashboard_outlined, activeIcon: Icons.dashboard_rounded),
        _BottomNavTarget(label: 'Routes', path: '/tickets', icon: Icons.route_outlined, activeIcon: Icons.route_rounded),
        _BottomNavTarget(label: 'Leaves', path: '/worker-leaves', icon: Icons.event_available_outlined, activeIcon: Icons.event_available_rounded),
        _BottomNavTarget(label: 'Profile', path: '/profile', icon: Icons.person_outline_rounded, activeIcon: Icons.person_rounded),
      ];
    }
    return const [
      _BottomNavTarget(label: 'Overview', path: '/dashboard', icon: Icons.home_outlined, activeIcon: Icons.home_rounded),
      _BottomNavTarget(label: 'Reports', path: '/tickets', icon: Icons.receipt_long_outlined, activeIcon: Icons.receipt_long_rounded),
      _BottomNavTarget(label: 'Hire', path: '/hire-worker', icon: Icons.handyman_outlined, activeIcon: Icons.handyman_rounded),
      _BottomNavTarget(label: 'Profile', path: '/profile', icon: Icons.person_outline_rounded, activeIcon: Icons.person_rounded),
    ];
  }

  int _activeIndex(List<_BottomNavTarget> items, String location) {
    for (var i = 0; i < items.length; i++) {
      if (location == items[i].path || location.startsWith('${items[i].path}/')) {
        return i;
      }
    }
    if (location.startsWith('/admin-panel/users') ||
        location.startsWith('/admin-panel/workers') ||
        location.startsWith('/admin-leaves') ||
        location.startsWith('/hire-worker')) {
      return 2;
    }
    if (location.startsWith('/admin-activity') ||
        location.startsWith('/broadcast-desk') ||
        location.startsWith('/admin-reports') ||
        location.startsWith('/settings')) {
      return 3;
    }
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.paletteOf(context);
    final auth = context.watch<AuthController>();
    final duty = context.watch<WorkerDutyController>();
    final user = auth.currentUser;
    final notificationsEnabled = context.watch<AppStorage>().getNotificationsEnabled();
    final location = GoRouterState.of(context).matchedLocation;
    final bottomItems = _bottomItemsForRole(user?.role);
    final activeIdx = _activeIndex(bottomItems, location);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 8,
        title: Row(
          children: [
            const NatureLogo(size: 30),
            const SizedBox(width: 10),
            const Text('Smart Waste'),
            if (user?.role == 'worker') ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: duty.online ? p.successSoft : p.subtleCard,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: duty.online ? p.brand : p.border),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: duty.online ? p.brand : p.mutedFg,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      duty.online ? 'On Duty' : 'Off Duty',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: duty.online ? p.brandInk : p.mutedFg,
                      ),
                    ),
                  ],
                ),
              ),
            ] else if (user?.role == 'admin') ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: p.primarySoft,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'Admin',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: p.primary),
                ),
              ),
            ],
          ],
        ),
        actions: [
          FutureBuilder<int>(
            future: notificationsEnabled ? _unreadFuture : Future.value(0),
            builder: (context, snapshot) {
              final count = snapshot.data ?? 0;
              return IconButton(
                tooltip: 'Notifications',
                onPressed: () => context.go('/notifications'),
                icon: Badge(
                  isLabelVisible: notificationsEnabled && count > 0,
                  label: Text('$count'),
                  child: const Icon(Icons.notifications_outlined),
                ),
              );
            },
          ),
          IconButton(
            tooltip: 'Toggle theme',
            onPressed: () => context.read<ThemeController>().toggle(),
            icon: Icon(
              Theme.of(context).brightness == Brightness.dark
                  ? Icons.light_mode_outlined
                  : Icons.dark_mode_outlined,
            ),
          ),
          IconButton(
            tooltip: 'Help & FAQ',
            onPressed: () => context.go('/help'),
            icon: const Icon(Icons.help_outline_rounded),
          ),
        ],
      ),
      drawer: _AppDrawer(user: user),
      body: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 84),
          child: widget.child,
        ),
      ),
      extendBody: true,
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
          child: Container(
            height: 64,
            decoration: BoxDecoration(
              color: p.card,
              borderRadius: BorderRadius.circular(AppTheme.navRadius),
              border: Border.all(color: p.border),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(
                    alpha: Theme.of(context).brightness == Brightness.dark ? 0.35 : 0.08,
                  ),
                  blurRadius: 20,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              children: List.generate(bottomItems.length, (i) {
                final item = bottomItems[i];
                final active = i == activeIdx;
                return Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(AppTheme.navRadius),
                    onTap: () => context.go(item.path),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                          decoration: BoxDecoration(
                            color: active ? p.primarySoft : Colors.transparent,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Icon(
                            active ? item.activeIcon : item.icon,
                            size: 20,
                            color: active ? p.primary : p.mutedFg,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          item.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                            color: active ? p.primary : p.mutedFg,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}

class _BottomNavTarget {
  const _BottomNavTarget({
    required this.label,
    required this.path,
    required this.icon,
    required this.activeIcon,
  });

  final String label;
  final String path;
  final IconData icon;
  final IconData activeIcon;
}

class _AppDrawer extends StatelessWidget {
  const _AppDrawer({required this.user});

  final User? user;

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.paletteOf(context);
    final role = user?.role;
    final auth = context.read<AuthController>();
    final duty = context.read<WorkerDutyController>();

    final items = <_DrawerNavItem>[
      if (role == 'admin') ...[
        const _DrawerNavItem(label: 'Command Center', path: '/admin-panel', icon: Icons.shield_outlined),
        const _DrawerNavItem(label: 'Live Worker Map', path: '/admin-live-map', icon: Icons.map_outlined),
        const _DrawerNavItem(label: 'Leave Approvals', path: '/admin-leaves', icon: Icons.event_note_outlined),
        const _DrawerNavItem(label: 'Citizens', path: '/admin-panel/users', icon: Icons.people_outline),
        const _DrawerNavItem(label: 'Workers', path: '/admin-panel/workers', icon: Icons.engineering_outlined),
        const _DrawerNavItem(label: 'Hire Dispatch', path: '/hire-worker', icon: Icons.handyman_outlined),
        const _DrawerNavItem(label: 'PDF Registers', path: '/admin-reports', icon: Icons.picture_as_pdf_outlined),
        const _DrawerNavItem(label: 'Broadcast Desk', path: '/broadcast-desk', icon: Icons.campaign_outlined),
        const _DrawerNavItem(label: 'Audit Activity', path: '/admin-activity', icon: Icons.history_rounded),
        const _DrawerNavItem(label: 'All Tickets', path: '/tickets', icon: Icons.confirmation_number_outlined),
      ] else if (role == 'worker') ...[
        const _DrawerNavItem(label: 'Field Cockpit', path: '/dashboard', icon: Icons.dashboard_outlined),
        const _DrawerNavItem(label: 'Route Queue', path: '/tickets', icon: Icons.route_outlined),
        const _DrawerNavItem(label: 'My Leaves', path: '/worker-leaves', icon: Icons.event_available_outlined),
        const _DrawerNavItem(label: 'Hired Tasks', path: '/hire-worker', icon: Icons.handyman_outlined),
        const _DrawerNavItem(label: 'Notifications', path: '/notifications', icon: Icons.notifications_outlined),
        const _DrawerNavItem(label: 'Profile', path: '/profile', icon: Icons.person_outline),
      ] else ...[
        const _DrawerNavItem(label: 'Overview', path: '/dashboard', icon: Icons.home_outlined),
        const _DrawerNavItem(label: 'My Reports', path: '/tickets', icon: Icons.receipt_long_outlined),
        const _DrawerNavItem(label: 'Hire a Worker', path: '/hire-worker', icon: Icons.handyman_outlined),
        const _DrawerNavItem(label: 'Notifications', path: '/notifications', icon: Icons.notifications_outlined),
        const _DrawerNavItem(label: 'Profile', path: '/profile', icon: Icons.person_outline),
      ],
      const _DrawerNavItem(label: 'Settings', path: '/settings', icon: Icons.settings_outlined),
      const _DrawerNavItem(label: 'Help, FAQ & Terms', path: '/help', icon: Icons.help_outline_rounded),
    ];

    return Drawer(
      backgroundColor: p.card,
      child: SafeArea(
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: role == 'admin' ? p.adminHeroStart : p.heroStart,
                border: Border(bottom: BorderSide(color: p.border)),
              ),
              child: Row(
                children: [
                  if (user?.profileImage != null && user!.profileImage!.isNotEmpty)
                    ClipOval(
                      child: SmartMediaImage(
                        source: user!.profileImage!,
                        height: 48,
                        width: 48,
                        borderRadius: 24,
                      ),
                    )
                  else
                    CircleAvatar(
                      radius: 24,
                      backgroundColor: p.primary,
                      child: Text(
                        user?.initials ?? 'SW',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                      ),
                    ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user?.fullName ?? 'SmartWaste User',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          user?.email ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 12, color: p.mutedFg),
                        ),
                        const SizedBox(height: 6),
                        StatusBadge(status: role ?? 'user'),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 8),
                children: items.map((item) {
                  return ListTile(
                    leading: Icon(item.icon, size: 21),
                    title: Text(item.label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                    onTap: () {
                      Navigator.pop(context);
                      context.go(item.path);
                    },
                  );
                }).toList(),
              ),
            ),
            Divider(color: p.border),
            ListTile(
              leading: Icon(Icons.logout_rounded, color: p.dangerInk),
              title: Text('Sign Out', style: TextStyle(color: p.dangerInk, fontWeight: FontWeight.w700)),
              onTap: () async {
                Navigator.pop(context);
                duty.stopTimers();
                await auth.logout();
                if (context.mounted) context.go('/login');
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _DrawerNavItem {
  const _DrawerNavItem({required this.label, required this.path, required this.icon});

  final String label;
  final String path;
  final IconData icon;
}
