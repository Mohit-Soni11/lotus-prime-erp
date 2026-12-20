// -----------------------------------------------------------------------------
// FILE: add_customer_colors.dart
// MODULE: Customer → Add New Customer
// DESCRIPTION: Centralized color palette. Matches Customer List + POS theme.
// -----------------------------------------------------------------------------

import 'package:lotus_erp/theme/lotus_tokens.dart';
import 'package:flutter/material.dart';

class AddCustomerColors {
  AddCustomerColors._();

  // ── SHELL (App Bar - Dark like POS & Customer List) ──────────────────────
  static const Color shellBg = LotusColors.ink;
  static const Color shellPanelBg = LotusColors.panel;
  static const Color shellBorder = LotusColors.outline;
  static const Color shellTextTitle = LotusColors.heading;
  static const Color shellTextMuted = LotusColors.muted;

  // ── BODY (Cream - same as POS & Customer List) ───────────────────────────
  static const Color bodyBg = LotusColors.parchment;
  static const Color bodyPanelBg = Color(0xFFFFFFFF);
  static const Color bodyBorder = Color(0xFFE8E3DA);
  static const Color bodyTextMain = Color(0xFF1E293B);
  static const Color bodyTextMuted = LotusColors.secondaryInk;

  // ── BRAND ────────────────────────────────────────────────────────────────
  static const Color brandGold = LotusColors.gold;
  static const Color goldGradientStart =
      LotusColors.goldLight; // <-- Added this color for the premium gradient
  static const Color brandGoldLight = Color(0x1AD4AF37);
  static const Color brandGoldBg = Color(0xFFFAF6EC);
  static const Color brandGoldBorder = Color(0x33D4AF37);

  // ── FORM FIELDS ──────────────────────────────────────────────────────────
  static const Color inputBg = Color(0xFFFAFAFA);
  static const Color inputBgFocus = Color(0xFFFFFFFF);
  static const Color inputBorder = LotusColors.label;
  static const Color inputBorderFocus = LotusColors.gold;
  static const Color inputLabel = LotusColors.outline;
  static const Color inputHint = LotusColors.muted;
  static const Color inputText = LotusColors.ink;

  // ── CUSTOMER TYPE TOGGLE ─────────────────────────────────────────────────
  static const Color regularActiveBg = Color(0xFFEFF6FF);
  static const Color regularActiveText = Color(0xFF1D4ED8);
  static const Color regularActiveBorder = Color(0xFF93C5FD);
  static const Color vipActiveBg = Color(0xFFFFF8E1);
  static const Color vipActiveText = Color(0xFF996B00);
  static const Color vipActiveBorder = LotusColors.gold;
  static const Color inactiveToggleBg = Color(0xFFF3F4F6);
  static const Color inactiveToggleText = Color(0xFF6B7280);

  // ── STATUS ───────────────────────────────────────────────────────────────
  static const Color success = LotusColors.success;
  static const Color successBg = Color(0xFFD1FAE5);
  static const Color error = LotusColors.error;
  static const Color errorBg = Color(0xFFFEE2E2);
  static const Color errorLight = Color(0x1AEF4444);
  static const Color onlineGreen = LotusColors.positive;

  // ── REQUIRED STAR ────────────────────────────────────────────────────────
  static const Color requiredStar = LotusColors.error;

  // ── SAVE BUTTON ──────────────────────────────────────────────────────────
  static const Color saveBtnBg = LotusColors.gold;
  static const Color saveBtnText = Color(0xFF000000);
  static const Color saveBtnDisabled = Color(0xFFE5E0D0);

  // ── SHADOWS ──────────────────────────────────────────────────────────────
  static const Color shadowLight = Color(0x0F000000);
  static const Color shadowMedium = Color(0x1A000000);
}
