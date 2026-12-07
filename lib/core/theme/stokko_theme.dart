import 'package:flutter/material.dart';

import 'design_tokens.dart';

/// Semantic finance colors meeting WCAG 2.2 AA contrast in Light & Dark modes.
abstract final class StokkoColors {
  static const Color positiveLight = Color(0xFF0B7A52);
  static const Color positiveDark = Color(0xFF34D399);
  static const Color negativeLight = Color(0xFFC81E1E);
  static const Color negativeDark = Color(0xFFF87171);
  static const Color warningLight = Color(0xFFB45309);
  static const Color warningDark = Color(0xFFFBBF24);

  /// Signature Nordic Emerald Hero Card gradient (inspired by Lunar / Revolut).
  static const List<Color> heroGradientLight = <Color>[
    Color(0xFF0B4F54),
    Color(0xFF0F766E),
    Color(0xFF138D83),
  ];
  static const List<Color> heroGradientDark = <Color>[
    Color(0xFF102A2E),
    Color(0xFF133B3E),
    Color(0xFF164A4B),
  ];

  static Color positive(Brightness b) =>
      b == Brightness.dark ? positiveDark : positiveLight;

  static Color negative(Brightness b) =>
      b == Brightness.dark ? negativeDark : negativeLight;

  static Color warning(Brightness b) =>
      b == Brightness.dark ? warningDark : warningLight;

  static List<Color> heroGradient(Brightness b) =>
      b == Brightness.dark ? heroGradientDark : heroGradientLight;
}

/// Canonical Material 3 theme enforcing app_factory.yaml's 6-step typography scale:
/// {12, 14, 16, 20, 24, 32}, tabular financial numerals, and >= 48 dp touch targets.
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
        height: 1.12,
        letterSpacing: -0.6,
        fontFeatures: _tabular,
      ),
      headlineSmall: TextStyle(
        fontSize: 24,
        fontWeight: FontWeight.w700,
        height: 1.18,
        letterSpacing: -0.3,
        fontFeatures: _tabular,
      ),
      titleLarge: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        height: 1.25,
        letterSpacing: -0.2,
        fontFeatures: _tabular,
      ),
      titleMedium: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        height: 1.3,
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
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          color: scheme.onSurface,
          fontFamily: 'Roboto',
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: isDark ? const Color(0xFF121E24) : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: isDark
                ? const Color(0xFF22353E)
                : scheme.outlineVariant.withValues(alpha: 0.4),
          ),
        ),
        margin: EdgeInsets.zero,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark ? const Color(0xFF121E24) : Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: scheme.outlineVariant.withValues(alpha: 0.6),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: scheme.outlineVariant.withValues(alpha: 0.45),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: scheme.primary, width: 1.8),
        ),
        contentPadding: const EdgeInsetsDirectional.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
      ),
      chipTheme: ChipThemeData(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: 12,
          vertical: 8,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        side: BorderSide(
          color: scheme.outlineVariant.withValues(alpha: 0.45),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 48),
          shape: const StadiumBorder(),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 48),
          shape: const StadiumBorder(),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 74,
        backgroundColor: isDark ? const Color(0xFF0D171C) : Colors.white,
        surfaceTintColor: Colors.transparent,
        indicatorColor: scheme.primaryContainer,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      ),
    );
  }
}
