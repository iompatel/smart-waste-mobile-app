import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../app/app_theme.dart';
import '../../models/worker_location.dart';

/// Helper for encoding camera/gallery photos cleanly below the backend 2 MB Data URL limit.
class ImageDataHelper {
  static const int maxDataUrlLength = 1950000;

  static Future<String> xFileToDataUrl(XFile file) async {
    final bytes = await file.readAsBytes();
    final encoded = base64Encode(bytes);
    final lower = file.name.toLowerCase();
    final mime = lower.endsWith('.png')
        ? 'image/png'
        : lower.endsWith('.webp')
            ? 'image/webp'
            : 'image/jpeg';
    final dataUrl = 'data:$mime;base64,$encoded';
    if (dataUrl.length > maxDataUrlLength) {
      throw Exception('Selected image exceeds 2 MB. Please choose or capture a smaller photo.');
    }
    return dataUrl;
  }

  static Uint8List? decodeBase64DataUrl(String? raw) {
    if (raw == null || raw.isEmpty || !raw.startsWith('data:')) return null;
    final parts = raw.split(',');
    if (parts.length < 2) return null;
    try {
      return base64Decode(parts.last);
    } catch (_) {
      return null;
    }
  }
}

/// Renders either Firebase Storage HTTPS URLs or `data:image/...;base64,...` strings safely.
class SmartMediaImage extends StatelessWidget {
  const SmartMediaImage({
    super.key,
    required this.source,
    this.height = 170,
    this.width = double.infinity,
    this.borderRadius = 16,
    this.fit = BoxFit.cover,
  });

  final String source;
  final double height;
  final double width;
  final double borderRadius;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.paletteOf(context);
    final bytes = ImageDataHelper.decodeBase64DataUrl(source);
    Widget inner;
    if (bytes != null) {
      inner = Image.memory(
        bytes,
        height: height,
        width: width,
        fit: fit,
        errorBuilder: (_, _, _) => _brokenBox(p),
      );
    } else if (source.startsWith('https://') || source.startsWith('http://')) {
      inner = Image.network(
        source,
        height: height,
        width: width,
        fit: fit,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return SizedBox(
            height: height,
            width: width,
            child: Center(child: CircularProgressIndicator(strokeWidth: 2, color: p.primary)),
          );
        },
        errorBuilder: (_, _, _) => _brokenBox(p),
      );
    } else {
      inner = _brokenBox(p);
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: Container(
        color: p.subtleCard,
        child: inner,
      ),
    );
  }

  Widget _brokenBox(AppPalette p) {
    return SizedBox(
      height: height,
      width: width,
      child: Center(
        child: Icon(Icons.broken_image_outlined, color: p.mutedFg, size: 28),
      ),
    );
  }
}

/// Primary Calm Civic Utility bordered card.
class SurfaceCard extends StatelessWidget {
  const SurfaceCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.color,
    this.borderColor,
    this.onTap,
    this.radius = AppTheme.cardRadius,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final Color? borderColor;
  final VoidCallback? onTap;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.paletteOf(context);
    final isLight = Theme.of(context).brightness == Brightness.light;
    final box = Ink(
      decoration: BoxDecoration(
        color: color ?? p.card,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor ?? p.border.withValues(alpha: 0.88)),
        boxShadow: isLight && color == null
            ? [
                BoxShadow(
                  color: const Color(0xFF0F172A).withValues(alpha: 0.035),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: Padding(padding: padding, child: child),
    );
    if (onTap == null) return box;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(radius),
      child: InkWell(
        borderRadius: BorderRadius.circular(radius),
        onTap: onTap,
        child: box,
      ),
    );
  }
}

/// Section header row with optional trailing action.
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.paletteOf(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.2,
                    ),
              ),
              if (subtitle != null && subtitle!.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(subtitle!, style: TextStyle(fontSize: 12.5, color: p.mutedFg)),
              ],
            ],
          ),
        ),
        ?trailing,
      ],
    );
  }
}

/// Compact metric KPI tile.
class MetricCard extends StatelessWidget {
  const MetricCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    this.accentColor,
    this.subtitle,
    this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color? accentColor;
  final String? subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.paletteOf(context);
    final tone = accentColor ?? p.primary;
    return SurfaceCard(
      padding: const EdgeInsets.all(14),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: tone.withValues(alpha: 0.13),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 18, color: tone),
              ),
              const Spacer(),
              Text(
                value,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: p.fg,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            label,
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: p.fg),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 2),
            Text(subtitle!, style: TextStyle(fontSize: 11.5, color: p.mutedFg)),
          ],
        ],
      ),
    );
  }
}

/// Resolution ScoreRing chart used on the Citizen Overview (`07`) and Admin Command (`19`).
class ScoreRing extends StatelessWidget {
  const ScoreRing({
    super.key,
    required this.percent,
    required this.centerLabel,
    this.size = 76,
    this.strokeWidth = 8,
    this.color,
    this.trackColor,
    this.textColor,
  });

  final double percent;
  final String centerLabel;
  final double size;
  final double strokeWidth;
  final Color? color;
  final Color? trackColor;
  final Color? textColor;

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.paletteOf(context);
    final activeColor = color ?? p.brand;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size.square(size),
            painter: _ScoreRingPainter(
              progress: percent.clamp(0.0, 1.0),
              trackColor: trackColor ?? p.border.withValues(alpha: 0.45),
              activeColor: activeColor,
              strokeWidth: strokeWidth,
            ),
          ),
          Text(
            centerLabel,
            style: TextStyle(
              fontSize: size * 0.21,
              fontWeight: FontWeight.w800,
              color: textColor ?? p.fg,
            ),
          ),
        ],
      ),
    );
  }
}

class _ScoreRingPainter extends CustomPainter {
  _ScoreRingPainter({
    required this.progress,
    required this.trackColor,
    required this.activeColor,
    required this.strokeWidth,
  });

  final double progress;
  final Color trackColor;
  final Color activeColor;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = (min(size.width, size.height) - strokeWidth) / 2;
    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, trackPaint);

    if (progress > 0) {
      final arcPaint = Paint()
        ..color = activeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -pi / 2,
        progress * 2 * pi,
        false,
        arcPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ScoreRingPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.activeColor != activeColor;
  }
}

/// Ticket / Leave / Hire status badge matching `design.md` pill style.
class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.paletteOf(context);
    final normalized = status.trim().toLowerCase();
    final (bg, fg, label) = switch (normalized) {
      'pending' => (p.warningSoft, p.warningInk, 'Pending'),
      'assigned' => (p.primarySoft, p.primary, 'Assigned'),
      'accepted' => (p.primarySoft, p.primary, 'Accepted'),
      'in_progress' => (p.brandSoft, p.brandInk, 'In Progress'),
      'completed' || 'approved' => (p.successSoft, p.successInk, normalized == 'approved' ? 'Approved' : 'Completed'),
      'cancelled' || 'rejected' => (p.dangerSoft, p.dangerInk, normalized == 'rejected' ? 'Rejected' : 'Cancelled'),
      'online' => (p.successSoft, p.successInk, 'Online'),
      'offline' => (p.subtleCard, p.mutedFg, 'Offline'),
      _ => (p.subtleCard, p.mutedFg, status),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: fg),
      ),
    );
  }
}

/// Priority pill badge (`High`, `Medium`, `Low`).
class PriorityBadge extends StatelessWidget {
  const PriorityBadge({super.key, required this.priority});

  final String priority;

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.paletteOf(context);
    final normalized = priority.trim().toLowerCase();
    final (bg, fg, icon) = switch (normalized) {
      'high' => (p.dangerSoft, p.dangerInk, Icons.priority_high_rounded),
      'low' => (p.subtleCard, p.mutedFg, Icons.arrow_downward_rounded),
      _ => (p.warningSoft, p.warningInk, Icons.remove_rounded),
    };
    final label = '${normalized[0].toUpperCase()}${normalized.substring(1)}';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: fg),
          const SizedBox(width: 4),
          Text(label, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: fg)),
        ],
      ),
    );
  }
}

/// Topographic Civic Vector Route Canvas for Citizen live tracking (`Screen 10`) without needing Google Maps SDK keys.
class RouteMapCanvas extends StatelessWidget {
  const RouteMapCanvas({
    super.key,
    required this.available,
    this.workerLat,
    this.workerLng,
    this.destLat,
    this.destLng,
    this.distanceMeters,
    this.etaMinutes,
    this.nearby = false,
  });

  final bool available;
  final double? workerLat;
  final double? workerLng;
  final double? destLat;
  final double? destLng;
  final int? distanceMeters;
  final int? etaMinutes;
  final bool nearby;

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.paletteOf(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: Container(
        height: 176,
        decoration: BoxDecoration(
          color: p.primarySoft.withValues(alpha: 0.45),
          border: Border.all(color: p.border),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _RouteGridPainter(
                  gridColor: p.border.withValues(alpha: 0.45),
                  routeColor: available ? p.primary : p.mutedFg.withValues(alpha: 0.5),
                  workerColor: available ? p.brand : p.mutedFg,
                  destColor: p.danger,
                  available: available,
                  workerLat: workerLat,
                  workerLng: workerLng,
                  destLat: destLat,
                  destLng: destLng,
                ),
              ),
            ),
            Positioned(
              top: 10,
              left: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: p.card.withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: p.border),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      available ? Icons.sensors_rounded : Icons.gps_off_rounded,
                      size: 14,
                      color: available ? p.brandInk : p.mutedFg,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      available
                          ? (etaMinutes != null ? 'ETA ~$etaMinutes min' : 'Live GPS')
                          : 'Waiting for GPS fix',
                      style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: p.fg),
                    ),
                  ],
                ),
              ),
            ),
            if (distanceMeters != null)
              Positioned(
                bottom: 10,
                right: 10,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: nearby ? p.brand : p.card.withValues(alpha: 0.94),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: nearby ? p.brand : p.border),
                  ),
                  child: Text(
                    distanceMeters! >= 1000
                        ? '${(distanceMeters! / 1000).toStringAsFixed(1)} km away'
                        : '${distanceMeters!} m away',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: nearby ? Colors.white : p.fg,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _RouteGridPainter extends CustomPainter {
  _RouteGridPainter({
    required this.gridColor,
    required this.routeColor,
    required this.workerColor,
    required this.destColor,
    required this.available,
    this.workerLat,
    this.workerLng,
    this.destLat,
    this.destLng,
  });

  final Color gridColor;
  final Color routeColor;
  final Color workerColor;
  final Color destColor;
  final bool available;
  final double? workerLat;
  final double? workerLng;
  final double? destLat;
  final double? destLng;

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    const step = 28.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    // Subtle road contours.
    final roadPaint = Paint()
      ..color = gridColor.withValues(alpha: 0.6)
      ..strokeWidth = 6
      ..style = PaintingStyle.stroke;
    canvas.drawPath(
      Path()
        ..moveTo(0, size.height * 0.72)
        ..quadraticBezierTo(size.width * 0.45, size.height * 0.55, size.width, size.height * 0.35),
      roadPaint,
    );

    final start = Offset(size.width * 0.24, size.height * 0.68);
    final end = Offset(size.width * 0.78, size.height * 0.32);

    // Draw connecting dashed route curve.
    final routePaint = Paint()
      ..color = routeColor
      ..strokeWidth = 3.2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final path = Path()
      ..moveTo(start.dx, start.dy)
      ..cubicTo(
        size.width * 0.42,
        size.height * 0.72,
        size.width * 0.56,
        size.height * 0.26,
        end.dx,
        end.dy,
      );
    for (final metric in path.computeMetrics()) {
      double dist = 0;
      while (dist < metric.length) {
        final next = min(dist + 9, metric.length);
        canvas.drawPath(metric.extractPath(dist, next), routePaint);
        dist += 15;
      }
    }

    // Destination pin.
    canvas.drawCircle(end, 14, Paint()..color = destColor.withValues(alpha: 0.16));
    canvas.drawCircle(end, 7, Paint()..color = destColor);
    canvas.drawCircle(end, 3, Paint()..color = Colors.white);

    // Worker pin with live pulse ring.
    if (available) {
      canvas.drawCircle(start, 20, Paint()..color = workerColor.withValues(alpha: 0.18));
    }
    canvas.drawCircle(start, 10, Paint()..color = workerColor);
    canvas.drawCircle(start, 4, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant _RouteGridPainter oldDelegate) {
    return oldDelegate.available != available ||
        oldDelegate.workerLat != workerLat ||
        oldDelegate.workerLng != workerLng ||
        oldDelegate.destLat != destLat ||
        oldDelegate.destLng != destLng;
  }
}

/// Admin Live Fleet Map Canvas plotting all active workers from `/api/admin/worker-locations`.
class FleetMapCanvas extends StatelessWidget {
  const FleetMapCanvas({super.key, required this.workers});

  final List<WorkerLiveLocation> workers;

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.paletteOf(context);
    final positioned = workers.where((w) => w.location != null).toList();

    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Container(
        height: 220,
        width: double.infinity,
        decoration: BoxDecoration(
          color: p.adminHeroStart,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: p.border),
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _FleetPainter(
                  workers: positioned,
                  gridColor: p.border.withValues(alpha: 0.5),
                  pinColor: p.brand,
                  busyColor: p.primary,
                ),
              ),
            ),
            Positioned(
              top: 12,
              left: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: p.card.withValues(alpha: 0.94),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: p.border),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(color: p.brand, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '${positioned.length} transmitting GPS',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: p.fg),
                    ),
                  ],
                ),
              ),
            ),
            if (positioned.isEmpty)
              Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: p.card.withValues(alpha: 0.92),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: p.border),
                  ),
                  child: Text(
                    'No field operatives transmitting fresh GPS (< 2m).',
                    style: TextStyle(fontSize: 12.5, color: p.mutedFg, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _FleetPainter extends CustomPainter {
  _FleetPainter({
    required this.workers,
    required this.gridColor,
    required this.pinColor,
    required this.busyColor,
  });

  final List<WorkerLiveLocation> workers;
  final Color gridColor;
  final Color pinColor;
  final Color busyColor;

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    for (double x = 0; x < size.width; x += 28) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 0; y < size.height; y += 28) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    if (workers.isEmpty) return;

    double minLat = workers.first.location!.latitude;
    double maxLat = minLat;
    double minLng = workers.first.location!.longitude;
    double maxLng = minLng;
    for (final w in workers) {
      final loc = w.location!;
      if (loc.latitude < minLat) minLat = loc.latitude;
      if (loc.latitude > maxLat) maxLat = loc.latitude;
      if (loc.longitude < minLng) minLng = loc.longitude;
      if (loc.longitude > maxLng) maxLng = loc.longitude;
    }

    final latSpan = max(0.01, maxLat - minLat);
    final lngSpan = max(0.01, maxLng - minLng);

    for (var i = 0; i < workers.length; i++) {
      final w = workers[i];
      final loc = w.location!;
      final nx = workers.length == 1 ? 0.5 : 0.16 + 0.68 * ((loc.longitude - minLng) / lngSpan);
      final ny = workers.length == 1 ? 0.52 : 0.22 + 0.58 * (1 - ((loc.latitude - minLat) / latSpan));
      final pt = Offset(size.width * nx, size.height * ny);
      final tone = w.activeTickets.isNotEmpty ? busyColor : pinColor;

      canvas.drawCircle(pt, 17, Paint()..color = tone.withValues(alpha: 0.18));
      canvas.drawCircle(pt, 8.5, Paint()..color = tone);
      canvas.drawCircle(pt, 3.2, Paint()..color = Colors.white);
    }
  }

  @override
  bool shouldRepaint(covariant _FleetPainter oldDelegate) {
    return oldDelegate.workers.length != workers.length;
  }
}
