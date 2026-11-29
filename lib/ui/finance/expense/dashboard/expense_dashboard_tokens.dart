import 'package:flutter/material.dart';

abstract final class ExpenseDashboardTokens {
  static const canvas = Color(0xFFFAF6EF);
  static const surface = Colors.white;
  static const ink = Color(0xFF111827);
  static const muted = Color(0xFF243044);
  static const line = Color(0xFFE9DECE);
  static const gold = Color(0xFFBE8308);
  static const goldSoft = Color(0xFFFFF3D7);
  static const blue = Color(0xFF1746BC);
  static const blueSoft = Color(0xFFE9F0FF);
  static const purple = Color(0xFF7430C2);
  static const purpleSoft = Color(0xFFF1E8FF);
  static const green = Color(0xFF167447);
  static const greenSoft = Color(0xFFE5F5EA);

  static BoxDecoration card({Color color = surface}) => BoxDecoration(
        color: color,
        border: Border.all(color: line),
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0C49300B),
            blurRadius: 18,
            offset: Offset(0, 5),
          ),
        ],
      );

  static TextStyle title(double size) => TextStyle(
        fontSize: size,
        fontWeight: FontWeight.w800,
        color: ink,
      );

  static TextStyle body(double size) => TextStyle(
        fontSize: size,
        fontWeight: FontWeight.w700,
        color: ink,
      );

  static ThemeData lightTheme(ThemeData parent) {
    final inherited = parent.textTheme.apply(bodyColor: ink, displayColor: ink);
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      fontFamily: parent.textTheme.bodyMedium?.fontFamily,
      colorScheme: const ColorScheme.light(
        primary: gold,
        onPrimary: Colors.white,
        surface: surface,
        onSurface: ink,
        onSurfaceVariant: ink,
      ),
      textTheme: inherited.copyWith(
        bodyLarge: inherited.bodyLarge?.copyWith(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: ink,
        ),
        bodyMedium: inherited.bodyMedium?.copyWith(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: ink,
        ),
        bodySmall: inherited.bodySmall?.copyWith(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: ink,
        ),
        labelLarge: inherited.labelLarge?.copyWith(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: ink,
        ),
        labelMedium: inherited.labelMedium?.copyWith(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: ink,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        hintStyle: body(14),
        labelStyle: body(14),
        floatingLabelStyle: body(13),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: ink,
          textStyle: body(14),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: ink,
          textStyle: body(14),
        ),
      ),
    );
  }
}
