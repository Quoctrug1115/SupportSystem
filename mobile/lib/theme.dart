/// Colors and text sizes, the same as in the web app.
library;

import 'package:flutter/material.dart';

import 'api/models.dart';

abstract final class AppColors {
  static const ink = Color(0xFF14284B);
  static const soft = Color(0xFF56657F);
  static const line = Color(0xFFD8E1EE);
  static const page = Color(0xFFF1F5FB);
  static const field = Color(0xFFF6F9FD);
  static const brand = Color(0xFF2A5BCA);
  static const brandTint = Color(0xFFE6EEFC);

  // Results. Always shown together with a word or an icon, never as color alone.
  static const high = Color(0xFFB3312A);
  static const highTint = Color(0xFFFDE9E7);
  static const low = Color(0xFF17694A);
  static const lowTint = Color(0xFFE1F4EA);
  static const unsure = Color(0xFF855000);
  static const unsureTint = Color(0xFFFDF0D3);
  static const none = Color(0xFF4A5972);
  static const noneTint = Color(0xFFE8EDF5);

  // Charts. Checked for color blindness and contrast on white.
  static const normal = Color(0xFF2A5BCA);
  static const spam = Color(0xFFE8702A);
  static const spamTint = Color(0xFFFBD8C3);
}

extension LevelLook on Level {
  Color get color => const {Level.high: AppColors.high, Level.uncertain: AppColors.unsure, Level.low: AppColors.low, Level.insufficient: AppColors.none}[this]!;
  Color get tint => const {Level.high: AppColors.highTint, Level.uncertain: AppColors.unsureTint, Level.low: AppColors.lowTint, Level.insufficient: AppColors.noneTint}[this]!;
  IconData get icon => const {Level.high: Icons.highlight_off, Level.uncertain: Icons.help_outline, Level.low: Icons.check_circle_outline, Level.insufficient: Icons.remove_circle_outline}[this]!;
}

ThemeData appTheme() {
  const text = TextTheme(
    headlineSmall: TextStyle(fontSize: 24, height: 1.25, fontWeight: FontWeight.w700, letterSpacing: -0.3),
    titleLarge: TextStyle(fontSize: 20, height: 1.3, fontWeight: FontWeight.w700, letterSpacing: 0),
    titleMedium: TextStyle(fontSize: 17, height: 1.35, fontWeight: FontWeight.w600, letterSpacing: 0),
    titleSmall: TextStyle(fontSize: 15, height: 1.4, fontWeight: FontWeight.w600, letterSpacing: 0),
    bodyLarge: TextStyle(fontSize: 16, height: 1.5, letterSpacing: 0),
    bodyMedium: TextStyle(fontSize: 15, height: 1.45, letterSpacing: 0),
    bodySmall: TextStyle(fontSize: 13, height: 1.4, letterSpacing: 0, color: AppColors.soft),
    labelLarge: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, letterSpacing: 0),
  );
  const shape = RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(10)));
  const border = OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(10)), borderSide: BorderSide(color: AppColors.line));
  const button = Size(64, 48);
  return ThemeData(
    fontFamily: 'BeVietnamPro',
    colorScheme: ColorScheme.fromSeed(seedColor: AppColors.brand, primary: AppColors.brand, onSurface: AppColors.ink, surface: Colors.white, error: AppColors.high, outlineVariant: AppColors.line),
    scaffoldBackgroundColor: AppColors.page,
    textTheme: text.apply(bodyColor: AppColors.ink, displayColor: AppColors.ink).copyWith(bodySmall: text.bodySmall),
    appBarTheme: const AppBarTheme(backgroundColor: Colors.white, foregroundColor: AppColors.ink, scrolledUnderElevation: 0, shape: Border(bottom: BorderSide(color: AppColors.line))),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: AppColors.brandTint,
      height: 68,
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return TextStyle(fontSize: 12.5, fontWeight: selected ? FontWeight.w600 : FontWeight.w500, color: selected ? AppColors.brand : AppColors.soft);
      }),
      iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(color: states.contains(WidgetState.selected) ? AppColors.brand : AppColors.soft)),
    ),
    filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(shape: shape, minimumSize: button, textStyle: text.labelLarge?.copyWith(fontFamily: 'BeVietnamPro'))),
    outlinedButtonTheme: OutlinedButtonThemeData(style: OutlinedButton.styleFrom(shape: shape, minimumSize: button, side: const BorderSide(color: AppColors.line), backgroundColor: Colors.white, textStyle: text.labelLarge?.copyWith(fontFamily: 'BeVietnamPro'))),
    textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(shape: shape, textStyle: text.labelLarge?.copyWith(fontFamily: 'BeVietnamPro'))),
    inputDecorationTheme: const InputDecorationTheme(filled: true, fillColor: AppColors.field, border: border, enabledBorder: border, hintStyle: TextStyle(color: AppColors.soft), contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 12)),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating, backgroundColor: AppColors.ink),
    dividerTheme: const DividerThemeData(color: AppColors.line, space: 1),
  );
}
