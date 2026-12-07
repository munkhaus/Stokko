import 'package:flutter/material.dart';

import 'design_tokens.dart';

/// Semantic finance colors meeting WCAG 2.2 AA contrast in Light & Dark modes.
abstract final class StokkoColors {
  static const Color positiveLight = Color(0xFF0E7A52);
  static const Color positiveDark = Color(0xFF34D399);
  static const Color negativeLight = Color(0xFFC81E1E);
  static const Color negativeDark = Color(0xFFF87171);
  static const Color warningLight = Color(0xFFB45309);
  static const Color warningDark = Color(0xFFFBBF24);

  static Color positive(Brightness b) =>
      b == Brightness.dark ? positiveDark : positiveLight;

  static Color negative(Brightness b) =>
      b == Brightness.dark ? negativeDark : negativeLight;

  static Color warning(Brightness b) =>
      b == Brightness.dark ? warningDark : warningLight;
}

/// Canonical Material 3 theme enforcing app_factory.yaml's 6-step typography scale:
/// {12, 14, 16, 20, 24, 32} and >= 44 dp touch targets.
abstract final class StokkoTheme {
  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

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
      displaySmall: TextStyle(fontSize: 32, fontWeight: FontWeight.w700, height: 1.15),
      headlineSmall: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, height: 1.2),
      titleLarge: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, height: 1.25),
      titleMedium: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, height: 1.3),
      bodyLarge: TextStyle(fontSize: 16, fontWeight: FontWeight.w400, height: 1.4),
      bodyMedium: TextStyle(fontSize: 14, fontWeight: FontWeight.w400, height: 1.4),
      bodySmall: TextStyle(fontSize: 12, fontWeight: FontWeight.w400, height: 1.35),
      labelLarge: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, height: 1.2),
      labelMedium: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, height: 1.2),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      textTheme: textTheme,
      cardTheme: CardThemeData(
        elevation: 0,
        color: isDark
            ? const Color(0xFF132026)
            : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
            color: scheme.outlineVariant.withValues(alpha: 0.45),
          ),
        ),
        margin: EdgeInsets.zero,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark
            ? const Color(0xFF132026)
            : Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        contentPadding: const EdgeInsetsDirectional.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
      ),
      chipTheme: ChipThemeData(
        padding: const EdgeInsetsDirectional.symmetric(horizontal: 10, vertical: 8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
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
        height: 72,
        backgroundColor: isDark ? const Color(0xFF0E181D) : Colors.white,
        indicatorColor: scheme.primaryContainer,
      ),
    );
  }
}
