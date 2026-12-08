import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../app/app_theme.dart';
import '../../core/storage/app_storage.dart';
import '../../core/widgets/civic_ui.dart';
import '../../models/app_notification.dart';
import '../../services/portal_api.dart';

/// Notifications & 500m Proximity Alert Inbox (`Screen 12`).
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  List<AppNotification> _items = [];
  bool _loading = true;
  bool _markingAll = false;
  bool _unreadOnly = false;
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
      final list = await context.read<PortalApi>().getNotifications();
      if (!mounted) return;
      setState(() => _items = list);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _markRead(AppNotification item) async {
    if (item.read) return;
    try {
      await context.read<PortalApi>().markNotificationRead(notificationId: item.id);
      if (!mounted) return;
      setState(() {
        _items = _items
            .map((n) => n.id == item.id
                ? AppNotification(
                    id: n.id,
                    userId: n.userId,
                    title: n.title,
                    message: n.message,
                    read: true,
                    createdAt: n.createdAt,
                  )
                : n)
            .toList();
      });
    } catch (_) {}
  }

  Future<void> _markAll() async {
    if (_markingAll) return;
    setState(() => _markingAll = true);
    try {
      await context.read<PortalApi>().markAllNotificationsRead();
      if (!mounted) return;
      setState(() {
        _items = _items
            .map((n) => AppNotification(
                  id: n.id,
                  userId: n.userId,
                  title: n.title,
                  message: n.message,
                  read: true,
                  createdAt: n.createdAt,
                ))
            .toList();
      });
    } finally {
      if (mounted) setState(() => _markingAll = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.paletteOf(context);
    final enabled = context.watch<AppStorage>().getNotificationsEnabled();
    if (!enabled) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: SurfaceCard(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.notifications_off_outlined, size: 36, color: p.mutedFg),
                const SizedBox(height: 10),
                const Text('Notifications Paused', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                const SizedBox(height: 4),
                Text('Re-enable notifications in Settings to receive arrival & status alerts.', style: TextStyle(color: p.mutedFg), textAlign: TextAlign.center),
              ],
            ),
          ),
        ),
      );
    }

    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error.isNotEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton.icon(onPressed: _load, icon: const Icon(Icons.refresh), label: const Text('Retry')),
            ],
          ),
        ),
      );
    }

    final visible = _unreadOnly ? _items.where((n) => !n.read).toList() : _items;
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          SectionHeader(
            title: 'Inbox & Nearby Alerts',
            trailing: TextButton(
              onPressed: _markingAll || _items.every((n) => n.read) ? null : _markAll,
              child: Text(_markingAll ? 'Updating...' : 'Mark all read'),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              ChoiceChip(
                label: Text('All (${_items.length})'),
                selected: !_unreadOnly,
                onSelected: (_) => setState(() => _unreadOnly = false),
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: Text('Unread (${_items.where((e) => !e.read).length})'),
                selected: _unreadOnly,
                onSelected: (_) => setState(() => _unreadOnly = true),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (visible.isEmpty)
            SurfaceCard(
              child: Text('You are all caught up!', style: TextStyle(color: p.mutedFg)),
            )
          else
            ...visible.map((item) {
              final dt = DateTime.tryParse(item.createdAt)?.toLocal();
              final isNearby = item.title.toLowerCase().contains('nearby');
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: SurfaceCard(
                  color: !item.read
                      ? (isNearby ? p.brandSoft : p.primarySoft.withValues(alpha: 0.45))
                      : p.card,
                  borderColor: isNearby && !item.read ? p.brand : null,
                  onTap: () => _markRead(item),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: (isNearby ? p.brand : p.primary).withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          isNearby ? Icons.near_me_rounded : Icons.notifications_outlined,
                          color: isNearby ? p.brandInk : p.primary,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    item.title,
                                    style: TextStyle(
                                      fontWeight: item.read ? FontWeight.w600 : FontWeight.w800,
                                      fontSize: 14.5,
                                    ),
                                  ),
                                ),
                                if (!item.read)
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: BoxDecoration(color: p.primary, shape: BoxShape.circle),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(item.message, style: TextStyle(fontSize: 13, color: p.mutedFg, height: 1.35)),
                            if (dt != null) ...[
                              const SizedBox(height: 6),
                              Text(
                                DateFormat('MMM d, HH:mm').format(dt),
                                style: TextStyle(fontSize: 11.5, color: p.mutedFg),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}
