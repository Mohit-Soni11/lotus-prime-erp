import 'package:flutter/material.dart';

import 'tax_gst_dashboard_panel.dart';

class TaxGstDialogTheme extends StatelessWidget {
  const TaxGstDialogTheme({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Theme(
        data: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(
            seedColor: TaxGstDashboardPalette.gold,
            brightness: Brightness.light,
            primary: TaxGstDashboardPalette.gold,
            onPrimary: TaxGstDashboardPalette.ink,
          ),
          dialogTheme: const DialogThemeData(
            backgroundColor: Colors.white,
            titleTextStyle: TextStyle(
              color: TaxGstDashboardPalette.ink,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
            contentTextStyle: TextStyle(color: TaxGstDashboardPalette.ink),
          ),
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: TaxGstDashboardPalette.inputSurface,
            labelStyle: const TextStyle(color: TaxGstDashboardPalette.ink),
            floatingLabelStyle:
                const TextStyle(color: TaxGstDashboardPalette.ink),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          ),
          textButtonTheme: TextButtonThemeData(
            style: TextButton.styleFrom(
                foregroundColor: TaxGstDashboardPalette.ink),
          ),
          filledButtonTheme: FilledButtonThemeData(
            style: FilledButton.styleFrom(
              backgroundColor: TaxGstDashboardPalette.gold,
              foregroundColor: TaxGstDashboardPalette.ink,
            ),
          ),
        ),
        child: child,
      );
}
