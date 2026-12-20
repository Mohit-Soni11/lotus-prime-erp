// =============================================================================
// FILE        : purchase_entry_colors.dart
// MODULE      : Purchase Entry
// LAYER       : Theme
// DESCRIPTION : Master color palette for Purchase Entry module.
//               Matches the existing gold/cream design language.
// =============================================================================

import 'package:lotus_erp/theme/lotus_tokens.dart';
import 'package:flutter/material.dart';

class PurchaseEntryColors {
  PurchaseEntryColors._();

  // ── Brand ────────────────────────────────────────────────────────────────
  static const Color brandGold = LotusColors.gold;
  static const Color brandGoldLight = Color(0x1AD4AF37);
  static const Color goldGradStart = LotusColors.goldLight;
  static const Color goldHoverDark = Color(0xFFB8860B);

  // ── Metal accent colors ──────────────────────────────────────────────────
  static const Color metalGold = LotusColors.gold;
  static const Color metalSilver = LotusColors.secondaryInk;
  static const Color metalPlatinum = Color(0xFF607D8B);
  static const Color metalDiamond = Color(0xFF00BCD4);

  // ── Semantic ─────────────────────────────────────────────────────────────
  static const Color success = LotusColors.success;
  static const Color onlineGreen =
      LotusColors.positive; // <-- Bright neon green added
  static const Color warning = LotusColors.warning;
  static const Color danger = LotusColors.error;

  // ── Purchase accent (teal-blue — visually distinct from Sales orange) ───
  static const Color purchaseAccent = Color(0xFF0EA5E9); // Sky blue
  static const Color purchaseAccentLight = Color(0x1A0EA5E9);
  static const Color purchaseAccentMid = Color(0xFF0284C7);

  // ── Dark Shell (AppBar) ──────────────────────────────────────────────────
  static const Color shellBg = LotusColors.ink;
  static const Color shellPanel = LotusColors.panel;
  static const Color shellBorder = LotusColors.outline;
  static const Color shellTitle = LotusColors.heading;
  static const Color shellMuted = LotusColors.muted;

  // ── Badge ────────────────────────────────────────────────────────────────
  static const Color badgeBg = Color(0xFF1A1D24);
  static const Color badgeBorder = Color(0x1AFFFFFF);

  // ── Light body (cream/white — same as Sales POS) ─────────────────────────
  static const Color bodyBg = LotusColors.parchment; // cream
  static const Color bodyPanel = Color(0xFFFFFFFF); // white card
  static const Color bodyBorder = LotusColors.rule;
  static const Color formInputBg = Color(0xFFFAFAFA);
  static const Color cardHoverBg = Color(0xFFF6F3EC);

  // ── Text ─────────────────────────────────────────────────────────────────
  static const Color textMain = LotusColors.documentInk;
  static const Color textMuted = LotusColors.secondaryInk;
  static const Color textDark = LotusColors.documentInk;

  // ── Shadows ──────────────────────────────────────────────────────────────
  static const Color shadowLight = Color(0x0F000000);
  static const Color shadowDark = Color(0x1A000000);
}
