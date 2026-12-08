import 'package:flutter/material.dart';

import '../../app/app_theme.dart';

/// Calm Civic Utility card surface with hairline border (`borderRadius: 22`).
class GlassCard extends StatelessWidget {
  const GlassCard({super.key, required this.child, this.padding, this.backgroundColor});

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.paletteOf(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: backgroundColor ?? p.card,
        border: Border.all(color: p.border.withValues(alpha: 0.88)),
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        boxShadow: Theme.of(context).brightness == Brightness.light
            ? [
                BoxShadow(
                  color: const Color(0xFF16181C).withValues(alpha: 0.04),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ]
            : null,
      ),
      child: Padding(
        padding: padding ?? const EdgeInsets.all(18),
        child: child,
      ),
    );
  }
}
