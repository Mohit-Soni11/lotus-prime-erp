import 'package:flutter/material.dart';
import '../lotus_tokens.dart';

/// Light surfaces inside the dashboard. Navigation keeps the workspace theme.
abstract final class DashboardPalette {
  static const background = Color(0xFFF7F3E9);
  static const surface = Color(0xFFFEFDF9);
  static const inset = Color(0xFFFFFAF0);
  static const border = Color(0xFFBD9757);
  static const ink = Color(0xFF101010);
  static const secondary = ink;
  static const gold = Color(0xFF88530B);
  static const blue = Color(0xFF2E5C98);
  static const teal = Color(0xFF086955);
  static const coral = Color(0xFFA33F2A);
  static const amber = Color(0xFF96500C);
  static const section =
      TextStyle(color: ink, fontSize: 17, fontWeight: FontWeight.w800);
  static const caption = TextStyle(
      color: ink, fontSize: 13, height: 1.24, fontWeight: FontWeight.w700);
  static const body = TextStyle(
      color: ink, fontSize: 14, height: 1.25, fontWeight: FontWeight.w700);
  static const panel = BoxDecoration(
    color: surface,
    borderRadius: LotusLayout.cardRadius,
    border: Border.fromBorderSide(BorderSide(color: border, width: 1.4)),
    boxShadow: [
      BoxShadow(color: Color(0x12734709), blurRadius: 10, offset: Offset(0, 3))
    ],
  );
}

enum MetricTone {
  honey(Color(0xFFFFE6AB), DashboardPalette.gold),
  sky(Color(0xFFCFE3FF), DashboardPalette.blue),
  mint(Color(0xFFBCEBDD), DashboardPalette.teal),
  peach(Color(0xFFFFD3BF), DashboardPalette.coral);

  const MetricTone(this.tint, this.ink);
  final Color tint;
  final Color ink;
}
