import 'dart:math';

import 'package:flutter/material.dart';

class NatureLogo extends StatelessWidget {
  const NatureLogo({
    super.key,
    this.size = 64,
  });

  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _NatureLogoPainter(
          primary: scheme.primary,
          secondary: scheme.secondary,
          background: scheme.surfaceContainerHighest,
        ),
      ),
    );
  }
}

class _NatureLogoPainter extends CustomPainter {
  _NatureLogoPainter({
    required this.primary,
    required this.secondary,
    required this.background,
  });

  final Color primary;
  final Color secondary;
  final Color background;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final center = rect.center;
    final radius = min(size.width, size.height) / 2;

    final bgPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          primary.withValues(alpha: 0.9),
          secondary.withValues(alpha: 0.9),
        ],
      ).createShader(rect);
    canvas.drawCircle(center, radius, bgPaint);

    final haloPaint = Paint()
      ..color = background.withValues(alpha: 0.18)
      ..style = PaintingStyle.stroke
      ..strokeWidth = radius * 0.12;
    canvas.drawCircle(center, radius * 0.88, haloPaint);

    final leafPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.94)
      ..style = PaintingStyle.fill;

    final leafPath = Path();
    leafPath.moveTo(center.dx, center.dy - radius * 0.35);
    leafPath.quadraticBezierTo(
      center.dx + radius * 0.38,
      center.dy - radius * 0.10,
      center.dx + radius * 0.10,
      center.dy + radius * 0.38,
    );
    leafPath.quadraticBezierTo(
      center.dx,
      center.dy + radius * 0.46,
      center.dx - radius * 0.10,
      center.dy + radius * 0.38,
    );
    leafPath.quadraticBezierTo(
      center.dx - radius * 0.38,
      center.dy - radius * 0.10,
      center.dx,
      center.dy - radius * 0.35,
    );
    canvas.drawPath(leafPath, leafPaint);

    final veinPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = radius * 0.06
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(center.dx, center.dy - radius * 0.25),
      Offset(center.dx, center.dy + radius * 0.30),
      veinPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _NatureLogoPainter oldDelegate) {
    return oldDelegate.primary != primary ||
        oldDelegate.secondary != secondary ||
        oldDelegate.background != background;
  }
}

