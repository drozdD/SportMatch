import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Violet + green palette. Documented in CLAUDE.md ("Design system"); widgets must use
/// Theme.of(context).colorScheme (tertiary = green accent / success), never raw hex.
class AppTheme {
  static const _light = ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFF7C3AED),
    onPrimary: Color(0xFFFFFFFF),
    secondary: Color(0xFFA78BFA),
    onSecondary: Color(0xFF1E1B4B),
    secondaryContainer: Color(0xFFEDE9FE),
    onSecondaryContainer: Color(0xFF4C1D95),
    tertiary: Color(0xFF16A34A), // white-on-green is only ~3.3:1: use for icons/fills with dark text
    onTertiary: Color(0xFF000000),
    error: Color(0xFFDC2626),
    onError: Color(0xFFFFFFFF),
    surface: Color(0xFFFAF5FF), // app background
    onSurface: Color(0xFF4C1D95),
    onSurfaceVariant: Color(0xFF475569),
    surfaceContainerLowest: Color(0xFFFFFFFF), // cards
    surfaceContainerHighest: Color(0xFFEDE9FE), // filled inputs
    outline: Color(0xFFA78BFA),
    outlineVariant: Color(0xFFDDD6FE),
  );

  static const _dark = ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFFA78BFA),
    onPrimary: Color(0xFF1E1B4B),
    secondary: Color(0xFF5B21B6),
    onSecondary: Color(0xFFF5F3FF),
    secondaryContainer: Color(0xFF3B2A66),
    onSecondaryContainer: Color(0xFFF5F3FF),
    tertiary: Color(0xFF4ADE80),
    onTertiary: Color(0xFF052E16),
    error: Color(0xFFF87171),
    onError: Color(0xFF450A0A),
    surface: Color(0xFF140B26),
    onSurface: Color(0xFFF5F3FF),
    onSurfaceVariant: Color(0xFFCBD5E1),
    surfaceContainerLowest: Color(0xFF1F1236),
    surfaceContainerHighest: Color(0xFF2A1B4A),
    outline: Color(0xFF7C6BB0),
    outlineVariant: Color(0xFF3B2A66),
  );

  static ThemeData _build(ColorScheme c) {
    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: c.outlineVariant),
    );
    // Barlow for body text, Barlow Condensed for display/headline/title (sports look).
    final base = ThemeData(useMaterial3: true, colorScheme: c).textTheme.apply(
          bodyColor: c.onSurface,
          displayColor: c.onSurface,
        );
    final body = GoogleFonts.barlowTextTheme(base);
    TextStyle? condensed(TextStyle? s) =>
        s == null ? null : GoogleFonts.barlowCondensed(textStyle: s, fontWeight: FontWeight.w700);
    final textTheme = body.copyWith(
      displayLarge: condensed(body.displayLarge),
      displayMedium: condensed(body.displayMedium),
      displaySmall: condensed(body.displaySmall),
      headlineLarge: condensed(body.headlineLarge),
      headlineMedium: condensed(body.headlineMedium),
      headlineSmall: condensed(body.headlineSmall),
      titleLarge: condensed(body.titleLarge),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: c,
      textTheme: textTheme,
      scaffoldBackgroundColor: c.surface,
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.surfaceContainerHighest,
        border: inputBorder,
        enabledBorder: inputBorder,
        focusedBorder: inputBorder.copyWith(borderSide: BorderSide(color: c.primary, width: 2)),
        errorBorder: inputBorder.copyWith(borderSide: BorderSide(color: c.error)),
        focusedErrorBorder: inputBorder.copyWith(borderSide: BorderSide(color: c.error, width: 2)),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: c.primary,
          foregroundColor: c.onPrimary,
          minimumSize: const Size.fromHeight(48),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: c.primary,
          minimumSize: const Size.fromHeight(48),
          side: BorderSide(color: c.outline),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: c.primary, minimumSize: const Size(48, 48)),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: c.secondaryContainer,
        selectedColor: c.primary,
        labelStyle: TextStyle(color: c.onSecondaryContainer),
        secondaryLabelStyle: TextStyle(color: c.onPrimary),
        side: BorderSide.none,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      cardTheme: CardThemeData(
        color: c.surfaceContainerLowest,
        elevation: 1,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: c.primary,
        foregroundColor: c.onPrimary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: c.onSurface,
        contentTextStyle: TextStyle(color: c.surface),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  static final ThemeData lightTheme = _build(_light);
  static final ThemeData darkTheme = _build(_dark);
}
