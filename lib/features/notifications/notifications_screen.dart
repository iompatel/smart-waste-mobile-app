import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/storage/app_storage.dart';
import '../../models/app_notification.dart';
import '../../services/portal_api.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  List<AppNotification> _items = [];
  bool _loading = true;
  bool _markingAll = false;
  String _error = '';

  @override
  void initState() {
    super.initState();
    final enabled = context.read<AppStorage>().getNotificationsEnabled();
    if (enabled) {
      _load();
    } else {
      _loading = false;
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = '';
    });

    try {
      final api = context.read<PortalApi>();
      final items = await api.getNotifications();
      if (!mounted) return;
      setState(() {
        _items = items;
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

  Future<void> _markRead(AppNotification notification) async {
    try {
      await context.read<PortalApi>().markNotificationRead(notificationId: notification.id);
      if (!mounted) return;
      setState(() {
        _items = _items.map((n) => n.id == notification.id ? AppNotification(
          id: n.id,
          userId: n.userId,
          title: n.title,
          message: n.message,
          read: true,
          createdAt: n.createdAt,
        ) : n).toList();
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _markAllRead() async {
    if (_markingAll) return;
    setState(() {
      _markingAll = true;
    });

    try {
      final api = context.read<PortalApi>();
      await api.markAllNotificationsRead();
      if (!mounted) return;
      setState(() {
        _items = _items
            .map(
              (n) => AppNotification(
                id: n.id,
                userId: n.userId,
                title: n.title,
                message: n.message,
                read: true,
                createdAt: n.createdAt,
              ),
            )
            .toList();
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) {
        setState(() {
          _markingAll = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final notificationsEnabled = context.watch<AppStorage>().getNotificationsEnabled();

    if (!notificationsEnabled) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.notifications_off_outlined, size: 44),
              const SizedBox(height: 8),
              const Text('Notifications are disabled.'),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: () async {
                  await context.read<AppStorage>().setNotificationsEnabled(true);
                  if (!mounted) return;
                  await _load();
                },
                icon: const Icon(Icons.notifications_active_outlined),
                label: const Text('Enable notifications'),
              ),
            ],
          ),
        ),
      );
    }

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

    final unreadCount = _items.where((n) => !n.read).length;

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _items.length + 1,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          if (index == 0) {
            return Row(
              children: [
                Expanded(
                  child: Text(
                    'Notifications${unreadCount > 0 ? ' ($unreadCount unread)' : ''}',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                FilledButton.tonalIcon(
                  onPressed: _items.isEmpty ? null : _markAllRead,
                  icon: _markingAll
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2.2),
                        )
                      : const Icon(Icons.done_all),
                  label: const Text('Mark all'),
                ),
              ],
            );
          }

          final n = _items[index - 1];
          return Card(
            child: ListTile(
              leading: Icon(n.read ? Icons.notifications_none : Icons.notifications_active_outlined),
              title: Text(
                n.title,
                style: TextStyle(fontWeight: n.read ? FontWeight.w600 : FontWeight.w800),
              ),
              subtitle: Text(n.message),
              trailing: n.read
                  ? null
                  : IconButton(
                      tooltip: 'Mark read',
                      onPressed: () => _markRead(n),
                      icon: const Icon(Icons.check_circle_outline),
                    ),
              onTap: n.read ? null : () => _markRead(n),
            ),
          );
        },
      ),
    );
  }
}
