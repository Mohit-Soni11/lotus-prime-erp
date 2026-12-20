// =============================================================================
// FILE        : add_stock_colors.dart
// MODULE      : Stock & Inventory
// LAYER       : Theme / Colors
// DESCRIPTION : Master color palette for the Add Stock module.
//               Follows SalesPosColors pattern exactly.
//               Light body + Dark shell — same as POS.
// =============================================================================

import 'package:lotus_erp/theme/lotus_tokens.dart';
import 'package:flutter/material.dart';

class AddStockColors {
  AddStockColors._();

  // ── BRAND ─────────────────────────────────────────────────────
  static const Color brandGold = LotusColors.gold;
  static const Color brandGoldLight = Color(0x1AD4AF37);
  static const Color brandGoldGlow = Color(0x40D4AF37);
  static const Color goldGradientStart =
      LotusColors.goldLight; // Premium Gradient Start

  // ✅ NEW: Added for PC 2 UI Compatibility (Selected/Highlighted states)
  static const Color brandGoldBg = Color(0xFFFFFDF5);
  static const Color brandGoldBorder = Color(0xFFFDE68A);

  // ── STATUS ────────────────────────────────────────────────────
  static const Color success = LotusColors.success;
  static const Color successBg = Color(0x1A10B981);
  static const Color successBorder = Color(0x3310B981);
  static const Color warning = LotusColors.warning;
  static const Color warningBg = Color(0x1AF59E0B);
  static const Color danger = LotusColors.error;
  static const Color dangerBg = Color(0x1AEF4444);
  static const Color onlineGreen = LotusColors.positive;

  // ── DARK SHELL (App Bar) ──────────────────────────────────────
  static const Color shellBg = LotusColors.ink;
  static const Color shellPanelBg = LotusColors.panel;
  static const Color shellBorder = LotusColors.outline;
  static const Color shellTextTitle = LotusColors.heading;
  static const Color shellTextMuted = LotusColors.muted;

  // ── LIGHT BODY (Main Content) ─────────────────────────────────
  static const Color bodyBg = LotusColors.parchment; // Warm cream — same as POS
  static const Color cardBg = Color(0xFFFFFFFF); // White cards
  static const Color cardBorder = LotusColors.rule; // Subtle warm border
  static const Color cardHoverBg = Color(0xFFF6F3EC); // Hover tint
  static const Color inputBg = LotusColors.heading; // Input background
  static const Color inputBgLocked = Color(0xFFF3F4F6); // Disabled input

  // ── TYPOGRAPHY ────────────────────────────────────────────────
  static const Color textDark = LotusColors.documentInk; // Headings
  static const Color textBody = LotusColors.ink; // Body text
  static const Color textMuted = LotusColors.secondaryInk; // Secondary
  static const Color textHint = LotusColors.secondaryInk; // Placeholders
  static const Color textBlack = Color(0xFF000000);

  // ── MODULE BADGE ─────────────────────────────────────────────
  // Stock & Inventory badge in header (right side)
  static const Color moduleBadgeBg = Color(0xFF1A2332);
  static const Color moduleBadgeBorder = Color(0x2AFFFFFF);
  static const Color moduleBadgeText = LotusColors.gold;

  // ── SECTION ACCENT COLORS (each section has its own) ─────────
  static const Color accentBasicInfo = LotusColors.gold; // Gold
  static const Color accentMetal = LotusColors.goldLight; // Bright Gold
  static const Color accentStone = Color(0xFF00BCD4); // Cyan / Diamond
  static const Color accentPricing = LotusColors.success; // Green / Money
  static const Color accentCompliance = LotusColors.warning; // Amber / Legal
  static const Color accentInventory = Color(0xFF9C6FDE); // Purple / Warehouse

  // ── EFFECTS ──────────────────────────────────────────────────
  static const Color shadowLight = Color(0x0F000000);
  static const Color shadowMedium = Color(0x1A000000);
  static const Color borderLight = LotusColors.label;
  static const Color divider = Color(0xFFEEEBE4);
}
