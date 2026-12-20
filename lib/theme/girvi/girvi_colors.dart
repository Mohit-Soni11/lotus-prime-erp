// =============================================================================
// FILE        : girvi_colors.dart
// MODULE      : Girvi / Pawn
// LAYER       : Theme / Colors
// =============================================================================

import 'package:lotus_erp/theme/lotus_tokens.dart';
import 'package:flutter/material.dart';

import '../../core/girvi/girvi_closure_palette.dart';

class GirviColors {
  GirviColors._();

  // ── BRAND ─────────────────────────────────────────────────────────────────
  static const Color brandGold = LotusColors.gold;
  static const Color brandGoldLight = Color(0x1AD4AF37);
  static const Color brandGoldGlow = Color(0x40D4AF37);
  static const Color brandDeep = Color(0xFF8B6914);
  static const Color goldGradientStart =
      LotusColors.goldLight; // Premium Gradient Start

  // ── STATUS ────────────────────────────────────────────────────────────────
  static const Color success = LotusColors.success;
  static const Color successText = Color(0xFF047857);
  static const Color successBg = Color(0x1A10B981);
  static const Color successBorder = Color(0x3310B981);
  static const Color warning = LotusColors.warning;
  static const Color warningBg = Color(0x1AF59E0B);
  static const Color warningBorder = Color(0x33F59E0B);
  static const Color danger = LotusColors.error;
  static const Color dangerBg = Color(0x1AEF4444);
  static const Color dangerBorder = Color(0x33EF4444);
  static const Color onlineGreen = LotusColors.positive;
  static const Color info = Color(0xFF3B82F6);
  static const Color infoBg = Color(0x1A3B82F6);
  static const Color purple = Color(0xFF9C6FDE);
  static const Color purpleBg = Color(0x1A9C6FDE);

  // ── DARK SHELL (App Bar) ──────────────────────────────────────────────────
  static const Color shellBg = LotusColors.ink;
  static const Color shellPanelBg = LotusColors.panel;
  static const Color shellBorder = LotusColors.outline;
  static const Color shellTextTitle = LotusColors.heading;
  static const Color shellTextMuted = Color(0xFFD1D5DB);

  // ── LIGHT BODY (Main Content) ─────────────────────────────────────────────
  static const Color bodyBg = LotusColors.parchment;
  static const Color cardBg = Color(0xFFFFFFFF);
  static const Color cardBorder = LotusColors.rule;
  static const Color inputBg = LotusColors.heading;
  static const Color inputBgLocked = Color(0xFFF3F4F6);
  static const Color divider = Color(0xFFEEEBE4);

  // ── TYPOGRAPHY ────────────────────────────────────────────────────────────
  static const Color textDark = LotusColors.documentInk;
  static const Color textBody = LotusColors.ink;
  static const Color textMuted = LotusColors.secondaryInk;
  static const Color textHint = LotusColors.secondaryInk;

  // ── MODULE BADGE ─────────────────────────────────────────────────────────
  static const Color moduleBadgeBg = Color(0xFF1A2332);
  static const Color moduleBadgeBorder = Color(0x2AFFFFFF);

  // ── SECTION ACCENT COLORS ────────────────────────────────────────────────
  static const Color accentCustomer = Color(0xFF3B82F6); // Blue
  static const Color accentItem = LotusColors.gold; // Gold
  static const Color accentWeight = LotusColors.goldLight; // Bright gold
  static const Color accentValuation = LotusColors.success; // Green
  static const Color accentLoan = Color(0xFF9C6FDE); // Purple
  static const Color accentInterest = LotusColors.warning; // Amber
  static const Color accentDates = Color(0xFF06B6D4); // Cyan
  static const Color accentKyc = LotusColors.error; // Red
  static const Color accentNotes = LotusColors.outline; // Slate

  // ── STATUS TAGS ──────────────────────────────────────────────────────────
  static const Color statusActive = LotusColors.success;
  static const Color statusActiveBg = Color(0x1A10B981);
  static const Color statusOverdue = LotusColors.error;
  static const Color statusOverdueBg = Color(0x1AEF4444);
  static const Color statusReleased = Color(GirviClosurePalette.released);
  static const Color statusReleasedBg = Color(0x1A047857);
  static const Color statusAuctioned = LotusColors.outline;
  static const Color statusAucBg = Color(0x1A6B7280);

  // ── EFFECTS ──────────────────────────────────────────────────────────────
  static const Color shadowLight = Color(0x0F000000);
  static const Color shadowMedium = Color(0x1A000000);
}
