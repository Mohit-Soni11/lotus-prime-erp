import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

// These workspaces have white surfaces even when the ERP shell is dark.
class MeltingTheme {
  static const ink = Color(0xff132b43);
  static const secondary = Color(0xff41556b);
  static const gold = Color(0xfff1c264);
  static const selected = Color(0xfffff3d5);
  static const goldInk = Color(0xff744500);
  static const border = Color(0xffb67b1c);
  static const green = Color(0xff00634f);
  static const error = Color(0xffa22117);
  static const muted = Color(0xffe7edf2);
  static const outline = Color(0xff748598);
  static const surface = Color(0xfff3f7fa);
  static final day = DateFormat('dd MMMM yyyy', 'en_US');
  static final money =
      NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 2);
  static const heading = TextStyle(
      color: ink, fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: 0);
  static const body = TextStyle(
      color: ink, fontSize: 14, height: 1.45, fontWeight: FontWeight.w600);
  static const caption = TextStyle(
      color: secondary,
      fontSize: 13,
      height: 1.35,
      fontWeight: FontWeight.w600);
  static const primaryText = TextStyle(
      fontFamily: 'Segoe UI', fontSize: 14, fontWeight: FontWeight.w800);
  static final shape =
      RoundedRectangleBorder(borderRadius: BorderRadius.circular(9));
  static final primary = FilledButton.styleFrom(
    elevation: 0,
    backgroundColor: gold,
    foregroundColor: ink,
    disabledBackgroundColor: muted,
    disabledForegroundColor: secondary,
    minimumSize: const Size(132, 44),
    shape: shape,
    textStyle: primaryText,
  );
  static final secondaryButton = OutlinedButton.styleFrom(
    backgroundColor: Colors.white,
    foregroundColor: ink,
    disabledForegroundColor: secondary,
    minimumSize: const Size(100, 44),
    side: const BorderSide(color: outline),
    shape: shape,
    textStyle: primaryText,
  );

  static ThemeData light(BuildContext context) {
    final base = ThemeData.light(useMaterial3: true);
    final colors = ColorScheme.fromSeed(
        seedColor: ink,
        primary: ink,
        onPrimary: Colors.white,
        surface: Colors.white,
        onSurface: ink,
        onSurfaceVariant: secondary,
        error: error);
    final text = Theme.of(context)
        .textTheme
        .apply(fontFamily: 'Segoe UI', bodyColor: ink, displayColor: ink);
    return base.copyWith(
      colorScheme: colors,
      textTheme: text,
      iconTheme: const IconThemeData(color: ink),
      dialogTheme: DialogThemeData(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(18))),
      expansionTileTheme: const ExpansionTileThemeData(
          shape: Border(),
          collapsedShape: Border(),
          textColor: ink,
          collapsedTextColor: ink,
          iconColor: ink,
          collapsedIconColor: ink),
      filledButtonTheme: FilledButtonThemeData(style: primary),
      outlinedButtonTheme: OutlinedButtonThemeData(style: secondaryButton),
      textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
              foregroundColor: ink,
              disabledForegroundColor: secondary,
              textStyle: primaryText)),
      checkboxTheme: CheckboxThemeData(
          side: const BorderSide(color: secondary, width: 1.6),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
          checkColor: const WidgetStatePropertyAll(Colors.white),
          fillColor: WidgetStateProperty.resolveWith((states) =>
              states.contains(WidgetState.selected) ? green : Colors.white)),
      textSelectionTheme: const TextSelectionThemeData(
          cursorColor: ink,
          selectionColor: Color(0xffb8dcf6),
          selectionHandleColor: ink),
      inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          labelStyle: body,
          floatingLabelStyle: body,
          helperStyle: caption,
          hintStyle: caption,
          counterStyle: caption,
          errorStyle: caption.copyWith(color: error),
          floatingLabelBehavior: FloatingLabelBehavior.always,
          enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(9),
              borderSide: const BorderSide(color: outline)),
          focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(9),
              borderSide: const BorderSide(color: ink, width: 1.8))),
    );
  }
}

class MeltingFacts extends StatelessWidget {
  const MeltingFacts(this.facts, {super.key, this.highlight = false});
  final Map<String, String> facts;
  final bool highlight;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
            color: highlight ? MeltingTheme.selected : MeltingTheme.surface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
                color: highlight
                    ? const Color(0xffe8c887)
                    : const Color(0xffd2dee8))),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          for (final pair in facts.entries)
            Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                          flex: 4,
                          child: Text(pair.key, style: MeltingTheme.caption)),
                      const SizedBox(width: 12),
                      Expanded(
                          flex: 6,
                          child: Text(pair.value,
                              textAlign: TextAlign.right,
                              style: MeltingTheme.body.copyWith(
                                  fontWeight: FontWeight.w800, height: 1.3))),
                    ])),
        ]),
      );
}
