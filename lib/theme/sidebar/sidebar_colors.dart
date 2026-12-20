import 'package:lotus_erp/theme/lotus_tokens.dart';
import 'package:flutter/material.dart';

class SidebarColors {
  // 🔥 BASE BACKGROUNDS
  static const Color background = LotusColors.ink; // Deep Navy
  static const Color glassBorder = LotusColors.outline; // Subtle Border

  // 🔥 ACCENTS
  static const Color primary = LotusColors.gold; // Royal Gold
  static const Color textPrimary = LotusColors.heading; // White
  static const Color textSecondary = LotusColors.muted; // Muted Grey

  // 🔥 INTERACTION STATES
  static const Color activeBg =
      LotusColors.panel; // Lighter Slate for Active Items
  static const Color hoverBg = Color(0x0DFFFFFF); // 5% White Transparency
}
