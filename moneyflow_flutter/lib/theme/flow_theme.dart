import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Warm "MoneyFlow Flow" design palette (dark default + light variant).
///
/// Ported from the Claude Design handoff `MoneyFlow Flow.dc.html`. Most of the
/// UI is hand-painted with explicit colors, so this palette is the single
/// source of truth pulled into every Flow screen via [FlowColors.of].
class FlowColors {
  final Brightness brightness;

  final Color bg;
  final Color surface;
  final Color surface2;
  final Color surface3;
  final Color border;
  final Color borderStrong;
  final Color text;
  final Color text2;
  final Color muted;
  final Color accent;
  final Color accent2;
  final Color income;
  final Color expense;
  final Color blue;
  final Color gold;
  final Color violet;
  final Color glass;

  const FlowColors({
    required this.brightness,
    required this.bg,
    required this.surface,
    required this.surface2,
    required this.surface3,
    required this.border,
    required this.borderStrong,
    required this.text,
    required this.text2,
    required this.muted,
    required this.accent,
    required this.accent2,
    required this.income,
    required this.expense,
    required this.blue,
    required this.gold,
    required this.violet,
    required this.glass,
  });

  bool get isDark => brightness == Brightness.dark;

  // --- opacity-derived "soft" tokens (color-mix with transparent in CSS) ---
  Color get accentSoft => accent.withOpacity(isDark ? 0.14 : 0.10);
  Color get accentLine => accent.withOpacity(isDark ? 0.30 : 0.22);
  Color get accentGlow => accent.withOpacity(isDark ? 0.50 : 0.28);
  Color get incomeSoft => income.withOpacity(isDark ? 0.14 : 0.12);
  Color get expenseSoft => expense.withOpacity(isDark ? 0.14 : 0.10);

  /// CSS `color-mix(in srgb, color X%, transparent)` → color.withOpacity(X).
  Color mix(Color color, double pct) => color.withOpacity(pct);

  static const FlowColors dark = FlowColors(
    brightness: Brightness.dark,
    bg: Color(0xFF120E09),
    surface: Color(0xFF1C170F),
    surface2: Color(0xFF241D14),
    surface3: Color(0xFF2C2419),
    border: Color(0xFF322A1E),
    borderStrong: Color(0xFF473A29),
    text: Color(0xFFF6EFE4),
    text2: Color(0xFFC7BCAD),
    muted: Color(0xFF8E8170),
    accent: Color(0xFFFF7A3C),
    accent2: Color(0xFFE2683C),
    income: Color(0xFF5BD6A5),
    expense: Color(0xFFFF6B6B),
    blue: Color(0xFF7AA5FF),
    gold: Color(0xFFFFC24B),
    violet: Color(0xFFC98BFF),
    glass: Color(0xB81C170F),
  );

  static const FlowColors light = FlowColors(
    brightness: Brightness.light,
    bg: Color(0xFFF6F0E7),
    surface: Color(0xFFFFFFFF),
    surface2: Color(0xFFF3ECE1),
    surface3: Color(0xFFECE3D5),
    border: Color(0xFFE7DDCD),
    borderStrong: Color(0xFFD6C9B5),
    text: Color(0xFF1C150D),
    text2: Color(0xFF574E42),
    muted: Color(0xFF8E8576),
    accent: Color(0xFFDA5520),
    accent2: Color(0xFFC0512F),
    income: Color(0xFF1B9E6B),
    expense: Color(0xFFDB4B4B),
    blue: Color(0xFF3F6FE0),
    gold: Color(0xFFC99016),
    violet: Color(0xFF9B5BD6),
    glass: Color(0xC7FFFFFF),
  );

  /// Resolve the active palette from the ambient theme brightness.
  static FlowColors of(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark ? dark : light;
  }
}

/// Typography helpers — `Space Grotesk` for numerals / display, `Manrope` for
/// body text, matching the design's font stack.
class FlowType {
  static TextStyle grotesk({
    required double size,
    FontWeight weight = FontWeight.w700,
    Color? color,
    double? letterSpacing,
    double? height,
    List<Shadow>? shadows,
  }) {
    return GoogleFonts.spaceGrotesk(
      fontSize: size,
      fontWeight: weight,
      color: color,
      letterSpacing: letterSpacing,
      height: height,
      shadows: shadows,
    );
  }

  static TextStyle manrope({
    required double size,
    FontWeight weight = FontWeight.w500,
    Color? color,
    double? letterSpacing,
    double? height,
    List<Shadow>? shadows,
  }) {
    return GoogleFonts.manrope(
      fontSize: size,
      fontWeight: weight,
      color: color,
      letterSpacing: letterSpacing,
      height: height,
      shadows: shadows,
    );
  }
}

/// Builds [ThemeData] for the Flow design so Material widgets (auth, pin,
/// dialogs, snackbars) inherit sensible defaults.
class FlowTheme {
  static ThemeData _build(FlowColors c) {
    final base = c.isDark ? ThemeData.dark() : ThemeData.light();
    return base.copyWith(
      scaffoldBackgroundColor: c.bg,
      canvasColor: c.bg,
      colorScheme: (c.isDark
              ? const ColorScheme.dark()
              : const ColorScheme.light())
          .copyWith(
        brightness: c.brightness,
        primary: c.accent,
        onPrimary: Colors.white,
        secondary: c.accent2,
        surface: c.surface,
        onSurface: c.text,
        error: c.expense,
      ),
      textTheme: GoogleFonts.manropeTextTheme(base.textTheme).apply(
        bodyColor: c.text,
        displayColor: c.text,
      ),
      dividerColor: c.border,
      iconTheme: IconThemeData(color: c.text2),
      appBarTheme: AppBarTheme(
        backgroundColor: c.bg,
        elevation: 0,
        foregroundColor: c.text,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: c.accent),
    );
  }

  static ThemeData light() => _build(FlowColors.light);
  static ThemeData dark() => _build(FlowColors.dark);
}
