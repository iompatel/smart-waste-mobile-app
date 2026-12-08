import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../app/app_theme.dart';
import '../../core/widgets/civic_ui.dart';
import '../../models/worker_location.dart';
import '../../services/portal_api.dart';

/// Admin Live Worker GPS Fleet Map (`Screen 20`).
class AdminLiveMapScreen extends StatefulWidget {
  const AdminLiveMapScreen({super.key});

  @override
  State<AdminLiveMapScreen> createState() => _AdminLiveMapScreenState();
}

class _AdminLiveMapScreenState extends State<AdminLiveMapScreen> {
  WorkerLocationSnapshot? _snapshot;
  bool _loading = true;
  bool _onlineOnly = false;
  String _error = '';
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _load();
    _timer = Timer.periodic(const Duration(seconds: 5), (_) => _load(silent: true));
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loading = true;
        _error = '';
      });
    }
    try {
      final snap = await context.read<PortalApi>().getAdminWorkerLocations();
      if (!mounted) return;
      setState(() => _snapshot = snap);
    } catch (e) {
      if (!mounted || silent) return;
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted && !silent) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.paletteOf(context);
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

    final allWorkers = _snapshot?.workers ?? const <WorkerLiveLocation>[];
    final filtered = _onlineOnly ? allWorkers.where((w) => w.workerOnline).toList() : allWorkers;
    final updatedDt = DateTime.tryParse(_snapshot?.updatedAt ?? '')?.toLocal();

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
          SectionHeader(
            title: 'Live Fleet Tracking',
            subtitle: updatedDt != null
                ? 'Synced ${DateFormat('HH:mm:ss').format(updatedDt)} · auto 5s'
                : 'Auto-polling every 5s',
            trailing: IconButton(onPressed: _load, icon: const Icon(Icons.refresh)),
          ),
          const SizedBox(height: 12),
          FleetMapCanvas(workers: allWorkers),
          const SizedBox(height: 12),
          Row(
            children: [
              ChoiceChip(
                label: Text('All Crew (${allWorkers.length})'),
                selected: !_onlineOnly,
                onSelected: (_) => setState(() => _onlineOnly = false),
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: Text('Online Only (${allWorkers.where((w) => w.workerOnline).length})'),
                selected: _onlineOnly,
                onSelected: (_) => setState(() => _onlineOnly = true),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (filtered.isEmpty)
            SurfaceCard(
              child: Text('No operatives match the selected filter.', style: TextStyle(color: p.mutedFg)),
            )
          else
            ...filtered.map((w) {
              final loc = w.location;
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: SurfaceCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 18,
                            backgroundColor: w.workerOnline ? p.successSoft : p.subtleCard,
                            child: Icon(
                              Icons.engineering_outlined,
                              size: 18,
                              color: w.workerOnline ? p.brandInk : p.mutedFg,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('${w.fullName} (#${w.workerId})', style: const TextStyle(fontWeight: FontWeight.w700)),
                                Text(w.email, style: TextStyle(fontSize: 12, color: p.mutedFg)),
                              ],
                            ),
                          ),
                          StatusBadge(status: w.workerOnline ? 'online' : 'offline'),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        loc != null
                            ? 'GPS: ${loc.latitude.toStringAsFixed(5)}, ${loc.longitude.toStringAsFixed(5)} (±${loc.accuracy.round()}m)'
                            : 'GPS signal offline or stale',
                        style: AppTheme.monoStyle(context, size: 11.5, color: loc != null ? p.brandInk : p.mutedFg),
                      ),
                      if (w.activeTickets.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: w.activeTickets.map((t) {
                            return Container(
                              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                              decoration: BoxDecoration(color: p.primarySoft, borderRadius: BorderRadius.circular(999)),
                              child: Text(
                                '${t.ticketCode} (${t.status})',
                                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: p.primary),
                              ),
                            );
                          }).toList(),
                        ),
                      ],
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
