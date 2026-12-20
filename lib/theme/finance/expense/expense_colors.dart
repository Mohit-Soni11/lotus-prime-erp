// =============================================================================
// FILE        : expense_colors.dart
// MODULE      : Expense Entry
// LAYER       : Theme
// DESCRIPTION : Master color palette for the Expense Entry module.
//               Dark navy AppBar + Cream body — matches existing design system.
//               Module accent: Deep Orange — distinct from Cash Book (green/red),
//               Purchase (sky blue), and Sales POS (gold).
// =============================================================================

import 'package:lotus_erp/theme/lotus_tokens.dart';
import 'package:flutter/material.dart';

class ExpenseColors {
  ExpenseColors._();

  // ── Brand Gold (shared across all modules) ────────────────────────────────
  static const Color brandGold = LotusColors.gold;
  static const Color brandGoldLight = Color(0x1AD4AF37);
  static const Color brandGoldGlow = Color(0x33D4AF37);

  // ── Module Accent: Deep Orange ────────────────────────────────────────────
  static const Color moduleAccent = Color(0xFFF97316); // Orange-500
  static const Color moduleAccentLight = Color(0x1AF97316); // Orange bg tint
  static const Color moduleAccentMid = Color(0xFFEA580C); // Orange-600
  static const Color moduleAccentDark = Color(0xFFC2410C); // Orange-700
  static const Color moduleAccentBg = Color(0xFFFFF7ED); // Orange-50

  // ── Dark Shell (AppBar) — same as all modules ─────────────────────────────
  static const Color shellBg = LotusColors.ink; // gray-900
  static const Color shellPanel = LotusColors.panel; // gray-800
  static const Color shellBorder = LotusColors.outline; // gray-700
  static const Color shellTitle = LotusColors.heading; // gray-50
  static const Color shellMuted = LotusColors.muted; // gray-400

  // ── Light Body (Cream) ────────────────────────────────────────────────────
  static const Color bodyBg = LotusColors.parchment; // Cream
  static const Color bodyPanel = Color(0xFFFFFFFF); // White card
  static const Color bodyBorder = LotusColors.rule;

  // ── Cards & Surfaces ─────────────────────────────────────────────────────
  static const Color cardBg = Color(0xFFFFFFFF);
  static const Color cardBorderLight = Color(0xFFEEE9E0);
  static const Color cardHoverBg = Color(0xFFFFF7ED);
  static const Color summaryChipBg = Color(0xFFF5F0E8);

  // ── Search & Input ────────────────────────────────────────────────────────
  static const Color searchBg = Color(0xFFF5F0E8);
  static const Color searchBorder = LotusColors.rule;
  static const Color formInputBg = Color(0xFFFAFAFA);

  // ── Semantic ─────────────────────────────────────────────────────────────
  static const Color success = LotusColors.success;
  static const Color warning = LotusColors.warning;
  static const Color danger = LotusColors.error;

  // ── Text ─────────────────────────────────────────────────────────────────
  static const Color textPrimary = LotusColors.documentInk;
  static const Color textSecondary = LotusColors.ink;
  static const Color textMuted = LotusColors.secondaryInk;
  static const Color textDark = LotusColors.documentInk;

  // ── Void / Cancelled ─────────────────────────────────────────────────────
  static const Color voidedBg = Color(0xFFFEF2F2);
  static const Color voidedText = LotusColors.muted;

  // ── Amount badge (large total in left panel) ──────────────────────────────
  static const Color amountBadgeBg = Color(0xFFFFF7ED);
  static const Color amountBadgeText = Color(0xFFC2410C);

  // ── Divider ───────────────────────────────────────────────────────────────
  static const Color divider = Color(0xFFEEEAE2);

  // ── Shadow ───────────────────────────────────────────────────────────────
  static const Color shadowLight = Color(0x0F000000);
  static const Color shadowDark = Color(0x1A000000);
}
