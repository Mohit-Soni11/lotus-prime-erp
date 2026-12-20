// =============================================================================
// FILE : lib/theme/settings/settings_dashboard/settings_colors.dart
// THEME: Dark Premium — matches Dashboard, Sidebar, Shell
// =============================================================================

import 'package:lotus_erp/theme/lotus_tokens.dart';
import 'package:flutter/material.dart';

class SettingsColors {
  // ── Page Background ──
  static const Color pageBackground = LotusColors.canvas; // Deep Dark Navy

  // ── Cards ──
  static const Color cardBg = LotusColors.panel; // Dark Slate
  static const Color cardBgEnd = LotusColors.ink; // Darker Navy
  static const Color cardHoverBg = Color(0xFF2D3748); // Lighter on hover
  static const Color cardBorder = LotusColors.outline; // Subtle border
  static const Color cardHoverBorder = LotusColors.gold; // Gold on hover

  // ── Card Gradient ──
  static const Gradient cardGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [cardBg, cardBgEnd],
  );

  // ── Gold Brand Accents ──
  static const Color accentGold = LotusColors.gold; // Classic Jewellery Gold
  static const Color accentGoldLight = Color(0x1AD4AF37); // Pale gold tint
  static const Color accentGoldGlow = Color(0x25D4AF37); // Gold glow/shadow

  // ── Text ──
  static const Color textHeading = LotusColors.heading; // Near white
  static const Color textTitle = LotusColors.label; // Soft white
  static const Color textSubtitle = Color(0xFF6B7280); // Muted grey
  static const Color textMuted = Color(0xFF4B5563); // Dimmer muted

  // ── Divider ──
  static const Color divider = LotusColors.panel;

  // ── System Status ──
  static const Color onlineGreen = Color(0xFF16A34A);
  static const Color onlineGlow = Color(0x3016A34A);
}
