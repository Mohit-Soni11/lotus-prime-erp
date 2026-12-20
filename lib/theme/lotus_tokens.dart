import 'package:flutter/material.dart';

/// Shared by the dark workspace and the light document and ledger surfaces.
abstract final class LotusColors {
  static const documentInk = Color(0xFF0B1220);
  static const canvas = Color(0xFF0C1524);
  static const ink = Color(0xFF121F31);
  static const panel = Color(0xFF1B2B40);
  static const raised = Color(0xFF253851);
  static const outline = Color(0xFF35475E);
  static const heading = Color(0xFFF6F8FC);
  static const label = Color(0xFFDEE6F0);
  static const muted = Color(0xFFAEBED1);
  static const gold = Color(0xFFEBC16F);
  static const goldLight = Color(0xFFFFDA90);
  static const goldInk = Color(0xFF815509);
  static const positive = Color(0xFF55DEB0);
  static const success = Color(0xFF10986D);
  static const warning = Color(0xFFF5AD39);
  static const critical = Color(0xFFFF9898);
  static const error = Color(0xFFD94552);
  static const blue = Color(0xFF8BBFFF);
  static const link = Color(0xFF225BBE);
  static const paper = Color(0xFFFFFCF7);
  static const parchment = Color(0xFFF8F6F1);
  static const rule = Color(0xFFE3DFD6);
  static const secondaryInk = Color(0xFF59697E);
}

abstract final class LotusLayout {
  static const control = 44.0;
  static const header = 68.0;
  static const rail = 72.0;
  static const sidebar = 248.0;
  static const drawerBreakpoint = 900.0;
  static const narrow = 600.0;
  static const contentMax = 1680.0;
  static const radius = BorderRadius.all(Radius.circular(12));
  static const cardRadius = BorderRadius.all(Radius.circular(16));
  static double inset(double width) => width < narrow
      ? 12
      : width < 1000
          ? 18
          : 24;
  static double gap(double width) => width < narrow ? 12 : 16;
  static Duration transition(BuildContext context, {int milliseconds = 170}) =>
      MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : Duration(milliseconds: milliseconds);
}

abstract final class LotusType {
  static const title = TextStyle(
      color: LotusColors.heading,
      fontSize: 21,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.45);
  static const section = TextStyle(
      color: LotusColors.heading, fontSize: 16, fontWeight: FontWeight.w700);
  static const label = TextStyle(
      color: LotusColors.label, fontSize: 13, fontWeight: FontWeight.w600);
  static const caption =
      TextStyle(color: LotusColors.muted, fontSize: 12, height: 1.35);
  static const amount = TextStyle(
      color: LotusColors.heading,
      fontSize: 25,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.4,
      fontFeatures: [FontFeature.tabularFigures()]);
}
