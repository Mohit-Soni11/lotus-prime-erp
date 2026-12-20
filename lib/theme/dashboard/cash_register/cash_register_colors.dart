// =============================================================================
// FILE        : cash_register_colors.dart
// MODULE      : Dashboard / Cash Register
// LAYER       : Theme / Colors
// =============================================================================

import '../dashboard_palette.dart';
import 'package:flutter/material.dart';

class CashRegisterColors {
  static const Color cardBgStart = DashboardPalette.surface;
  static const Color cardBgEnd = DashboardPalette.surface;

  static const Color accentGold = DashboardPalette.gold;
  static const Color accentGoldBright = DashboardPalette.gold;
  static const Gradient goldGradient = LinearGradient(
    colors: [DashboardPalette.gold, DashboardPalette.amber],
  );

  static const Color openingBg = DashboardPalette.inset;
  static const Color openingBorder = DashboardPalette.border;
  static const Color openingText = DashboardPalette.ink;
  static const Color openingIcon = DashboardPalette.gold;

  static const Color receivedAccent = DashboardPalette.teal;
  static const Color receivedBg = Color(0x1810B981);
  static const Color receivedBorder = Color(0x2510B981);
  static const Color receivedText = DashboardPalette.teal;

  static const Color paidAccent = DashboardPalette.coral;
  static const Color paidBg = Color(0x18EF4444);
  static const Color paidBorder = Color(0x25EF4444);
  static const Color paidText = DashboardPalette.coral;

  static const Color footerBg = Color(0xFFF8E6BA);
  static const Color footerText = DashboardPalette.ink;
  static const Color footerShadow = Color(0xFFE6E4D9);

  static const Color reportIconBg = Color(0x14F59E0B);
  static const Color reportIconBorder = Color(0x25F59E0B);
  static const Color reportIconColor = DashboardPalette.gold;

  static const Color textPrimary = DashboardPalette.ink;
  static const Color textSecondary = DashboardPalette.secondary;
  static const Color textMuted = DashboardPalette.secondary;

  static const Color divider = DashboardPalette.border;

  static const Color shimmerBase = DashboardPalette.border;
  static const Color shimmerHighlight = DashboardPalette.surface;
}
