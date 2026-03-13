import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class AppTheme {
  static const _iosBlue = Color(0xFF007AFF);
  static const _iosGreen = Color(0xFF34C759);
  static const _iosOrange = Color(0xFFFF9500);
  static const _iosRed = Color(0xFFFF3B30);
  static const _iosGray6 = Color(0xFFF2F2F7);
  static const _iosGray5 = Color(0xFFE5E5EA);
  static const _iosDarkSurface = Color(0xFF1C1C1E);
  static const _iosDarkSecondary = Color(0xFF2C2C2E);
  static const _iosDarkTertiary = Color(0xFF3A3A3C);

  static ThemeData get light => _build(Brightness.light);
  static ThemeData get dark => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final scheme = ColorScheme(
      brightness: brightness,
      primary: _iosBlue,
      onPrimary: Colors.white,
      secondary: _iosGreen,
      onSecondary: Colors.white,
      tertiary: _iosOrange,
      onTertiary: Colors.white,
      error: _iosRed,
      onError: Colors.white,
      surface: isDark ? _iosDarkSurface : Colors.white,
      onSurface: isDark ? Colors.white : const Color(0xFF1C1C1E),
      surfaceContainerHighest: isDark ? _iosDarkSecondary : _iosGray6,
    );

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      platform: TargetPlatform.iOS,
      typography: Typography.material2021(platform: TargetPlatform.iOS),
      textTheme: isDark ? Typography.whiteCupertino : Typography.blackCupertino,
      scaffoldBackgroundColor: isDark ? Colors.black : _iosGray6,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: CupertinoPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
        },
      ),
      cupertinoOverrideTheme: CupertinoThemeData(
        primaryColor: _iosBlue,
        scaffoldBackgroundColor: isDark ? Colors.black : _iosGray6,
        barBackgroundColor: scheme.surface,
        textTheme: CupertinoTextThemeData(
          primaryColor: scheme.onSurface,
          navTitleTextStyle: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w600,
            color: scheme.onSurface,
          ),
        ),
      ),
    );

    final border = OutlineInputBorder(
      borderRadius: const BorderRadius.all(Radius.circular(12)),
      borderSide: BorderSide(color: scheme.outline.withValues(alpha: 0.2)),
    );

    return base.copyWith(
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: base.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
        surfaceTintColor: Colors.transparent,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      cardTheme: CardThemeData(
        color: scheme.surface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(16))),
      ),
      listTileTheme: const ListTileThemeData(
        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      ),
      dividerTheme: DividerThemeData(color: scheme.outline.withValues(alpha: 0.2)),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark ? _iosDarkTertiary : _iosGray5,
        border: border,
        enabledBorder: border,
        focusedBorder: border.copyWith(borderSide: BorderSide(color: scheme.primary, width: 1.2)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: scheme.surfaceContainerHighest,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: const StadiumBorder(),
          textStyle: base.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          shape: const StadiumBorder(),
          side: BorderSide(color: scheme.outline.withValues(alpha: 0.2)),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return Colors.white;
          return isDark ? _iosDarkTertiary : Colors.white;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return _iosGreen;
          return isDark ? _iosDarkSecondary : _iosGray5;
        }),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: scheme.surface,
        contentTextStyle: base.textTheme.bodyMedium?.copyWith(color: scheme.onSurface),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
