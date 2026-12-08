import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../app/app_theme.dart';
import '../../core/services/device_location_service.dart';
import '../../core/widgets/civic_ui.dart';
import '../../services/portal_api.dart';

/// Admin Corporation PDF Register Generator (`Screen 22`).
class AdminReportsScreen extends StatefulWidget {
  const AdminReportsScreen({super.key});

  @override
  State<AdminReportsScreen> createState() => _AdminReportsScreenState();
}

class _AdminReportsScreenState extends State<AdminReportsScreen> {
  DateTime? _from;
  DateTime? _to;
  bool _downloading = false;
  String? _lastSaved;

  Future<void> _pickRange() async {
    final now = DateTime.now();
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2024),
      lastDate: now,
    );
    if (range != null && mounted) {
      setState(() {
        _from = range.start;
        _to = range.end;
      });
    }
  }

  Future<void> _download(String role) async {
    setState(() => _downloading = true);
    try {
      final api = context.read<PortalApi>();
      final files = context.read<DeviceLocationService>();
      final fromIso = _from != null ? DateFormat('yyyy-MM-dd').format(_from!) : null;
      final toIso = _to != null ? DateFormat('yyyy-MM-dd').format(_to!) : null;
      final bytes = await api.downloadReportPdf(role: role, from: fromIso, to: toIso);
      final dateStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
      final filename = 'smartwaste-$role-$dateStr.pdf';
      final savedPath = await files.saveDownload(
        filename: filename,
        mimeType: 'application/pdf',
        bytes: bytes,
      );
      if (!mounted) return;
      setState(() => _lastSaved = savedPath);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Saved PDF to $savedPath (${(bytes.length / 1024).round()} KB)')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    } finally {
      if (mounted) setState(() => _downloading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.paletteOf(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: [
        const SectionHeader(
          title: 'Corporation PDF Registers',
          subtitle: 'Generate official formatted PDF registers into device Downloads',
        ),
        const SizedBox(height: 14),
        SurfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Optional Date Range Filter', style: TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _pickRange,
                      icon: const Icon(Icons.date_range_outlined, size: 18),
                      label: Text(
                        (_from != null && _to != null)
                            ? '${DateFormat('MMM d').format(_from!)} – ${DateFormat('MMM d, yyyy').format(_to!)}'
                            : 'All Registration Dates',
                      ),
                    ),
                  ),
                  if (_from != null) ...[
                    const SizedBox(width: 8),
                    IconButton(
                      onPressed: () => setState(() {
                        _from = null;
                        _to = null;
                      }),
                      icon: const Icon(Icons.clear),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        SurfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(backgroundColor: p.primarySoft, child: Icon(Icons.people_outline, color: p.primary)),
                title: const Text('Citizen Accounts Register (PDF)', style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: const Text('Up to 500 citizen profiles + ticket counts'),
              ),
              FilledButton.icon(
                onPressed: _downloading ? null : () => _download('users'),
                icon: const Icon(Icons.download_rounded),
                label: Text(_downloading ? 'Generating PDF...' : 'Download Citizens PDF'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SurfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(backgroundColor: p.brandSoft, child: Icon(Icons.engineering_outlined, color: p.brandInk)),
                title: const Text('Field Workers Register (PDF)', style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: const Text('Operative IDs, duty statuses, and ticket performance'),
              ),
              FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: p.brand),
                onPressed: _downloading ? null : () => _download('workers'),
                icon: const Icon(Icons.download_rounded),
                label: Text(_downloading ? 'Generating PDF...' : 'Download Workers PDF'),
              ),
            ],
          ),
        ),
        if (_lastSaved != null) ...[
          const SizedBox(height: 14),
          SurfaceCard(
            color: p.successSoft,
            borderColor: p.brand,
            child: Text(
              'Last downloaded: $_lastSaved',
              style: TextStyle(fontWeight: FontWeight.w700, color: p.successInk),
            ),
          ),
        ],
      ],
    );
  }
}
