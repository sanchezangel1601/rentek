import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Tokens tomados de DESIGN.md ("Industrial High-Contrast").
class AppColors {
  static const navy = Color(0xFF131B2E);
  static const amber = Color(0xFFFEA619);
  static const amberDark = Color(0xFF855300);
  static const bg = Color(0xFFF7F9FB);
  static const text = Color(0xFF191C1E);
  static const muted = Color(0xFF45464D);
  static const outline = Color(0xFFC6C6CD);
  static const green = Color(0xFF009668);
  static const error = Color(0xFFBA1A1A);
}

TextStyle heading(double size, {Color color = AppColors.text}) =>
    GoogleFonts.plusJakartaSans(
        fontSize: size, fontWeight: FontWeight.w700, color: color, height: 1.2);

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.navy,
      primary: AppColors.navy,
      secondary: AppColors.amber,
      error: AppColors.error,
      surface: AppColors.bg,
    ),
    scaffoldBackgroundColor: AppColors.bg,
  );
  return base.copyWith(
    textTheme: GoogleFonts.interTextTheme(base.textTheme)
        .apply(bodyColor: AppColors.text, displayColor: AppColors.text),
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: AppColors.text,
      elevation: 0,
      titleTextStyle: heading(18),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.amber,
        foregroundColor: AppColors.navy,
        textStyle: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 15),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.outline)),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.outline)),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.navy, width: 2)),
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: AppColors.amber,
    ),
  );
}
