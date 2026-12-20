import 'package:lotus_erp/theme/lotus_tokens.dart';
import 'package:flutter/material.dart';

class TopBarColors {
  // --- Backgrounds ---
  static const Color background = LotusColors.ink; // Deep Navy
  static const Color searchBg =
      LotusColors.panel; // Dark Slate (Better than white for Dark Theme)
  static const Color sidebarLabelBg = LotusColors.canvas;

  // --- Text Colors ---
  static const Color textPrimary = LotusColors.heading; // Pure White
  static const Color textSecondary = LotusColors.muted; // Muted Grey
  static const Color textBlack = Color(0xFF000000);
  static const Color systemText = Color(0xFF6EE7B7); // Soft Green for Status

  // --- UI Elements ---
  static const Color divider = LotusColors.outline;
  static const Color searchShadow = Color(0x40000000); // 25% Black

  // --- Profile Section ---
  static const Color profileBg = LotusColors.panel;
  static const Color profileBorder = LotusColors.outline;

  // --- Status & Accents ---
  static const Color accentGold = LotusColors.gold; // Royal Gold
  static const Color notificationRed = LotusColors.error; // Tailwind Red
  static const Color systemOnline = LotusColors.success; // Emerald Green
}
