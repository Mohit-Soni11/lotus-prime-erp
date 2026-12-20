// -----------------------------------------------------------------------------
// FILE: customer_list_colors.dart
// MODULE: Customer -> Customer List
// DESCRIPTION: Central color system for the customer directory.
// -----------------------------------------------------------------------------

import 'package:lotus_erp/theme/lotus_tokens.dart';
import 'package:flutter/material.dart';

class CustomerListColors {
  CustomerListColors._();

  static const Color shellBg = LotusColors.ink;
  static const Color shellPanelBg = LotusColors.panel;
  static const Color shellBorder = LotusColors.outline;
  static const Color shellTextTitle = LotusColors.heading;
  static const Color shellTextMuted = LotusColors.muted;

  static const Color bodyBg = Color(0xFFF7F3EB);
  static const Color bodyPanelBg = Color(0xFFFFFFFF);
  static const Color bodyPanelMuted = Color(0xFFFBFAF7);
  static const Color bodyBorder = Color(0xFFE8E1D6);
  static const Color bodyTextMain = Color(0xFF111111);
  static const Color bodyTextMuted = Color(0xFF111111);
  static const Color bodyTextSoft = Color(0xFF111111);

  static const Color brandGold = LotusColors.gold;
  static const Color goldGradientStart = Color(0xFFFFD86B);
  static const Color brandGoldLight = Color(0x1FD4AF37);
  static const Color brandGoldBg = Color(0xFFFFF7DF);
  static const Color brandGoldDark = Color(0xFF9A6B00);

  static const Color success = LotusColors.success;
  static const Color successBg = Color(0xFFDDFBF0);
  static const Color successText = Color(0xFF047857);
  static const Color warning = LotusColors.warning;
  static const Color warningBg = Color(0xFFFFF2CC);
  static const Color warningText = Color(0xFF92400E);
  static const Color danger = LotusColors.error;
  static const Color dangerBg = Color(0xFFFFE4E6);
  static const Color dangerText = Color(0xFFB91C1C);
  static const Color info = LotusColors.link;
  static const Color infoBg = Color(0xFFEFF6FF);
  static const Color violet = Color(0xFF7C3AED);
  static const Color violetBg = Color(0xFFF3E8FF);
  static const Color teal = Color(0xFF0F766E);
  static const Color tealBg = Color(0xFFE0F2F1);
  static const Color onlineGreen = LotusColors.positive;

  static const Color vipBadgeBg = Color(0xFFFFF8E1);
  static const Color vipBadgeText = Color(0xFF996B00);
  static const Color vipBadgeBorder = LotusColors.gold;
  static const Color regularBadgeBg = Color(0xFFEFF6FF);
  static const Color regularBadgeText = Color(0xFF1D4ED8);
  static const Color regularBadgeBorder = Color(0xFF93C5FD);

  static const Color searchBg = Color(0xFFFFFFFF);
  static const Color searchBorder = LotusColors.label;
  static const Color searchFocus = LotusColors.gold;

  static const Color chipActive = LotusColors.gold;
  static const Color chipActiveBg = Color(0xFFFFF7DF);
  static const Color chipInactive = LotusColors.ink;
  static const Color chipInactiveBg = Color(0xFFF5F1E8);

  static const Color cardHover = Color(0xFFFFFCF5);
  static const Color shadowLight = Color(0x0F000000);
  static const Color shadowMedium = Color(0x1A000000);
}
