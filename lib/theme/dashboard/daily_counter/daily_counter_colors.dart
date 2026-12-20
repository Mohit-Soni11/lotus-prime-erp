// =============================================================================
// FILE        : daily_counter_colors.dart
// MODULE      : Dashboard / Daily Counter Activity
// LAYER       : Theme / Colors
// =============================================================================

import '../dashboard_palette.dart';
import 'package:flutter/material.dart';

class DailyCounterColors {
  static const Color cardBgStart = DashboardPalette.surface;
  static const Color cardBgEnd = DashboardPalette.surface;

  static const Color accentGold = DashboardPalette.gold;
  static const Color accentGoldDark = DashboardPalette.gold;
  static const Gradient goldGradient = LinearGradient(
    colors: [DashboardPalette.gold, DashboardPalette.amber],
  );

  static const Color groupBg = DashboardPalette.inset;
  static const Color groupBorder = DashboardPalette.border;

  static const Color soldAccent = DashboardPalette.teal;
  static const Color soldBg = Color(0x1810B981); // 10% opacity
  static const Color soldIconBg = Color(0xFFD3E9DE);

  static const Color boughtAccent = DashboardPalette.coral;
  static const Color boughtBg = Color(0x18EF4444);
  static const Color boughtIconBg = Color(0xFFF5DAD2);

  static const Color dueAccent = DashboardPalette.blue;
  static const Color dueBg = Color(0x183B82F6);
  static const Color dueIconBg = Color(0xFFD4E2F4);

  static const Color girviAccent = DashboardPalette.amber;
  static const Color girviBg = Color(0x18F97316);
  static const Color girviIconBg = Color(0xFFF5E0BD);

  static const Color textPrimary = DashboardPalette.ink;
  static const Color textMuted = DashboardPalette.secondary;
  static const Color textSubtle = DashboardPalette.secondary;

  static const Color metalLabel = DashboardPalette.secondary;
  static const Color metalValue = DashboardPalette.ink;
  static const Color metalDivider = Color(0xFF99A5AE);

  static const Color amountBoxBg = DashboardPalette.surface;

  static const Color shimmerBase = DashboardPalette.border;
  static const Color shimmerHighlight = DashboardPalette.surface;
}
