import 'dart:math';

import 'package:flutter/material.dart';

import '../../app/app_theme.dart';

/// SmartWaste civic leaf emblem rendered on brand green (`#45BA50` -> `#33A340`).
class NatureLogo extends StatelessWidget {
  const NatureLogo({
    super.key,
    this.size = 64,
    this.inverted = false,
  });

  final double size;
  final bool inverted;

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.paletteOf(context);
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _NatureLogoPainter(
          primary: inverted ? Colors.white : p.brand,
          secondary: inverted ? const Color(0xFFF6F7F9) : p.success,
          accent: inverted ? p.brandInk : Colors.white,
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
    canvas.drawCircle(center, radius, bgPaint);

    final haloPaint = Paint()
      ..color = accent.withValues(alpha: 0.16)
      ..style = PaintingStyle.stroke
      ..strokeWidth = radius * 0.10;
    canvas.drawCircle(center, radius * 0.87, haloPaint);

    final leafPaint = Paint()
      ..color = accent.withValues(alpha: 0.96)
      ..style = PaintingStyle.fill;

    final leafPath = Path()
      ..moveTo(center.dx, center.dy - radius * 0.36)
      ..quadraticBezierTo(
        center.dx + radius * 0.38,
        center.dy - radius * 0.10,
        center.dx + radius * 0.11,
        center.dy + radius * 0.37,
      )
      ..quadraticBezierTo(
        center.dx,
        center.dy + radius * 0.45,
        center.dx - radius * 0.11,
        center.dy + radius * 0.37,
      )
      ..quadraticBezierTo(
        center.dx - radius * 0.38,
        center.dy - radius * 0.10,
        center.dx,
        center.dy - radius * 0.36,
      );
    canvas.drawPath(leafPath, leafPaint);

    final veinPaint = Paint()
      ..color = primary.withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = max(1.4, radius * 0.06)
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(center.dx, center.dy - radius * 0.22),
      Offset(center.dx, center.dy + radius * 0.30),
      veinPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _NatureLogoPainter oldDelegate) {
    return oldDelegate.primary != primary ||
        oldDelegate.secondary != secondary ||
        oldDelegate.accent != accent;
  }
}
