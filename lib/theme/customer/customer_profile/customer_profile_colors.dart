// -----------------------------------------------------------------------------
// FILE: customer_profile_colors.dart
// MODULE: Customer -> Customer Profile
// -----------------------------------------------------------------------------

import 'package:lotus_erp/theme/lotus_tokens.dart';
import 'package:flutter/material.dart';

class CustomerProfileColors {
  CustomerProfileColors._();

  // Shell
  static const Color shellBg = LotusColors.ink;
  static const Color shellPanelBg = LotusColors.panel;
  static const Color shellBorder = LotusColors.outline;
  static const Color shellTextTitle = LotusColors.heading;
  static const Color shellTextMuted = LotusColors.muted;

  // Body
  static const Color bodyBg = LotusColors.parchment;
  static const Color bodyPanelBg = Color(0xFFFFFFFF);
  static const Color bodyBorder = Color(0xFFE8E3DA);
  static const Color bodyTextMain = Color(0xFF111111);
  static const Color bodyTextMuted = Color(0xFF111111);

  // Brand
  static const Color brandGold = LotusColors.gold;
  static const Color goldGradientStart = LotusColors.goldLight;
  static const Color brandGoldLight = Color(0x1AD4AF37);
  static const Color brandGoldBg = Color(0xFFFAF6EC);

  // Account status
  static const Color clearBg = Color(0xFFD1FAE5);
  static const Color clearText = Color(0xFF065F46);
  static const Color clearBorder = Color(0xFF6EE7B7);
  static const Color clearIcon = LotusColors.success;

  static const Color dueBg = Color(0xFFFEF3C7);
  static const Color dueText = Color(0xFF92400E);
  static const Color dueBorder = Color(0xFFFCD34D);
  static const Color dueIcon = LotusColors.warning;

  static const Color cancelledBg = Color(0xFFFEE2E2);
  static const Color cancelledText = Color(0xFF991B1B);
  static const Color cancelledBorder = Color(0xFFFCA5A5);

  // Customer type
  static const Color vipBg = Color(0xFFFFF8E1);
  static const Color vipText = Color(0xFF996B00);
  static const Color vipBorder = LotusColors.gold;
  static const Color regularBg = Color(0xFFEFF6FF);
  static const Color regularText = Color(0xFF1D4ED8);
  static const Color regularBorder = Color(0xFF93C5FD);

  // Primary actions
  static const Color newSaleBg = LotusColors.gold;
  static const Color newSaleText = Color(0xFF000000);
  static const Color editBg = Color(0xFFEFF6FF);
  static const Color editText = Color(0xFF1D4ED8);
  static const Color editBorder = Color(0xFF93C5FD);
  static const Color historyBg = Color(0xFFF3E8FF);
  static const Color historyText = Color(0xFF6D28D9);
  static const Color historyBorder = Color(0xFFC4B5FD);
  static const Color deleteBg = Color(0xFFFEE2E2);
  static const Color deleteText = Color(0xFF991B1B);
  static const Color deleteBorder = Color(0xFFFCA5A5);

  // Billing activity
  static const Color paidBg = Color(0xFFD1FAE5);
  static const Color paidText = Color(0xFF065F46);
  static const Color unpaidBg = Color(0xFFFEE2E2);
  static const Color unpaidText = Color(0xFF991B1B);

  static const Color onlineGreen = LotusColors.positive;
  static const Color shadowLight = Color(0x0F000000);
  static const Color divider = Color(0xFFE8E3DA);

  // Advance orders
  static const Color advanceBg = Color(0xFFFFFBF0);
  static const Color advanceBorder = Color(0xFFE8D69D);
  static const Color advanceAccent = Color(0xFF9A6700);
  static const Color advancePendingBg = Color(0xFFFFF7ED);
  static const Color advancePendingText = Color(0xFFC2410C);
  static const Color advancePendingBdr = Color(0xFFFED7AA);
  static const Color advanceReadyBg = Color(0xFFF0FDF4);
  static const Color advanceReadyText = Color(0xFF166534);
  static const Color advanceReadyBdr = Color(0xFFBBF7D0);
  static const Color advanceConvertBtn = LotusColors.gold;
  static const Color advanceConvertText = Color(0xFFFFFFFF);
  static const Color advanceAmountColor = LotusColors.gold;
  static const Color advanceRemaining = LotusColors.error;

  // Dues
  static const Color duesSectionBg = Color(0xFFFFFBEB);
  static const Color duesSectionBorder = Color(0xFFFDE68A);
  static const Color duesSectionAccent = Color(0xFFB45309);
  static const Color dueRowBg = Color(0xFFFEFCE8);
  static const Color dueRowBorder = Color(0xFFFCD34D);
  static const Color dueTotalBg = Color(0xFFFEF3C7);
  static const Color dueTotalText = Color(0xFF92400E);
  static const Color duesBillNo = Color(0xFF1E293B);
  static const Color duesAmount = Color(0xFFDC2626);
  static const Color duesClearedBg = Color(0xFFD1FAE5);
  static const Color duesClearedText = Color(0xFF065F46);
}
