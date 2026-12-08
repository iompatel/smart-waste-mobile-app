import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/app_theme.dart';
import '../../app/theme_controller.dart';
import '../../core/config.dart';
import '../../core/storage/app_storage.dart';
import '../../core/widgets/civic_ui.dart';
import '../../services/portal_api.dart';

/// Settings screen (`13`) with Calm Civic Light/Dark/System modes and server endpoint override.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late bool _notificationsEnabled;
  late final TextEditingController _publicApiCtrl;
  late final TextEditingController _adminApiCtrl;
  bool _waking = false;

  @override
  void initState() {
    super.initState();
    final storage = context.read<AppStorage>();
    _notificationsEnabled = storage.getNotificationsEnabled();
    _publicApiCtrl = TextEditingController(
      text: storage.getApiBaseOverride() ?? AppConfig.apiBaseUrl,
    );
    _adminApiCtrl = TextEditingController(
      text: storage.getAdminApiBaseOverride() ?? AppConfig.adminApiBaseUrl,
    );
  }

  @override
  void dispose() {
    _publicApiCtrl.dispose();
    _adminApiCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveServerOverrides() async {
    final storage = context.read<AppStorage>();
    final pub = _publicApiCtrl.text.trim();
    final adm = _adminApiCtrl.text.trim();

    await storage.setApiBaseOverride(
      pub == AppConfig.defaultProductionApiUrl ? null : pub,
    );
    await storage.setAdminApiBaseOverride(
      adm == AppConfig.defaultAdminApiUrl ? null : adm,
    );
    AppConfig.setRuntimeOverrides(
      apiBaseUrl: storage.getApiBaseOverride(),
      adminApiBaseUrl: storage.getAdminApiBaseOverride(),
    );

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Active API: ${AppConfig.apiBaseUrl}')),
    );
  }

  Future<void> _wakeBackend() async {
    setState(() => _waking = true);
    try {
      await context.read<PortalApi>().wakeService();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Backend wake signal sent!')),
      );
    } finally {
      if (mounted) setState(() => _waking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.paletteOf(context);
    final themeController = context.watch<ThemeController>();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: [
        const SectionHeader(title: 'Preferences & Connectivity'),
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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Portal API Endpoints', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
              const SizedBox(height: 4),
              Text(
                'Connected to SmartWasteWebPortal Render/Cloudflare backends by default.',
                style: TextStyle(fontSize: 12.5, color: p.mutedFg),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _publicApiCtrl,
                decoration: const InputDecoration(
                  labelText: 'Public / Worker API Base URL',
                  hintText: AppConfig.defaultProductionApiUrl,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _adminApiCtrl,
                decoration: const InputDecoration(
                  labelText: 'Admin API Base URL',
                  hintText: AppConfig.defaultAdminApiUrl,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      onPressed: _saveServerOverrides,
                      child: const Text('Apply URLs'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: _waking ? null : _wakeBackend,
                    icon: const Icon(Icons.bolt_rounded, size: 18),
                    label: Text(_waking ? 'Waking...' : 'Wake Server'),
                  ),
                ],
              ),
            ],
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
