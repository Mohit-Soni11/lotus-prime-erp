// =============================================================================
// FILE        : lib/theme/settings/metal_costing/metal_costing_colors.dart
// MODULE      : Metal Costing Analysis
// LAYER       : Theme / Colors
// DESCRIPTION : Master color palette — mirrors BillingSetupColors exactly.
//               Dark shell AppBar + warm cream body. Amber/Gold accent family.
// =============================================================================

import 'package:lotus_erp/theme/lotus_tokens.dart';
import 'package:flutter/material.dart';

class MetalCostingColors {
  MetalCostingColors._();

  // ── BRAND ─────────────────────────────────────────────────────────────────
  static const Color brandGold = LotusColors.gold;
  static const Color brandGoldLight = Color(0x1AD4AF37);
  static const Color brandGoldGlow = Color(0x40D4AF37);

  // ── STATUS ────────────────────────────────────────────────────────────────
  static const Color success = LotusColors.success;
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

  // ── DARK SHELL (AppBar) ───────────────────────────────────────────────────
  static const Color shellBg = LotusColors.ink;
  static const Color shellPanelBg = LotusColors.panel;
  static const Color shellBorder = LotusColors.outline;
  static const Color shellTextTitle = LotusColors.heading;
  static const Color shellTextMuted = LotusColors.muted;

  // ── LIGHT BODY ────────────────────────────────────────────────────────────
  static const Color bodyBg = LotusColors.parchment;
  static const Color cardBg = Color(0xFFFFFFFF);
  static const Color cardBorder = LotusColors.rule;
  static const Color inputBg = LotusColors.heading;
  static const Color divider = Color(0xFFEEEBE4);
  static const Color transparent = Colors.transparent;

  // ── TYPOGRAPHY ────────────────────────────────────────────────────────────
  static const Color textDark = LotusColors.documentInk;
  static const Color textBody = LotusColors.ink;
  static const Color textMuted = LotusColors.secondaryInk;
  static const Color textHint = LotusColors.secondaryInk;

  // ── MODULE BADGE ─────────────────────────────────────────────────────────
  static const Color moduleBadgeBg = Color(0xFF1A2332);
  static const Color moduleBadgeBorder = Color(0x2AFFFFFF);

  // ── SHADOW ────────────────────────────────────────────────────────────────
  static const Color shadowLight = Color(0x0F000000);
  static const Color shadowSubtle = Color(0x0A000000);
  static const Color goldAccent = LotusColors.gold;
  static const Color borderLight = LotusColors.label;

  // ══ 🥇 GOLD — Amber ═══════════════════════════════════════════════════════
  static const Color goldBrand = Color(0xFFD97706);
  static const Color goldBrandLight = Color(0x1AD97706);
  static const Color goldBrandBorder = Color(0x33D97706);
  static const Color goldCard = Color(0xFFFAEDDA);

  // ══ 🥈 SILVER — Steel Blue ════════════════════════════════════════════════
  static const Color silverBrand = LotusColors.secondaryInk;
  static const Color silverBrandLight = Color(0x1A64748B);
  static const Color silverBrandBorder = Color(0x3364748B);
  static const Color silverCard = Color(0xFFEDF2F7);

  // ══ 💎 PLATINUM — Violet ══════════════════════════════════════════════════
  static const Color platinumBrand = Color(0xFF7C3AED);
  static const Color platinumBrandLight = Color(0x1A7C3AED);
  static const Color platinumBrandBorder = Color(0x337C3AED);
  static const Color platinumCard = Color(0xFFF3EFFE);

  // ══ 💠 DIAMOND — Teal ═════════════════════════════════════════════════════
  static const Color diamondBrand = Color(0xFF0891B2);
  static const Color diamondBrandLight = Color(0x1A0891B2);
  static const Color diamondBrandBorder = Color(0x330891B2);
  static const Color diamondCard = Color(0xFFE0F7FA);

  // ── PROFIT / LOSS ─────────────────────────────────────────────────────────
  static const Color profitGreen = LotusColors.success;
  static const Color profitGreenBg = Color(0xFFE1F5EE);
  static const Color profitGreenBorder = Color(0xFF5DCAA5);
  static const Color lossRed = LotusColors.error;
  static const Color lossRedBg = Color(0xFFFCEBEB);
  static const Color lossRedBorder = Color(0xFFF09595);
  static const Color warnAmberBg = Color(0xFFFFF8E1);
  static const Color warnAmberBorder = Color(0xFFEF9F27);
  static const Color warnAmberText = Color(0xFF633806);
}
