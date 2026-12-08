import 'package:flutter/material.dart';

import 'design_tokens.dart';

/// Semantic finance colors tuned for Stokko's Warm Alabaster Paper (Light)
/// and Warm Obsidian Ink (Dark) editorial palette (WCAG 2.2 AA verified).
abstract final class StokkoColors {
  static const Color positiveLight = Color(0xFF0E6F52);
  static const Color positiveDark = Color(0xFF4ADEA7);
  static const Color negativeLight = Color(0xFFB83227);
  static const Color negativeDark = Color(0xFFF87171);
  static const Color warningLight = Color(0xFFB45309);
  static const Color warningDark = Color(0xFFFBBF24);

  /// Warm editorial surface & hairline tokens (anti-AI-slop Scandinavian craft).
  static const Color paperCardLight = Color(0xFFFFFEFA);
  static const Color paperSubtleLight = Color(0xFFEDE9DF);
  static const Color hairlineLight = Color(0xFFE2DDD1);
  static const Color inkPrimaryLight = Color(0xFF141817);

  static const Color obsidianCardDark = Color(0xFF191D1B);
  static const Color obsidianSubtleDark = Color(0xFF222825);
  static const Color hairlineDark = Color(0xFF2C3330);
  static const Color inkPrimaryDark = Color(0xFFF4F1EA);

  static Color positive(Brightness b) =>
      b == Brightness.dark ? positiveDark : positiveLight;

  static Color negative(Brightness b) =>
      b == Brightness.dark ? negativeDark : negativeLight;

  static Color warning(Brightness b) =>
      b == Brightness.dark ? warningDark : warningLight;

  static Color cardSurface(Brightness b) =>
      b == Brightness.dark ? obsidianCardDark : paperCardLight;

  static Color subtleTrack(Brightness b) =>
      b == Brightness.dark ? obsidianSubtleDark : paperSubtleLight;

  static Color hairline(Brightness b) =>
      b == Brightness.dark ? hairlineDark : hairlineLight;

  static Color ink(Brightness b) =>
      b == Brightness.dark ? inkPrimaryDark : inkPrimaryLight;
}

/// Editorial Nordic Material 3 theme enforcing app_factory.yaml's 6-step
/// typography scale {12, 14, 16, 20, 24, 32}, tabular figures, and >= 48 dp touch targets.
abstract final class StokkoTheme {
  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static const List<FontFeature> _tabular = <FontFeature>[
    FontFeature.tabularFigures(),
  ];

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final scheme = ColorScheme.fromSeed(
      seedColor: AppDesignTokens.primary,
      secondary: AppDesignTokens.accent,
      brightness: brightness,
      surface:
          isDark ? AppDesignTokens.surfaceDark : AppDesignTokens.surfaceLight,
    );

    const textTheme = TextTheme(
      displaySmall: TextStyle(
        fontSize: 32,
        fontWeight: FontWeight.w800,
        height: 1.08,
        letterSpacing: -0.9,
        fontFeatures: _tabular,
      ),
      headlineSmall: TextStyle(
        fontSize: 24,
        fontWeight: FontWeight.w700,
        height: 1.15,
        letterSpacing: -0.5,
        fontFeatures: _tabular,
      ),
      titleLarge: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        height: 1.22,
        letterSpacing: -0.3,
        fontFeatures: _tabular,
      ),
      titleMedium: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        height: 1.28,
        letterSpacing: -0.1,
        fontFeatures: _tabular,
      ),
      bodyLarge: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w400,
        height: 1.4,
        fontFeatures: _tabular,
      ),
      bodyMedium: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 1.4,
        fontFeatures: _tabular,
      ),
      bodySmall: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        height: 1.35,
        fontFeatures: _tabular,
      ),
      labelLarge: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        height: 1.2,
        fontFeatures: _tabular,
      ),
      labelMedium: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        height: 1.2,
        fontFeatures: _tabular,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      textTheme: textTheme,
      dividerColor: StokkoColors.hairline(brightness),
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          color: StokkoColors.ink(brightness),
          fontFamily: 'Roboto',
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: StokkoColors.cardSurface(brightness),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: StokkoColors.hairline(brightness)),
        ),
        margin: EdgeInsets.zero,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: StokkoColors.cardSurface(brightness),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: StokkoColors.hairline(brightness)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: StokkoColors.hairline(brightness)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.primary, width: 1.6),
        ),
        contentPadding: const EdgeInsetsDirectional.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: StokkoColors.cardSurface(brightness),
        selectedColor: isDark
            ? const Color(0xFF1A4B44)
            : const Color(0xFFD4EFEA),
        disabledColor: StokkoColors.subtleTrack(brightness),
        checkmarkColor: isDark
            ? const Color(0xFF6EE7C8)
            : const Color(0xFF0A5C55),
        labelStyle: textTheme.labelLarge?.copyWith(
          fontFamily: 'Roboto',
          color: StokkoColors.ink(brightness),
        ),
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: 12,
          vertical: 8,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        side: BorderSide(color: StokkoColors.hairline(brightness)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 48),
          backgroundColor: StokkoColors.ink(brightness),
          foregroundColor:
              isDark ? StokkoColors.inkPrimaryLight : Colors.white,
          disabledBackgroundColor: StokkoColors.subtleTrack(brightness),
          disabledForegroundColor: scheme.onSurfaceVariant,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 48),
          backgroundColor: StokkoColors.cardSurface(brightness),
          foregroundColor: StokkoColors.ink(brightness),
          side: BorderSide(color: StokkoColors.hairline(brightness)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: scheme.primary,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 70,
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: StokkoColors.subtleTrack(brightness),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      ),
    );
  }
}
