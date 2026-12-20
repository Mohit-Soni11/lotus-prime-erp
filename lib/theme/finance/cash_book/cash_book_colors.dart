// =============================================================================
// FILE        : cash_book_colors.dart
// MODULE      : Accounts / Cash Book
// LAYER       : Theme
// DESCRIPTION : Master color palette. Dark AppBar + Cream body — identical
//               design language as Purchase Entry and Sales POS.
// =============================================================================

import 'package:lotus_erp/theme/lotus_tokens.dart';
import 'package:flutter/material.dart';

class CashBookColors {
  CashBookColors._();

  // ── Brand ─────────────────────────────────────────────────────────────────
  static const Color brandGold = LotusColors.gold;
  static const Color brandGoldLight = Color(0x1AD4AF37);
  static const Color brandGoldGlow = Color(0x33D4AF37);

  // ── Dark Shell (AppBar) ───────────────────────────────────────────────────
  static const Color shellBg = LotusColors.ink;
  static const Color shellPanel = LotusColors.panel;
  static const Color shellBorder = LotusColors.outline;
  static const Color shellTitle = LotusColors.heading;
  static const Color shellMuted = LotusColors.muted;

  // ── Light Body (Cream) ────────────────────────────────────────────────────
  static const Color bodyBg = LotusColors.parchment; // Cream
  static const Color bodyPanel = Color(0xFFFFFFFF); // White card
  static const Color bodyBorder = LotusColors.rule;

  // ── Income (Green) ────────────────────────────────────────────────────────
  static const Color incomeAccent = LotusColors.success;
  static const Color incomeBg = Color(0xFFECFDF5);
  static const Color incomeBorder = Color(0xFFD1FAE5);
  static const Color incomeText = Color(0xFF065F46);
  static const Color incomeChip = Color(0xFF059669);

  // ── Expense (Red) ─────────────────────────────────────────────────────────
  static const Color expenseAccent = LotusColors.error;
  static const Color expenseBg = Color(0xFFFEF2F2);
  static const Color expenseBorder = Color(0xFFFEE2E2);
  static const Color expenseText = Color(0xFF991B1B);
  static const Color expenseChip = Color(0xFFDC2626);

  // ── Net Balance ───────────────────────────────────────────────────────────
  static const Color netPositiveBg = Color(0xFFECFDF5);
  static const Color netPositiveText = Color(0xFF065F46);
  static const Color netNegativeBg = Color(0xFFFEF2F2);
  static const Color netNegativeText = Color(0xFF991B1B);

  // ── Card UI ───────────────────────────────────────────────────────────────
  static const Color cardBg = Color(0xFFFFFFFF);
  static const Color cardShadow = Color(0x0F000000);
  static const Color cardBorderLight = Color(0xFFEEE9E0);

  // ── Summary Panel ─────────────────────────────────────────────────────────
  static const Color summaryPanelBg = Color(0xFFFFFFFF);
  static const Color summaryChipBg = Color(0xFFF5F0E8);

  // ── Search & Filter Bar ───────────────────────────────────────────────────
  static const Color searchBg = Color(0xFFF5F0E8);
  static const Color searchBorder = LotusColors.rule;
  static const Color searchIcon = LotusColors.muted;

  // ── Text ──────────────────────────────────────────────────────────────────
  static const Color textPrimary = LotusColors.documentInk;
  static const Color textSecondary = LotusColors.ink;
  static const Color textMuted = LotusColors.secondaryInk;
  static const Color textDark = LotusColors.documentInk;

  // ── Auto-generated badge ──────────────────────────────────────────────────
  static const Color autoBadgeBg = Color(0xFFF0F9FF);
  static const Color autoBadgeText = Color(0xFF0369A1);

  // ── Divider ───────────────────────────────────────────────────────────────
  static const Color divider = Color(0xFFEEEAE2);

  // ── Semantic ─────────────────────────────────────────────────────────────
  static const Color success = LotusColors.success;
  static const Color warning = LotusColors.warning;
  static const Color danger = LotusColors.error;
}
