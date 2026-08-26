import 'package:flutter/material.dart';

/// YoPAP design tokens — the single source of truth for colours,
/// typography and shape. All screens and widgets must use these
/// constants; no ad-hoc colours or sizes.
abstract final class YoPAPColors {
  // Backgrounds
  static const Color background = Color(0xFF0B0B0F);
  static const Color surface = Color(0xFF13131A);
  static const Color surfaceElevated = Color(0xFF1C1C26);
  static const Color card = Color(0xFF16161F);

  // Gold accent
  static const Color gold = Color(0xFFD4A843);
  static const Color goldLight = Color(0xFFE8C06A);
  static const Color goldDark = Color(0xFFAA8630);

  // Text
  static const Color textPrimary = Colors.white;
  static const Color textSecondary = Color(0xFFB0B0B8);
  static const Color textMuted = Color(0xFF6B6B7A);

  // Status
  static const Color success = Color(0xFF4CAF50);
  static const Color warning = Color(0xFFFFC107);
  static const Color error = Color(0xFFE53935);

  // Borders
  static const Color border = Color(0xFF2A2A38);
  static const Color borderGold = Color(0xFFD4A843);
}

abstract final class YoPAPTextStyles {
  static const TextStyle displayLarge = TextStyle(
    fontFamily: 'sans-serif',
    color: YoPAPColors.textPrimary,
    fontSize: 36,
    fontWeight: FontWeight.w300,
    letterSpacing: 6,
  );

  static const TextStyle displayMedium = TextStyle(
    fontFamily: 'sans-serif',
    color: YoPAPColors.textPrimary,
    fontSize: 28,
    fontWeight: FontWeight.w300,
    letterSpacing: 4,
  );

  static const TextStyle headlineLarge = TextStyle(
    color: YoPAPColors.textPrimary,
    fontSize: 24,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.5,
  );

  static const TextStyle headlineMedium = TextStyle(
    color: YoPAPColors.textPrimary,
    fontSize: 20,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.3,
  );

  static const TextStyle titleMedium = TextStyle(
    color: YoPAPColors.textPrimary,
    fontSize: 16,
    fontWeight: FontWeight.w500,
  );

  static const TextStyle bodyLarge = TextStyle(
    color: YoPAPColors.textSecondary,
    fontSize: 15,
    fontWeight: FontWeight.w400,
    height: 1.6,
  );

  static const TextStyle bodyMedium = TextStyle(
    color: YoPAPColors.textSecondary,
    fontSize: 13,
    fontWeight: FontWeight.w400,
    height: 1.5,
  );

  static const TextStyle labelGold = TextStyle(
    color: YoPAPColors.gold,
    fontSize: 14,
    fontWeight: FontWeight.w600,
    letterSpacing: 1.5,
  );

  static const TextStyle caption = TextStyle(
    color: YoPAPColors.textMuted,
    fontSize: 12,
    fontWeight: FontWeight.w400,
  );
}

/// Returns the [ThemeData] used by [MaterialApp].
ThemeData buildYoPAPTheme() {
  return ThemeData(
    useMaterial3: true,
    colorScheme: const ColorScheme.dark(
      surface: YoPAPColors.background,
      primary: YoPAPColors.gold,
      onPrimary: Colors.black,
      secondary: YoPAPColors.goldLight,
      onSecondary: Colors.black,
    ),
    scaffoldBackgroundColor: YoPAPColors.background,
    appBarTheme: const AppBarTheme(
      backgroundColor: YoPAPColors.background,
      foregroundColor: YoPAPColors.textPrimary,
      elevation: 0,
      centerTitle: true,
    ),
    iconTheme: const IconThemeData(color: YoPAPColors.textPrimary),
    dividerColor: YoPAPColors.border,
  );
}
