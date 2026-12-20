import 'workspace_motion.dart';
import 'package:flutter/material.dart';
import 'lotus_tokens.dart';

abstract final class LotusTheme {
  static ThemeData get workspace => _create(Brightness.dark);
  static ThemeData get document => _create(Brightness.light);

  static ThemeData _create(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final primary = dark ? LotusColors.gold : LotusColors.goldInk;
    final fg = dark ? LotusColors.heading : LotusColors.ink;
    final surface = dark ? LotusColors.ink : Colors.white;
    final line = dark ? LotusColors.outline : LotusColors.rule;
    final muted = dark ? LotusColors.muted : LotusColors.secondaryInk;
    final scheme = ColorScheme.fromSeed(
            seedColor: LotusColors.gold, brightness: brightness)
        .copyWith(
      primary: primary,
      onPrimary: dark ? LotusColors.canvas : Colors.white,
      secondary: dark ? LotusColors.blue : LotusColors.link,
      onSecondary: dark ? LotusColors.canvas : Colors.white,
      surface: surface,
      onSurface: fg,
      onSurfaceVariant: muted,
      surfaceContainer: dark ? LotusColors.panel : LotusColors.parchment,
      surfaceContainerHighest: dark ? LotusColors.raised : LotusColors.rule,
      outline: muted,
      outlineVariant: line,
      error: dark ? LotusColors.critical : LotusColors.error,
    );
    final base = ThemeData(
      useMaterial3: true,
      pageTransitionsTheme: const PageTransitionsTheme(builders: {
        TargetPlatform.windows: WorkspaceMotion(),
        TargetPlatform.linux: WorkspaceMotion(),
        TargetPlatform.macOS: WorkspaceMotion(),
        TargetPlatform.android: ZoomPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.fuchsia: ZoomPageTransitionsBuilder(),
      }),
      colorScheme: scheme,
      fontFamily: 'Segoe UI',
      fontFamilyFallback: const ['Roboto', 'Nirmala UI', 'sans-serif'],
      scaffoldBackgroundColor:
          dark ? LotusColors.canvas : LotusColors.parchment,
      focusColor: primary.withValues(alpha: 0.19),
      hoverColor: primary.withValues(alpha: 0.08),
      splashFactory: InkRipple.splashFactory,
    );
    const shape = RoundedRectangleBorder(borderRadius: LotusLayout.radius);
    const size = Size(48, LotusLayout.control);
    final label = base.textTheme.labelLarge!
        .copyWith(fontWeight: FontWeight.w600, fontSize: 14);
    return base.copyWith(
      textTheme: base.textTheme.copyWith(
        titleLarge: base.textTheme.titleLarge!
            .merge(LotusType.title)
            .copyWith(color: fg),
        titleMedium: base.textTheme.titleMedium!
            .merge(LotusType.section)
            .copyWith(color: fg),
        labelLarge: label.copyWith(color: fg),
      ),
      dividerTheme: DividerThemeData(thickness: 1, space: 1, color: line),
      appBarTheme: AppBarTheme(
          backgroundColor: surface,
          foregroundColor: fg,
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: false),
      filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
              minimumSize: size, shape: shape, textStyle: label)),
      elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
              minimumSize: size, shape: shape, textStyle: label, elevation: 0)),
      outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
              minimumSize: size, shape: shape, textStyle: label)),
      textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(shape: shape, textStyle: label)),
      inputDecorationTheme: InputDecorationTheme(
        border: const OutlineInputBorder(borderRadius: LotusLayout.radius),
        floatingLabelStyle:
            TextStyle(color: primary, fontWeight: FontWeight.w600),
        hintStyle: TextStyle(color: muted, fontSize: 14),
      ),
      dialogTheme: DialogThemeData(
          backgroundColor: surface,
          surfaceTintColor: Colors.transparent,
          shape: const RoundedRectangleBorder(
              borderRadius: LotusLayout.cardRadius)),
      popupMenuTheme: PopupMenuThemeData(
          color: surface,
          surfaceTintColor: Colors.transparent,
          shape: shape.copyWith(side: BorderSide(color: line))),
      tooltipTheme: TooltipThemeData(
          waitDuration: const Duration(milliseconds: 380),
          textStyle: LotusType.caption.copyWith(color: LotusColors.heading),
          decoration: BoxDecoration(
              color: LotusColors.panel,
              borderRadius: LotusLayout.radius,
              border: Border.all(color: LotusColors.outline))),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: primary),
      dataTableTheme: DataTableThemeData(
          headingTextStyle: LotusType.label.copyWith(color: muted),
          dataTextStyle: base.textTheme.bodyMedium
              ?.copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
          dividerThickness: 1),
      textSelectionTheme: TextSelectionThemeData(
          cursorColor: primary,
          selectionColor: primary.withValues(alpha: 0.32),
          selectionHandleColor: primary),
    );
  }
}
