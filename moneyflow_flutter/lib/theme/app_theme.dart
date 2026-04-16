import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Wise 设计系统颜色常量
class AppColors {
  // 主色
  static const Color nearBlack = Color(0xFF0e0f0c);
  static const Color wiseGreen = Color(0xFF9fe870);
  static const Color darkGreen = Color(0xFF163300);
  static const Color lightMint = Color(0xFFe2f6d5);
  static const Color pastelGreen = Color(0xFFcdffad);

  // 语义色
  static const Color positiveGreen = Color(0xFF054d28);
  static const Color dangerRed = Color(0xFFd03238);
  static const Color warningYellow = Color(0xFFffd11a);
  static const Color brightOrange = Color(0xFFffc091);

  // 中性色
  static const Color warmDark = Color(0xFF454745);
  static const Color gray = Color(0xFF868685);
  static const Color lightSurface = Color(0xFFe8ebe6);

  // 背景
  static const Color background = Color(0xFFffffff);
  static const Color darkBackground = Color(0xFF0e0f0c);
  static const Color cardBackground = Color(0xFFffffff);

  // Ring shadow 颜色
  static const Color ringColor = Color(0x1F0e0f0c); // rgba(14,15,12,0.12)

  // 侧边栏
  static const Color sideNavBg = Color(0xFF0e0f0c);
  static const Color sideNavSelected = Color(0x269fe870); // wiseGreen 15%
  static const Color sideNavText = Color(0xFFffffff);
  static const Color sideNavTextMuted = Color(0x99ffffff);

  // 按钮次级 bg
  static const Color secondaryBtnBg = Color(0x14163300); // darkGreen 8%

  // ==================== Airbnb 主题颜色 ====================
  // Primary Brand
  static const Color rauschRed = Color(0xFFff385c);
  static const Color deepRausch = Color(0xFFe00b41);
  static const Color errorRed = Color(0xFFc13515);

  // Premium Tiers
  static const Color luxePurple = Color(0xFF460479);
  static const Color plusMagenta = Color(0xFF92174d);

  // Text Scale
  static const Color airbnbNearBlack = Color(0xFF222222);
  static const Color airbnbFocusedGray = Color(0xFF3f3f3f);
  static const Color airbnbSecondaryGray = Color(0xFF6a6a6a);
  static const Color airbnbDisabled = Color(0x3D000000); // rgba(0,0,0,0.24)
  static const Color airbnbLinkDisabled = Color(0xFF929292);

  // Interactive
  static const Color legalBlue = Color(0xFF428bff);
  static const Color borderGray = Color(0xFFc1c1c1);
  static const Color lightSurfaceAirbnb = Color(0xFFf2f2f2);

  // Surface
  static const Color pureWhite = Color(0xFFffffff);

  // Airbnb 暗色主题
  static const Color airbnbDarkSurface = Color(0xFF1a1a1a);
  static const Color airbnbDarkCard = Color(0xFF262626);
  static const Color airbnbDarkBorder = Color(0xFF3d3d3d);

  // ==================== Kinetic Vault 主题颜色 ====================
  static const Color kineticFinancialSlate = Color(0xFF003EC7);
  static const Color kineticWarmBlue = Color(0xFF0052FF);
  static const Color kineticDeepSlate = Color(0xFF0B1C30);
  static const Color kineticScaffoldBg = Color(0xFFF8F9FF);
  static const Color kineticContainerLow = Color(0xFFEFF4FF);
  static const Color kineticCardWhite = Color(0xFFFFFFFF);
}

/// 应用主题
class AppTheme {
  static ThemeData light() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      fontFamily: 'Inter',
      colorScheme: const ColorScheme(
        brightness: Brightness.light,
        primary: AppColors.wiseGreen,
        onPrimary: AppColors.darkGreen,
        primaryContainer: AppColors.lightMint,
        onPrimaryContainer: AppColors.darkGreen,
        secondary: AppColors.warmDark,
        onSecondary: AppColors.background,
        secondaryContainer: AppColors.lightSurface,
        onSecondaryContainer: AppColors.nearBlack,
        tertiary: AppColors.positiveGreen,
        onTertiary: AppColors.background,
        error: AppColors.dangerRed,
        onError: AppColors.background,
        surface: AppColors.background,
        onSurface: AppColors.nearBlack,
        surfaceContainerHighest: AppColors.lightSurface,
        onSurfaceVariant: AppColors.warmDark,
        outline: AppColors.ringColor,
        outlineVariant: AppColors.lightSurface,
      ),

      // 应用栏
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.nearBlack,
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: TextStyle(
          color: AppColors.nearBlack,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          fontFamily: 'Inter',
        ),
        iconTheme: IconThemeData(color: AppColors.nearBlack),
      ),

      // Scaffold 背景
      scaffoldBackgroundColor: AppColors.background,

      // 卡片
      cardTheme: CardTheme(
        color: AppColors.cardBackground,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.ringColor, width: 1),
        ),
        margin: EdgeInsets.zero,
      ),

      // ElevatedButton（主 CTA）
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.wiseGreen,
          foregroundColor: AppColors.darkGreen,
          elevation: 0,
          shadowColor: Colors.transparent,
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 0),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            fontFamily: 'Inter',
          ),
        ),
      ),

      // OutlinedButton
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.nearBlack,
          side: const BorderSide(color: AppColors.ringColor, width: 1),
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 0),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            fontFamily: 'Inter',
          ),
        ),
      ),

      // TextButton
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.warmDark,
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            fontFamily: 'Inter',
          ),
        ),
      ),

      // 输入框
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.lightSurface.withOpacity(0.5),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.ringColor, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.nearBlack, width: 1),
        ),
        labelStyle: const TextStyle(
          color: AppColors.gray,
          fontSize: 14,
          fontWeight: FontWeight.w400,
        ),
        hintStyle: const TextStyle(
          color: AppColors.gray,
          fontSize: 14,
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),

      // 对话框
      dialogTheme: DialogTheme(
        backgroundColor: AppColors.background,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        elevation: 0,
        titleTextStyle: const TextStyle(
          color: AppColors.nearBlack,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          fontFamily: 'Inter',
        ),
      ),

      // 底部导航
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.background,
        indicatorColor: AppColors.lightMint,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const IconThemeData(color: AppColors.darkGreen);
          }
          return const IconThemeData(color: AppColors.gray);
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const TextStyle(
              color: AppColors.darkGreen,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              fontFamily: 'Inter',
            );
          }
          return const TextStyle(
            color: AppColors.gray,
            fontSize: 12,
            fontFamily: 'Inter',
          );
        }),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shadowColor: Colors.transparent,
      ),

      // BottomSheet
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.background,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        elevation: 0,
      ),

      // Snackbar
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.nearBlack,
        contentTextStyle: const TextStyle(
          color: Colors.white,
          fontSize: 14,
          fontFamily: 'Inter',
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),

      // Divider
      dividerTheme: const DividerThemeData(
        color: AppColors.ringColor,
        thickness: 1,
        space: 0,
      ),

      // Switch
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return AppColors.darkGreen;
          return AppColors.gray;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return AppColors.wiseGreen;
          return AppColors.lightSurface;
        }),
      ),

      // Chip
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.lightSurface,
        selectedColor: AppColors.lightMint,
        labelStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: AppColors.nearBlack,
          fontFamily: 'Inter',
        ),
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      ),

      // 文字主题
      textTheme: const TextTheme(
        displayLarge: TextStyle(
          fontSize: 48,
          fontWeight: FontWeight.w800,
          color: AppColors.nearBlack,
          fontFamily: 'Inter',
        ),
        displayMedium: TextStyle(
          fontSize: 36,
          fontWeight: FontWeight.w800,
          color: AppColors.nearBlack,
          fontFamily: 'Inter',
        ),
        headlineLarge: TextStyle(
          fontSize: 28,
          fontWeight: FontWeight.w700,
          color: AppColors.nearBlack,
          fontFamily: 'Inter',
        ),
        headlineMedium: TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w700,
          color: AppColors.nearBlack,
          fontFamily: 'Inter',
        ),
        headlineSmall: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: AppColors.nearBlack,
          fontFamily: 'Inter',
        ),
        titleLarge: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: AppColors.nearBlack,
          fontFamily: 'Inter',
        ),
        titleMedium: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: AppColors.nearBlack,
          fontFamily: 'Inter',
        ),
        titleSmall: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: AppColors.nearBlack,
          fontFamily: 'Inter',
        ),
        bodyLarge: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w400,
          color: AppColors.nearBlack,
          fontFamily: 'Inter',
        ),
        bodyMedium: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w400,
          color: AppColors.nearBlack,
          fontFamily: 'Inter',
        ),
        bodySmall: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w400,
          color: AppColors.warmDark,
          fontFamily: 'Inter',
        ),
        labelLarge: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: AppColors.nearBlack,
          fontFamily: 'Inter',
        ),
        labelSmall: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w500,
          color: AppColors.gray,
          fontFamily: 'Inter',
        ),
      ),
    );
  }

  static ThemeData dark() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: 'Inter',
      colorScheme: const ColorScheme(
        brightness: Brightness.dark,
        primary: AppColors.wiseGreen,
        onPrimary: AppColors.darkGreen,
        primaryContainer: Color(0xFF1a3300),
        onPrimaryContainer: AppColors.wiseGreen,
        secondary: AppColors.lightMint,
        onSecondary: AppColors.nearBlack,
        secondaryContainer: Color(0xFF1a2a1a),
        onSecondaryContainer: AppColors.lightMint,
        tertiary: AppColors.wiseGreen,
        onTertiary: AppColors.darkGreen,
        error: AppColors.dangerRed,
        onError: Colors.white,
        surface: Color(0xFF1a1c1a),
        onSurface: Colors.white,
        surfaceContainerHighest: Color(0xFF262826),
        onSurfaceVariant: AppColors.lightMint,
        outline: Color(0xFF3a3c3a),
        outlineVariant: Color(0xFF2a2c2a),
      ),

      scaffoldBackgroundColor: const Color(0xFF121412),

      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF1a1c1a),
        foregroundColor: Colors.white,
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: TextStyle(
          color: Colors.white,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          fontFamily: 'Inter',
        ),
        iconTheme: IconThemeData(color: Colors.white),
      ),

      cardTheme: CardTheme(
        color: const Color(0xFF1e201e),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0xFF2e302e), width: 1),
        ),
        margin: EdgeInsets.zero,
      ),

      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.wiseGreen,
          foregroundColor: AppColors.darkGreen,
          elevation: 0,
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 0),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            fontFamily: 'Inter',
          ),
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: Colors.white,
          side: const BorderSide(color: Color(0xFF3a3c3a), width: 1),
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 0),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            fontFamily: 'Inter',
          ),
        ),
      ),

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.lightMint,
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            fontFamily: 'Inter',
          ),
        ),
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFF262826),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF3a3c3a), width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.wiseGreen, width: 1),
        ),
        labelStyle: const TextStyle(
          color: AppColors.gray,
          fontSize: 14,
        ),
        hintStyle: const TextStyle(
          color: AppColors.gray,
          fontSize: 14,
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),

      dialogTheme: DialogTheme(
        backgroundColor: const Color(0xFF1e201e),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        elevation: 0,
        titleTextStyle: const TextStyle(
          color: Colors.white,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          fontFamily: 'Inter',
        ),
      ),

      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: const Color(0xFF1a1c1a),
        indicatorColor: AppColors.darkGreen,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const IconThemeData(color: AppColors.wiseGreen);
          }
          return const IconThemeData(color: AppColors.gray);
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const TextStyle(
              color: AppColors.wiseGreen,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              fontFamily: 'Inter',
            );
          }
          return const TextStyle(
            color: AppColors.gray,
            fontSize: 12,
            fontFamily: 'Inter',
          );
        }),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),

      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Color(0xFF1e201e),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        elevation: 0,
      ),

      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.wiseGreen,
        contentTextStyle: const TextStyle(
          color: AppColors.darkGreen,
          fontSize: 14,
          fontFamily: 'Inter',
          fontWeight: FontWeight.w600,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),

      dividerTheme: const DividerThemeData(
        color: Color(0xFF2a2c2a),
        thickness: 1,
        space: 0,
      ),

      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return AppColors.darkGreen;
          return AppColors.gray;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return AppColors.wiseGreen;
          return const Color(0xFF2a2c2a);
        }),
      ),

      chipTheme: const ChipThemeData(
        backgroundColor: Color(0xFF262826),
        selectedColor: Color(0xFF1a3300),
        labelStyle: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: Colors.white,
          fontFamily: 'Inter',
        ),
        shape: StadiumBorder(),
        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      ),

      textTheme: const TextTheme(
        displayLarge: TextStyle(fontSize: 48, fontWeight: FontWeight.w800, color: Colors.white, fontFamily: 'Inter'),
        displayMedium: TextStyle(fontSize: 36, fontWeight: FontWeight.w800, color: Colors.white, fontFamily: 'Inter'),
        headlineLarge: TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: Colors.white, fontFamily: 'Inter'),
        headlineMedium: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: Colors.white, fontFamily: 'Inter'),
        headlineSmall: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: Colors.white, fontFamily: 'Inter'),
        titleLarge: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: Colors.white, fontFamily: 'Inter'),
        titleMedium: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.white, fontFamily: 'Inter'),
        titleSmall: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.white, fontFamily: 'Inter'),
        bodyLarge: TextStyle(fontSize: 16, fontWeight: FontWeight.w400, color: Colors.white, fontFamily: 'Inter'),
        bodyMedium: TextStyle(fontSize: 14, fontWeight: FontWeight.w400, color: Colors.white, fontFamily: 'Inter'),
        bodySmall: TextStyle(fontSize: 12, fontWeight: FontWeight.w400, color: AppColors.gray, fontFamily: 'Inter'),
        labelLarge: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.white, fontFamily: 'Inter'),
        labelSmall: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: AppColors.gray, fontFamily: 'Inter'),
      ),
    );
  }

  // ==================== Airbnb 主题 ====================

  /// Airbnb 三层卡片阴影
  static List<BoxShadow> _airbnbCardShadow([
    Color shadowColor = const Color(0x19000000),
  ]) {
    return [
      BoxShadow(color: shadowColor.withOpacity(0.02), blurRadius: 0, spreadRadius: 0, offset: Offset.zero),
      BoxShadow(color: shadowColor.withOpacity(0.04), blurRadius: 6, spreadRadius: 0, offset: const Offset(0, 2)),
      BoxShadow(color: shadowColor.withOpacity(0.10), blurRadius: 8, spreadRadius: 0, offset: const Offset(0, 4)),
    ];
  }

  static List<BoxShadow> _airbnbHoverShadow([
    Color shadowColor = const Color(0x14000000),
  ]) {
    return [
      BoxShadow(color: shadowColor.withOpacity(0.08), blurRadius: 12, spreadRadius: 0, offset: const Offset(0, 4)),
    ];
  }

  static ThemeData airbnbLight() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      fontFamily: 'Inter',
      colorScheme: const ColorScheme(
        brightness: Brightness.light,
        primary: AppColors.rauschRed,
        onPrimary: Colors.white,
        primaryContainer: Color(0xFFfff1f2),
        onPrimaryContainer: AppColors.rauschRed,
        secondary: AppColors.airbnbNearBlack,
        onSecondary: Colors.white,
        secondaryContainer: AppColors.lightSurfaceAirbnb,
        onSecondaryContainer: AppColors.airbnbNearBlack,
        tertiary: AppColors.luxePurple,
        onTertiary: Colors.white,
        error: AppColors.errorRed,
        onError: Colors.white,
        surface: AppColors.pureWhite,
        onSurface: AppColors.airbnbNearBlack,
        surfaceContainerHighest: AppColors.lightSurfaceAirbnb,
        onSurfaceVariant: AppColors.airbnbSecondaryGray,
        outline: AppColors.borderGray,
        outlineVariant: AppColors.lightSurfaceAirbnb,
      ),

      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.pureWhite,
        foregroundColor: AppColors.airbnbNearBlack,
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: TextStyle(
          color: AppColors.airbnbNearBlack,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          fontFamily: 'Inter',
        ),
        iconTheme: IconThemeData(color: AppColors.airbnbNearBlack),
      ),

      scaffoldBackgroundColor: const Color(0xFFf7f7f7),

      cardTheme: CardTheme(
        color: AppColors.pureWhite,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        margin: EdgeInsets.zero,
      ),

      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.airbnbNearBlack,
          foregroundColor: Colors.white,
          elevation: 0,
          shadowColor: Colors.transparent,
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 0),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w500,
            fontFamily: 'Inter',
          ),
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.airbnbNearBlack,
          side: const BorderSide(color: AppColors.borderGray, width: 1),
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 0),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w500,
            fontFamily: 'Inter',
          ),
        ),
      ),

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.rauschRed,
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            fontFamily: 'Inter',
          ),
        ),
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.pureWhite,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.borderGray, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.airbnbNearBlack, width: 1),
        ),
        labelStyle: const TextStyle(
          color: AppColors.airbnbSecondaryGray,
          fontSize: 14,
          fontWeight: FontWeight.w400,
        ),
        hintStyle: const TextStyle(
          color: AppColors.airbnbLinkDisabled,
          fontSize: 14,
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),

      dialogTheme: DialogTheme(
        backgroundColor: AppColors.pureWhite,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        elevation: 0,
        titleTextStyle: const TextStyle(
          color: AppColors.airbnbNearBlack,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          fontFamily: 'Inter',
        ),
      ),

      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.pureWhite,
        indicatorColor: AppColors.rauschRed.withOpacity(0.1),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const IconThemeData(color: AppColors.rauschRed);
          }
          return const IconThemeData(color: AppColors.airbnbSecondaryGray);
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const TextStyle(
              color: AppColors.rauschRed,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              fontFamily: 'Inter',
            );
          }
          return const TextStyle(
            color: AppColors.airbnbSecondaryGray,
            fontSize: 12,
            fontWeight: FontWeight.w400,
            fontFamily: 'Inter',
          );
        }),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shadowColor: Colors.transparent,
      ),

      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.pureWhite,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        elevation: 0,
      ),

      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.airbnbNearBlack,
        contentTextStyle: const TextStyle(
          color: Colors.white,
          fontSize: 14,
          fontFamily: 'Inter',
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),

      dividerTheme: const DividerThemeData(
        color: AppColors.borderGray,
        thickness: 1,
        space: 0,
      ),

      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return AppColors.rauschRed;
          return Colors.white;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return AppColors.rauschRed.withOpacity(0.5);
          return AppColors.borderGray;
        }),
      ),

      chipTheme: const ChipThemeData(
        backgroundColor: AppColors.lightSurfaceAirbnb,
        selectedColor: Color(0xFFfff1f2),
        labelStyle: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: AppColors.airbnbNearBlack,
          fontFamily: 'Inter',
        ),
        shape: StadiumBorder(),
        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      ),

      textTheme: const TextTheme(
        displayLarge: TextStyle(fontSize: 48, fontWeight: FontWeight.w700, color: AppColors.airbnbNearBlack, fontFamily: 'Inter'),
        displayMedium: TextStyle(fontSize: 36, fontWeight: FontWeight.w700, color: AppColors.airbnbNearBlack, fontFamily: 'Inter'),
        headlineLarge: TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: AppColors.airbnbNearBlack, fontFamily: 'Inter'),
        headlineMedium: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: AppColors.airbnbNearBlack, fontFamily: 'Inter'),
        headlineSmall: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: AppColors.airbnbNearBlack, fontFamily: 'Inter'),
        titleLarge: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.airbnbNearBlack, fontFamily: 'Inter'),
        titleMedium: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.airbnbNearBlack, fontFamily: 'Inter'),
        titleSmall: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.airbnbNearBlack, fontFamily: 'Inter'),
        bodyLarge: TextStyle(fontSize: 16, fontWeight: FontWeight.w400, color: AppColors.airbnbNearBlack, fontFamily: 'Inter'),
        bodyMedium: TextStyle(fontSize: 14, fontWeight: FontWeight.w400, color: AppColors.airbnbNearBlack, fontFamily: 'Inter'),
        bodySmall: TextStyle(fontSize: 12, fontWeight: FontWeight.w400, color: AppColors.airbnbSecondaryGray, fontFamily: 'Inter'),
        labelLarge: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.airbnbNearBlack, fontFamily: 'Inter'),
        labelSmall: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: AppColors.airbnbSecondaryGray, fontFamily: 'Inter'),
      ),
    );
  }

  static ThemeData airbnbDark() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: 'Inter',
      colorScheme: const ColorScheme(
        brightness: Brightness.dark,
        primary: AppColors.rauschRed,
        onPrimary: Colors.white,
        primaryContainer: Color(0xFF4a0d1a),
        onPrimaryContainer: AppColors.rauschRed,
        secondary: Color(0xFFe8e8e8),
        onSecondary: AppColors.airbnbNearBlack,
        secondaryContainer: Color(0xFF3d3d3d),
        onSecondaryContainer: Color(0xFFe8e8e8),
        tertiary: AppColors.plusMagenta,
        onTertiary: Colors.white,
        error: AppColors.rauschRed,
        onError: Colors.white,
        surface: AppColors.airbnbDarkSurface,
        onSurface: Color(0xFFe8e8e8),
        surfaceContainerHighest: Color(0xFF333333),
        onSurfaceVariant: Color(0xFFb0b0b0),
        outline: Color(0xFF5a5a5a),
        outlineVariant: Color(0xFF3d3d3d),
      ),

      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.airbnbDarkSurface,
        foregroundColor: Color(0xFFe8e8e8),
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: TextStyle(
          color: Color(0xFFe8e8e8),
          fontSize: 18,
          fontWeight: FontWeight.w700,
          fontFamily: 'Inter',
        ),
        iconTheme: IconThemeData(color: Color(0xFFe8e8e8)),
      ),

      scaffoldBackgroundColor: const Color(0xFF121212),

      cardTheme: CardTheme(
        color: AppColors.airbnbDarkCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        margin: EdgeInsets.zero,
      ),

      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: Color(0xFFe8e8e8),
          foregroundColor: AppColors.airbnbNearBlack,
          elevation: 0,
          shadowColor: Colors.transparent,
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 0),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w500,
            fontFamily: 'Inter',
          ),
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: const Color(0xFFe8e8e8),
          side: const BorderSide(color: Color(0xFF5a5a5a), width: 1),
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 0),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w500,
            fontFamily: 'Inter',
          ),
        ),
      ),

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.rauschRed,
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            fontFamily: 'Inter',
          ),
        ),
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFF2a2a2a),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Color(0xFF5a5a5a), width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.rauschRed, width: 1),
        ),
        labelStyle: const TextStyle(
          color: Color(0xFFb0b0b0),
          fontSize: 14,
          fontWeight: FontWeight.w400,
        ),
        hintStyle: const TextStyle(
          color: Color(0xFF7a7a7a),
          fontSize: 14,
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),

      dialogTheme: DialogTheme(
        backgroundColor: AppColors.airbnbDarkCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        elevation: 0,
        titleTextStyle: const TextStyle(
          color: Color(0xFFe8e8e8),
          fontSize: 18,
          fontWeight: FontWeight.w700,
          fontFamily: 'Inter',
        ),
      ),

      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.airbnbDarkSurface,
        indicatorColor: AppColors.rauschRed.withOpacity(0.2),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const IconThemeData(color: AppColors.rauschRed);
          }
          return const IconThemeData(color: Color(0xFFb0b0b0));
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const TextStyle(
              color: AppColors.rauschRed,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              fontFamily: 'Inter',
            );
          }
          return const TextStyle(
            color: Color(0xFFb0b0b0),
            fontSize: 12,
            fontWeight: FontWeight.w400,
            fontFamily: 'Inter',
          );
        }),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shadowColor: Colors.transparent,
      ),

      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.airbnbDarkCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        elevation: 0,
      ),

      snackBarTheme: SnackBarThemeData(
        backgroundColor: const Color(0xFFe8e8e8),
        contentTextStyle: const TextStyle(
          color: AppColors.airbnbNearBlack,
          fontSize: 14,
          fontFamily: 'Inter',
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),

      dividerTheme: const DividerThemeData(
        color: Color(0xFF3d3d3d),
        thickness: 1,
        space: 0,
      ),

      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return AppColors.rauschRed;
          return Colors.white;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return AppColors.rauschRed.withOpacity(0.5);
          return const Color(0xFF5a5a5a);
        }),
      ),

      chipTheme: const ChipThemeData(
        backgroundColor: Color(0xFF333333),
        selectedColor: Color(0xFF4a0d1a),
        labelStyle: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: Color(0xFFe8e8e8),
          fontFamily: 'Inter',
        ),
        shape: StadiumBorder(),
        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      ),

      textTheme: const TextTheme(
        displayLarge: TextStyle(fontSize: 48, fontWeight: FontWeight.w700, color: Color(0xFFe8e8e8), fontFamily: 'Inter'),
        displayMedium: TextStyle(fontSize: 36, fontWeight: FontWeight.w700, color: Color(0xFFe8e8e8), fontFamily: 'Inter'),
        headlineLarge: TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: Color(0xFFe8e8e8), fontFamily: 'Inter'),
        headlineMedium: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: Color(0xFFe8e8e8), fontFamily: 'Inter'),
        headlineSmall: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: Color(0xFFe8e8e8), fontFamily: 'Inter'),
        titleLarge: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: Color(0xFFe8e8e8), fontFamily: 'Inter'),
        titleMedium: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Color(0xFFe8e8e8), fontFamily: 'Inter'),
        titleSmall: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFFe8e8e8), fontFamily: 'Inter'),
        bodyLarge: TextStyle(fontSize: 16, fontWeight: FontWeight.w400, color: Color(0xFFe8e8e8), fontFamily: 'Inter'),
        bodyMedium: TextStyle(fontSize: 14, fontWeight: FontWeight.w400, color: Color(0xFFe8e8e8), fontFamily: 'Inter'),
        bodySmall: TextStyle(fontSize: 12, fontWeight: FontWeight.w400, color: Color(0xFFb0b0b0), fontFamily: 'Inter'),
        labelLarge: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: Color(0xFFe8e8e8), fontFamily: 'Inter'),
        labelSmall: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: Color(0xFFb0b0b0), fontFamily: 'Inter'),
      ),
    );
  }

  // ==================== Kinetic Vault 主题 ====================

  static ThemeData premiumLedger() {
    final baseTextTheme = TextTheme(
      displayLarge: GoogleFonts.manrope(
        fontSize: 48,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.02,
        color: AppColors.kineticDeepSlate,
      ),
      displayMedium: GoogleFonts.manrope(
        fontSize: 36,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.02,
        color: AppColors.kineticDeepSlate,
      ),
      displaySmall: GoogleFonts.manrope(
        fontSize: 32,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.02,
        color: AppColors.kineticDeepSlate,
      ),
      headlineLarge: GoogleFonts.manrope(
        fontSize: 28,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.02,
        color: AppColors.kineticDeepSlate,
      ),
      headlineMedium: GoogleFonts.manrope(
        fontSize: 24,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.02,
        color: AppColors.kineticDeepSlate,
      ),
      headlineSmall: GoogleFonts.manrope(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.02,
        color: AppColors.kineticDeepSlate,
      ),
      titleLarge: GoogleFonts.inter(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: AppColors.kineticDeepSlate,
      ),
      titleMedium: GoogleFonts.inter(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: AppColors.kineticDeepSlate,
      ),
      titleSmall: GoogleFonts.inter(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: AppColors.kineticDeepSlate,
      ),
      bodyLarge: GoogleFonts.inter(
        fontSize: 16,
        fontWeight: FontWeight.w400,
        color: AppColors.kineticDeepSlate,
      ),
      bodyMedium: GoogleFonts.inter(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        color: AppColors.kineticDeepSlate,
      ),
      bodySmall: GoogleFonts.inter(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        color: AppColors.kineticDeepSlate.withOpacity(0.6),
      ),
      labelLarge: GoogleFonts.inter(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: AppColors.kineticDeepSlate,
      ),
      labelSmall: GoogleFonts.plusJakartaSans(
        fontSize: 11,
        fontWeight: FontWeight.w500,
        color: AppColors.kineticDeepSlate.withOpacity(0.5),
      ),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: const ColorScheme(
        brightness: Brightness.light,
        primary: AppColors.kineticFinancialSlate,
        onPrimary: Colors.white,
        primaryContainer: AppColors.kineticContainerLow,
        onPrimaryContainer: AppColors.kineticFinancialSlate,
        secondary: AppColors.kineticWarmBlue,
        onSecondary: Colors.white,
        surface: AppColors.kineticScaffoldBg,
        onSurface: AppColors.kineticDeepSlate,
        surfaceContainerLowest: AppColors.kineticCardWhite,
        error: Color(0xFFD32F2F),
        onError: Colors.white,
        outline: Color(0xFFE0E0E0),
      ),
      scaffoldBackgroundColor: AppColors.kineticScaffoldBg,
      cardTheme: CardTheme(
        elevation: 0,
        color: AppColors.kineticCardWhite,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(32),
        ),
        margin: EdgeInsets.zero,
      ),
      navigationBarTheme: const NavigationBarThemeData(
        elevation: 0,
        backgroundColor: AppColors.kineticScaffoldBg,
        surfaceTintColor: Colors.transparent,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.kineticScaffoldBg,
        foregroundColor: AppColors.kineticDeepSlate,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: GoogleFonts.manrope(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: AppColors.kineticDeepSlate,
        ),
      ),
      textTheme: baseTextTheme,
    );
  }
}

/// Ring shadow 装饰器（替代传统 BoxShadow）
BoxDecoration ringDecoration({
  Color backgroundColor = AppColors.cardBackground,
  double radius = 16,
  Color? borderColor,
  double borderWidth = 1,
}) {
  return BoxDecoration(
    color: backgroundColor,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(
      color: borderColor ?? AppColors.ringColor,
      width: borderWidth,
    ),
  );
}

BoxDecoration darkRingDecoration({
  Color backgroundColor = const Color(0xFF1e201e),
  double radius = 16,
}) {
  return BoxDecoration(
    color: backgroundColor,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(
      color: const Color(0xFF2e302e),
      width: 1,
    ),
  );
}
