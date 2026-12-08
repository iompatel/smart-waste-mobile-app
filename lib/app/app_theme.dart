import 'package:flutter/material.dart';

/// Semantic color tokens matching `SmartWasteWebPortal/design.md` (Calm Civic Utility).
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.bg,
    required this.card,
    required this.subtleCard,
    required this.fg,
    required this.mutedFg,
    required this.primary,
    required this.primarySoft,
    required this.brand,
    required this.brandInk,
    required this.brandSoft,
    required this.success,
    required this.successInk,
    required this.successSoft,
    required this.warning,
    required this.warningInk,
    required this.warningSoft,
    required this.danger,
    required this.dangerInk,
    required this.dangerSoft,
    required this.heroStart,
    required this.adminHeroStart,
    required this.border,
    required this.input,
  });

  final Color bg;
  final Color card;
  final Color subtleCard;
  final Color fg;
  final Color mutedFg;
  final Color primary;
  final Color primarySoft;
  final Color brand;
  final Color brandInk;
  final Color brandSoft;
  final Color success;
  final Color successInk;
  final Color successSoft;
  final Color warning;
  final Color warningInk;
  final Color warningSoft;
  final Color danger;
  final Color dangerInk;
  final Color dangerSoft;
  final Color heroStart;
  final Color adminHeroStart;
  final Color border;
  final Color input;

  static const light = AppPalette(
    bg: Color(0xFFF6F7F9),
    card: Color(0xFFFFFFFF),
    subtleCard: Color(0xFFEFF1F4),
    fg: Color(0xFF16181C),
    mutedFg: Color(0xFF62666D),
    primary: Color(0xFF006EDC),
    primarySoft: Color(0xFFE7F1FE),
    brand: Color(0xFF45BA50),
    brandInk: Color(0xFF00791B),
    brandSoft: Color(0xFFE5F5E7),
    success: Color(0xFF33A340),
    successInk: Color(0xFF107823),
    successSoft: Color(0xFFE6F5E8),
    warning: Color(0xFFE38F00),
    warningInk: Color(0xFF945000),
    warningSoft: Color(0xFFFFF4DE),
    danger: Color(0xFFEA3C3F),
    dangerInk: Color(0xFFBE222A),
    dangerSoft: Color(0xFFFDECEE),
    heroStart: Color(0xFFE5F5E7),
    adminHeroStart: Color(0xFFE7F1FE),
    border: Color(0xFFD1D4DA),
    input: Color(0xFFC7CBD0),
  );

  static const dark = AppPalette(
    bg: Color(0xFF090A0D),
    card: Color(0xFF121417),
    subtleCard: Color(0xFF1A1D22),
    fg: Color(0xFFF0F2F4),
    mutedFg: Color(0xFF9A9FA6),
    primary: Color(0xFF348FF9),
    primarySoft: Color(0xFF12233B),
    brand: Color(0xFF5ACE63),
    brandInk: Color(0xFF5ACE63),
    brandSoft: Color(0xFF132618),
    success: Color(0xFF45BA50),
    successInk: Color(0xFF5ACE63),
    successSoft: Color(0xFF132618),
    warning: Color(0xFFF5AE39),
    warningInk: Color(0xFFF5AE39),
    warningSoft: Color(0xFF2B2110),
    danger: Color(0xFFFF645F),
    dangerInk: Color(0xFFFF645F),
    dangerSoft: Color(0xFF2E1517),
    heroStart: Color(0xFF132618),
    adminHeroStart: Color(0xFF121E32),
    border: Color(0xFF262A32),
    input: Color(0xFF303640),
  );

  @override
  AppPalette copyWith({
    Color? bg,
    Color? card,
    Color? subtleCard,
    Color? fg,
    Color? mutedFg,
    Color? primary,
    Color? primarySoft,
    Color? brand,
    Color? brandInk,
    Color? brandSoft,
    Color? success,
    Color? successInk,
    Color? successSoft,
    Color? warning,
    Color? warningInk,
    Color? warningSoft,
    Color? danger,
    Color? dangerInk,
    Color? dangerSoft,
    Color? heroStart,
    Color? adminHeroStart,
    Color? border,
    Color? input,
  }) {
    return AppPalette(
      bg: bg ?? this.bg,
      card: card ?? this.card,
      subtleCard: subtleCard ?? this.subtleCard,
      fg: fg ?? this.fg,
      mutedFg: mutedFg ?? this.mutedFg,
      primary: primary ?? this.primary,
      primarySoft: primarySoft ?? this.primarySoft,
      brand: brand ?? this.brand,
      brandInk: brandInk ?? this.brandInk,
      brandSoft: brandSoft ?? this.brandSoft,
      success: success ?? this.success,
      successInk: successInk ?? this.successInk,
      successSoft: successSoft ?? this.successSoft,
      warning: warning ?? this.warning,
      warningInk: warningInk ?? this.warningInk,
      warningSoft: warningSoft ?? this.warningSoft,
      danger: danger ?? this.danger,
      dangerInk: dangerInk ?? this.dangerInk,
      dangerSoft: dangerSoft ?? this.dangerSoft,
      heroStart: heroStart ?? this.heroStart,
      adminHeroStart: adminHeroStart ?? this.adminHeroStart,
      border: border ?? this.border,
      input: input ?? this.input,
    );
  }

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;
    return AppPalette(
      bg: Color.lerp(bg, other.bg, t)!,
      card: Color.lerp(card, other.card, t)!,
      subtleCard: Color.lerp(subtleCard, other.subtleCard, t)!,
      fg: Color.lerp(fg, other.fg, t)!,
      mutedFg: Color.lerp(mutedFg, other.mutedFg, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      primarySoft: Color.lerp(primarySoft, other.primarySoft, t)!,
      brand: Color.lerp(brand, other.brand, t)!,
      brandInk: Color.lerp(brandInk, other.brandInk, t)!,
      brandSoft: Color.lerp(brandSoft, other.brandSoft, t)!,
      success: Color.lerp(success, other.success, t)!,
      successInk: Color.lerp(successInk, other.successInk, t)!,
      successSoft: Color.lerp(successSoft, other.successSoft, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningInk: Color.lerp(warningInk, other.warningInk, t)!,
      warningSoft: Color.lerp(warningSoft, other.warningSoft, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      dangerInk: Color.lerp(dangerInk, other.dangerInk, t)!,
      dangerSoft: Color.lerp(dangerSoft, other.dangerSoft, t)!,
      heroStart: Color.lerp(heroStart, other.heroStart, t)!,
      adminHeroStart: Color.lerp(adminHeroStart, other.adminHeroStart, t)!,
      border: Color.lerp(border, other.border, t)!,
      input: Color.lerp(input, other.input, t)!,
    );
  }
}

/// Application Material 3 light/dark themes aligned with the approved Calm Civic Utility design.
class AppTheme {
  static const double cardRadius = 22;
  static const double innerRadius = 16;
  static const double sheetRadius = 28;
  static const double navRadius = 30;

  static AppPalette paletteOf(BuildContext context) {
    final ext = Theme.of(context).extension<AppPalette>();
    if (ext != null) return ext;
    return Theme.of(context).brightness == Brightness.dark ? AppPalette.dark : AppPalette.light;
  }

  static TextStyle monoStyle(BuildContext context, {double size = 13, FontWeight weight = FontWeight.w600, Color? color}) {
    final p = paletteOf(context);
    return TextStyle(
      fontFamily: 'monospace',
      fontSize: size,
      fontWeight: weight,
      letterSpacing: 0.4,
      color: color ?? p.fg,
    );
  }

  static ThemeData get light => _buildTheme(Brightness.light, AppPalette.light);
  static ThemeData get dark => _buildTheme(Brightness.dark, AppPalette.dark);

  static ThemeData _buildTheme(Brightness brightness, AppPalette p) {
    final scheme = ColorScheme(
      brightness: brightness,
      primary: p.primary,
      onPrimary: Colors.white,
      primaryContainer: p.primarySoft,
      onPrimaryContainer: p.primary,
      secondary: p.brand,
      onSecondary: Colors.white,
      secondaryContainer: p.brandSoft,
      onSecondaryContainer: p.brandInk,
      tertiary: p.warning,
      onTertiary: Colors.white,
      error: p.danger,
      onError: Colors.white,
      errorContainer: p.dangerSoft,
      onErrorContainer: p.dangerInk,
      surface: p.card,
      onSurface: p.fg,
      surfaceContainerHighest: p.subtleCard,
      onSurfaceVariant: p.mutedFg,
      outline: p.input,
      outlineVariant: p.border,
    );

    final baseText = brightness == Brightness.dark
        ? ThemeData.dark(useMaterial3: true).textTheme
        : ThemeData.light(useMaterial3: true).textTheme;

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: p.bg,
      extensions: [p],
      textTheme: baseText.apply(
        bodyColor: p.fg,
        displayColor: p.fg,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: p.card,
        foregroundColor: p.fg,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: p.fg,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
        ),
        shape: Border(bottom: BorderSide(color: p.border.withValues(alpha: 0.7))),
      ),
      cardTheme: CardThemeData(
        color: p.card,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cardRadius),
          side: BorderSide(color: p.border.withValues(alpha: 0.85)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: brightness == Brightness.dark ? p.subtleCard : p.bg,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        labelStyle: TextStyle(color: p.mutedFg, fontSize: 14),
        hintStyle: TextStyle(color: p.mutedFg.withValues(alpha: 0.75), fontSize: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: p.input),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: p.input),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: p.primary, width: 1.8),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: p.danger),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: p.primary,
          foregroundColor: Colors.white,
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: p.fg,
          minimumSize: const Size(0, 46),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          side: BorderSide(color: p.border),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: p.primary,
          minimumSize: const Size(44, 44),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: p.subtleCard,
        selectedColor: p.primarySoft,
        side: BorderSide(color: p.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
        labelStyle: TextStyle(color: p.fg, fontSize: 12.5, fontWeight: FontWeight.w600),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.card,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(sheetRadius)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.card,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(cardRadius)),
      ),
      dividerTheme: DividerThemeData(color: p.border.withValues(alpha: 0.7), thickness: 1),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}
