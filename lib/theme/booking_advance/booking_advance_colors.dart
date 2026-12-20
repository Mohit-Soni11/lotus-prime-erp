// =============================================================================
// FILE        : booking_advance_colors.dart
// LAYER       : Theme / Colors
//               Shell = Dark Navy | Body = Cream/White (F9F6F0)
// =============================================================================

import 'package:lotus_erp/theme/lotus_tokens.dart';
import 'package:flutter/material.dart';

class BookingAdvanceColors {
  BookingAdvanceColors._();

  static const Color brandGold = LotusColors.gold;
  static const Color brandGoldLight = Color(0x1AD4AF37);
  static const Color goldGradientStart = LotusColors.goldLight;
  static const Color goldGradientEnd = LotusColors.gold;
  static const Color goldHoverDark = Color(0xFFB8860B);

  static const Color shellBg = LotusColors.ink;
  static const Color shellPanelBg = LotusColors.panel;
  static const Color shellBorder = LotusColors.outline;
  static const Color shellTextTitle = LotusColors.heading;
  static const Color shellTextMuted = LotusColors.muted;

  static const Color bodyBg = LotusColors.parchment;
  static const Color bodyPanelBg = Color(0xFFFFFFFF);
  static const Color bodyBorder = LotusColors.rule;
  static const Color bodyTextMain = Color(0xFF1E293B);
  static const Color bodyTextMuted = Color(0xFF475569);
  static const Color formInputBg = Color(0xFFFAFAFA);
  static const Color cardHoverBg = Color(0xFFF6F3EC);
  static const Color textDark = LotusColors.documentInk;

  static const Color success = LotusColors.success;
  static const Color successBg = Color(0xFFD1FAE5);
  static const Color warning = LotusColors.warning;
  static const Color danger = LotusColors.error;
  static const Color onlineIndicator = LotusColors.positive;
  static const Color onlineGreen = LotusColors.positive;

  static const Color openRateColor = LotusColors.success; // Green
  static const Color lockedRateColor = Color(0xFF6366F1); // Indigo

  static const Color metalGold = LotusColors.gold;
  static const Color metalSilver = Color(0xFF94A3B8);
  static const Color metalPlatinum = Color(0xFF607D8B);
  static const Color metalDiamond = Color(0xFF00BCD4);

  static const Color cashColor = LotusColors.success;
  static const Color upiColor = Color(0xFF00BCD4);
  static const Color cardColor = Color(0xFF6366F1);

  static const Color customerCardBg = Color(0xFFFFFFFF); // same as bodyPanelBg
  static const Color billingRightPanelBg =
      Color(0xFFFFFFFF); // same as bodyPanelBg

  static const Color shadowLight = Color(0x0F000000);
  static const Color shadowDark = Color(0x1A000000);
}
