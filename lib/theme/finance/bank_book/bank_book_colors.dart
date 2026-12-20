// =============================================================================
// FILE        : bank_book_colors.dart
// MODULE      : Finance & Ledgers / Bank Book
// LAYER       : Theme
// DESCRIPTION : Master color palette. Dark AppBar + Cream body — identical
//               design language as Cash Book, Purchase Entry and Sales POS.
// =============================================================================

import 'package:lotus_erp/theme/lotus_tokens.dart';
import 'package:flutter/material.dart';

class BankBookColors {
  BankBookColors._();

  // ── Brand ──────────────────────────────────────────────────────────────────
  static const Color brandGold = LotusColors.gold;
  static const Color brandGoldLight = Color(0x1AD4AF37);
  static const Color brandGoldGlow = Color(0x33D4AF37);

  // ── Dark Shell (AppBar) ────────────────────────────────────────────────────
  static const Color shellBg = LotusColors.ink;
  static const Color shellPanel = LotusColors.panel;
  static const Color shellBorder = LotusColors.outline;
  static const Color shellTitle = LotusColors.heading;
  static const Color shellMuted = LotusColors.muted;

  // ── Light Body (Cream) ─────────────────────────────────────────────────────
  static const Color bodyBg = LotusColors.parchment;
  static const Color bodyPanel = Color(0xFFFFFFFF);
  static const Color bodyBorder = LotusColors.rule;

  // ── Credit (Green) ─────────────────────────────────────────────────────────
  static const Color creditAccent = LotusColors.success;
  static const Color creditBg = Color(0xFFECFDF5);
  static const Color creditBorder = Color(0xFFD1FAE5);
  static const Color creditText = Color(0xFF065F46);
  static const Color creditChip = Color(0xFF059669);

  // ── Debit (Red) ────────────────────────────────────────────────────────────
  static const Color debitAccent = LotusColors.error;
  static const Color debitBg = Color(0xFFFEF2F2);
  static const Color debitBorder = Color(0xFFFEE2E2);
  static const Color debitText = Color(0xFF991B1B);
  static const Color debitChip = Color(0xFFDC2626);

  // ── Cheque (Amber) ─────────────────────────────────────────────────────────
  static const Color chequeAccent = LotusColors.warning;
  static const Color chequeBg = Color(0xFFFFFBEB);
  static const Color chequeBorder = Color(0xFFFEF3C7);
  static const Color chequeText = Color(0xFF92400E);

  // ── Cheque Status Colors ───────────────────────────────────────────────────
  static const Color statusIssuedBg = Color(0xFFFFFBEB);
  static const Color statusIssuedText = Color(0xFF92400E);
  static const Color statusClearedBg = Color(0xFFECFDF5);
  static const Color statusClearedText = Color(0xFF065F46);
  static const Color statusBouncedBg = Color(0xFFFEF2F2);
  static const Color statusBouncedText = Color(0xFF991B1B);

  // ── Net Balance ────────────────────────────────────────────────────────────
  static const Color netPositiveBg = Color(0xFFECFDF5);
  static const Color netPositiveText = Color(0xFF065F46);
  static const Color netNegativeBg = Color(0xFFFEF2F2);
  static const Color netNegativeText = Color(0xFF991B1B);

  // ── Card UI ────────────────────────────────────────────────────────────────
  static const Color cardBg = Color(0xFFFFFFFF);
  static const Color cardShadow = Color(0x0F000000);
  static const Color cardBorderLight = Color(0xFFEEE9E0);

  // ── Account Card ───────────────────────────────────────────────────────────
  static const Color accountCardBg = LotusColors.panel;
  static const Color accountCardSelected = LotusColors.ink;
  static const Color accountCardBorder = LotusColors.outline;

  // ── Toggle ─────────────────────────────────────────────────────────────────
  static const Color toggleActiveBg = LotusColors.gold;
  static const Color toggleActiveText = LotusColors.ink;
  static const Color toggleInactiveBg = Color(0xFFE8E3D8);
  static const Color toggleInactiveText = Color(0xFF6B7280);

  // ── Search ─────────────────────────────────────────────────────────────────
  static const Color searchBg = Color(0xFFF5F0E8);
  static const Color searchBorder = LotusColors.rule;
  static const Color searchIcon = LotusColors.muted;

  // ── Text ───────────────────────────────────────────────────────────────────
  static const Color textPrimary = LotusColors.documentInk;
  static const Color textSecondary = LotusColors.ink;
  static const Color textMuted = LotusColors.secondaryInk;
  static const Color textDark = LotusColors.documentInk;

  // ── Reconciled Badge ───────────────────────────────────────────────────────
  static const Color reconciledBg = Color(0xFFECFDF5);
  static const Color reconciledText = Color(0xFF059669);
  static const Color pendingBg = Color(0xFFFFFBEB);
  static const Color pendingText = Color(0xFFD97706);

  // ── Auto-generated ─────────────────────────────────────────────────────────
  static const Color autoBadgeBg = Color(0xFFF0F9FF);
  static const Color autoBadgeText = Color(0xFF0369A1);

  // ── Divider ────────────────────────────────────────────────────────────────
  static const Color divider = Color(0xFFEEEAE2);

  // ── Semantic ───────────────────────────────────────────────────────────────
  static const Color success = LotusColors.success;
  static const Color warning = LotusColors.warning;
  static const Color danger = LotusColors.error;
  static const Color info = Color(0xFF3B82F6);
}
