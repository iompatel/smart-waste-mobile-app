import 'dart:math';

import 'package:flutter/material.dart';

import '../../app/app_flavor.dart';
import '../../app/app_theme.dart';

/// Displays each separate SmartWaste app's custom-generated premium logo emblem inside
/// an Apple/Linear-grade squircle frame, with a painted civic-leaf fallback for environments without assets.
class NatureLogo extends StatelessWidget {
  const NatureLogo({
    super.key,
    this.size = 64,
    this.inverted = false,
    this.flavorOverride,
  });

  final double size;
  final bool inverted;
  final AppFlavor? flavorOverride;

  @override
  Widget build(BuildContext context) {
    final flavor = flavorOverride ?? AppFlavorConfig.current;
    final assetPath = switch (flavor) {
      AppFlavor.citizen => 'assets/logos/citizen_logo.png',
      AppFlavor.worker => 'assets/logos/worker_logo.png',
      AppFlavor.admin => 'assets/logos/admin_logo.png',
    };
    final radius = (size * 0.24).clamp(6.0, 26.0);
    final p = AppTheme.paletteOf(context);

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: inverted
              ? Colors.white.withValues(alpha: 0.34)
              : p.border.withValues(alpha: 0.7),
          width: size >= 64 ? 1.5 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: inverted ? 0.28 : 0.14),
            blurRadius: size * 0.22,
            offset: Offset(0, size * 0.08),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(max(4.0, radius - 1)),
        child: Image.asset(
          assetPath,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => CustomPaint(
            painter: _NatureLogoPainter(
              primary: inverted ? Colors.white : p.brand,
              secondary: inverted ? const Color(0xFFF6F7F9) : p.success,
              accent: inverted ? p.brandInk : Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}

class _NatureLogoPainter extends CustomPainter {
  _NatureLogoPainter({
    required this.primary,
    required this.secondary,
    required this.accent,
  });

  final Color primary;
  final Color secondary;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final center = rect.center;
    final radius = min(size.width, size.height) / 2;

    final bgPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [primary, secondary],
      ).createShader(rect);
    canvas.drawRect(rect, bgPaint);

    final leafPaint = Paint()
      ..color = accent.withValues(alpha: 0.96)
      ..style = PaintingStyle.fill;

    final leafPath = Path()
      ..moveTo(center.dx, center.dy - radius * 0.42)
      ..quadraticBezierTo(
        center.dx + radius * 0.44,
        center.dy - radius * 0.12,
        center.dx + radius * 0.14,
        center.dy + radius * 0.42,
      )
      ..quadraticBezierTo(
        center.dx,
        center.dy + radius * 0.50,
        center.dx - radius * 0.14,
        center.dy + radius * 0.42,
      )
      ..quadraticBezierTo(
        center.dx - radius * 0.44,
        center.dy - radius * 0.12,
        center.dx,
        center.dy - radius * 0.42,
      );
    canvas.drawPath(leafPath, leafPaint);
  }

  @override
  bool shouldRepaint(covariant _NatureLogoPainter oldDelegate) {
    return oldDelegate.primary != primary ||
        oldDelegate.secondary != secondary ||
        oldDelegate.accent != accent;
  }
}
