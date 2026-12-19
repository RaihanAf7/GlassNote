import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  AppColors._();
  static const lightBg = Color(0xFFF4F5F9);
  static const darkBg = Color(0xFF0E1015);
  static const accents = [
    Color(0xFF4F6BED),
    Color(0xFFE0558A),
    Color(0xFF12A37A),
    Color(0xFFE8890C),
    Color(0xFF7C5CE0),
  ];
}

ThemeData buildTheme(Brightness brightness, Color accent) {
  final dark = brightness == Brightness.dark;
  final scheme = ColorScheme.fromSeed(
    seedColor: accent,
    brightness: brightness,
  ).copyWith(primary: accent, surface: dark ? AppColors.darkBg : AppColors.lightBg);

  final base = ThemeData(brightness: brightness, colorScheme: scheme, useMaterial3: true);
  final textColor = dark ? const Color(0xFFECEEF4) : const Color(0xFF14161C);
  final font = GoogleFonts.plusJakartaSans().fontFamily;
  final text = base.textTheme.apply(
    fontFamily: font,
    bodyColor: textColor,
    displayColor: textColor,
  );

  return base.copyWith(
    scaffoldBackgroundColor: Colors.transparent,
    textTheme: text,
    splashFactory: NoSplash.splashFactory,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: accent,
        foregroundColor: Colors.white,
        minimumSize: const Size(48, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: text.labelLarge?.copyWith(fontWeight: FontWeight.w700),
      ),
    ),
  );
}
