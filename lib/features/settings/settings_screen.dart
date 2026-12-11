import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/app_theme.dart';
import '../../app/theme_controller.dart';
import '../../core/storage/app_storage.dart';
import '../../core/widgets/civic_ui.dart';

/// Settings screen (`13`) with Calm Civic Light/Dark/System modes.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late bool _notificationsEnabled;

  @override
  void initState() {
    super.initState();
    _notificationsEnabled = context.read<AppStorage>().getNotificationsEnabled();
  }

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.paletteOf(context);
    final themeController = context.watch<ThemeController>();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: [
        const SectionHeader(title: 'Preferences'),
        const SizedBox(height: 12),
        SurfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Appearance', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
              const SizedBox(height: 10),
              SegmentedButton<ThemeMode>(
                segments: const [
                  ButtonSegment(value: ThemeMode.system, icon: Icon(Icons.brightness_auto_outlined), label: Text('System')),
                  ButtonSegment(value: ThemeMode.light, icon: Icon(Icons.light_mode_outlined), label: Text('Light')),
                  ButtonSegment(value: ThemeMode.dark, icon: Icon(Icons.dark_mode_outlined), label: Text('Dark')),
                ],
                selected: {themeController.mode},
                onSelectionChanged: (set) => themeController.setMode(set.first),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SurfaceCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Live Notifications', style: TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text(_notificationsEnabled ? 'Show unread alerts & bell badge' : 'Muted in app bar', style: TextStyle(fontSize: 12.5, color: p.mutedFg)),
            value: _notificationsEnabled,
            onChanged: (val) async {
              setState(() => _notificationsEnabled = val);
              await context.read<AppStorage>().setNotificationsEnabled(val);
            },
          ),
        ),
        const SizedBox(height: 12),
        SurfaceCard(
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.help_outline_rounded),
            title: const Text('Help, FAQ & Service Terms', style: TextStyle(fontWeight: FontWeight.w700)),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.go('/help'),
          ),
        ),
      ],
    );
  }
}
