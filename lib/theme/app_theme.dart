import 'package:flutter/material.dart';
import '../i18n/app_strings.dart';

class RadixColors {
  // Light — Pure Crisp White
  static const lightCanvas = Color(0xFFFFFFFF);
  static const lightWell = Color(0xFFF8FAFC);
  static const lightInk = Color(0xFF0F172A);
  static const lightMuted = Color(0xFF475569);
  static const lightBorder = Color(0xFFE2E8F0);
  static const lightAccent = Color(0xFF0F766E);
  static const lightAccentWash = Color(0xFFF0FDFA);
  static const lightMsb = Color(0xFF1D4ED8);
  static const lightMsbWash = Color(0xFFEFF6FF);
  static const lightLsb = Color(0xFFB45309);
  static const lightLsbWash = Color(0xFFFFFBEB);
  static const lightDanger = Color(0xFFB91C1C);
  static const lightDangerWash = Color(0xFFFEF2F2);

  // Dark — Clean Slate
  static const darkCanvas = Color(0xFF0F1419);
  static const darkSurface = Color(0xFF161D24);
  static const darkWell = Color(0xFF1E2730);
  static const darkInk = Color(0xFFF1F5F9);
  static const darkMuted = Color(0xFF94A3B8);
  static const darkBorder = Color(0xFF2A3642);
  static const darkAccent = Color(0xFF2DD4BF);
  static const darkAccentWash = Color(0xFF112A2A);
  static const darkMsb = Color(0xFF60A5FA);
  static const darkMsbWash = Color(0xFF15253D);
  static const darkLsb = Color(0xFFFBBF24);
  static const darkLsbWash = Color(0xFF2B210E);
}

class AppTheme {
  static ThemeData build({required bool isDark, required AppLang lang}) {
    final fontFamily = lang == AppLang.bn ? 'SutonnyOMJ' : null;
    final brightness = isDark ? Brightness.dark : Brightness.light;
    final accent = isDark ? RadixColors.darkAccent : RadixColors.lightAccent;
    final canvas = isDark ? RadixColors.darkCanvas : RadixColors.lightCanvas;
    final surface = isDark ? RadixColors.darkSurface : RadixColors.lightCanvas;
    final ink = isDark ? RadixColors.darkInk : RadixColors.lightInk;
    final border = isDark ? RadixColors.darkBorder : RadixColors.lightBorder;

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: fontFamily,
      scaffoldBackgroundColor: canvas,
      colorScheme: ColorScheme(
        brightness: brightness,
        primary: accent,
        onPrimary: isDark ? const Color(0xFF0B1315) : Colors.white,
        secondary: accent,
        onSecondary: isDark ? const Color(0xFF0B1315) : Colors.white,
        error: isDark ? const Color(0xFFF87171) : RadixColors.lightDanger,
        onError: Colors.white,
        surface: surface,
        onSurface: ink,
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: border),
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: canvas,
        foregroundColor: ink,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
    );
  }
}
