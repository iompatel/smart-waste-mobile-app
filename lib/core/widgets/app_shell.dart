import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/theme_controller.dart';
import '../../core/widgets/nature_logo.dart';
import '../../features/auth/auth_controller.dart';
import '../../models/user.dart';
import '../../services/portal_api.dart';
import '../storage/app_storage.dart';

class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final user = auth.currentUser;
    final notificationsEnabled = context.watch<AppStorage>().getNotificationsEnabled();

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const NatureLogo(size: 28),
            const SizedBox(width: 10),
            const Text('Smart Waste'),
          ],
        ),
        actions: [
          _NotificationBell(
            enabled: notificationsEnabled,
            onPressed: notificationsEnabled ? () => context.go('/notifications') : null,
          ),
          IconButton(
            tooltip: 'Toggle theme',
            onPressed: () => context.read<ThemeController>().toggle(),
            icon: const Icon(Icons.dark_mode_outlined),
          ),
          IconButton(
            tooltip: 'Logout',
            onPressed: () async {
              await auth.logout();
              if (context.mounted) {
                context.go('/login');
              }
            },
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      drawer: _AppDrawer(user: user),
      body: SafeArea(child: child),
    );
  }
}

class _AppDrawer extends StatelessWidget {
  const _AppDrawer({required this.user});

  final User? user;

  Uint8List? _decodeImage(String? dataUrl) {
    if (dataUrl == null || dataUrl.isEmpty) return null;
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
    final role = user?.role;
    final hireLabel = role == 'admin' ? 'Assign Worker' : 'Hire Worker';
    final imageBytes = _decodeImage(user?.profileImage);
    final items = <_NavItem>[
      if (role == 'admin') const _NavItem(label: 'Admin Panel', path: '/admin-panel', icon: Icons.shield_outlined),
      if (role == 'admin') const _NavItem(label: 'Users', path: '/admin-panel/users', icon: Icons.people_outline),
      if (role == 'admin') const _NavItem(label: 'Workers', path: '/admin-panel/workers', icon: Icons.badge_outlined),
      if (role == 'admin') const _NavItem(label: 'Admin Activity', path: '/admin-activity', icon: Icons.history),
      if (role == 'admin') const _NavItem(label: 'Broadcast Desk', path: '/broadcast-desk', icon: Icons.campaign_outlined),
      if (role != 'admin') const _NavItem(label: 'Dashboard', path: '/dashboard', icon: Icons.dashboard_outlined),
      const _NavItem(label: 'Tickets', path: '/tickets', icon: Icons.confirmation_number_outlined),
      _NavItem(label: hireLabel, path: '/hire-worker', icon: Icons.handyman_outlined),
      const _NavItem(label: 'Profile', path: '/profile', icon: Icons.person_outline),
      const _NavItem(label: 'Settings', path: '/settings', icon: Icons.settings_outlined),
    ];

    return Drawer(
      child: SafeArea(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            ListTile(
              title: Text(user == null ? 'Guest' : '${user!.firstName} ${user!.lastName}'.trim()),
              subtitle: Text(role == null ? '' : role.toUpperCase()),
              leading: CircleAvatar(
                backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                backgroundImage: imageBytes == null ? null : MemoryImage(imageBytes),
                child: imageBytes == null
                    ? const NatureLogo(size: 24)
                    : null,
              ),
            ),
            const Divider(height: 1),
            ...items.map(
              (item) => ListTile(
                leading: Icon(item.icon),
                title: Text(item.label),
                onTap: () {
                  Navigator.pop(context);
                  context.go(item.path);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavItem {
  const _NavItem({required this.label, required this.path, required this.icon});

  final String label;
  final String path;
  final IconData icon;
}

class _NotificationBell extends StatefulWidget {
  const _NotificationBell({required this.enabled, required this.onPressed});

  final bool enabled;
  final VoidCallback? onPressed;

  @override
  State<_NotificationBell> createState() => _NotificationBellState();
}

class _NotificationBellState extends State<_NotificationBell> {
  Future<int>? _future;
  int? _lastUserId;

  @override
  void initState() {
    super.initState();
    _future = _loadCount();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final userId = context.read<AuthController>().currentUser?.id;
    if (userId != _lastUserId) {
      _lastUserId = userId;
      _future = _loadCount();
    }
  }

  @override
  void didUpdateWidget(covariant _NotificationBell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.enabled != widget.enabled) {
      _future = _loadCount();
    }
  }

  Future<int> _loadCount() async {
    final auth = context.read<AuthController>();
    final user = auth.currentUser;
    if (!widget.enabled || user == null) {
      _lastUserId = null;
      return 0;
    }
    _lastUserId = user.id;
    try {
      final items = await context.read<PortalApi>().getNotifications();
      return items.where((n) => !n.read).length;
    } catch (_) {
      return 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    context.watch<AuthController>();
    return FutureBuilder<int>(
      future: _future ??= _loadCount(),
      builder: (context, snapshot) {
        final count = snapshot.data ?? 0;
        final display = count > 99 ? '99+' : '$count';
        return IconButton(
          tooltip: 'Notifications',
          onPressed: widget.enabled ? widget.onPressed : null,
          icon: Stack(
            clipBehavior: Clip.none,
            children: [
              const Icon(Icons.notifications_outlined),
              if (count > 0)
                Positioned(
                  right: -2,
                  top: -2,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.error,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    constraints: const BoxConstraints(minWidth: 18),
                    child: Text(
                      display,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onError,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
