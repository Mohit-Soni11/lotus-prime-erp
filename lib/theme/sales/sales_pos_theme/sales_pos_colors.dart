// ==========================================
// FILE: sales_pos_colors.dart
// TYPE: Theme Core (UPGRADED)
// AUTHOR: Senior System Architect
// DESCRIPTION: Master color palette, semantic card controls & effects.
//              ✅ 100% extracted hardcoded colors integrated.
// ==========================================

import 'package:lotus_erp/theme/lotus_tokens.dart';
import 'package:flutter/material.dart';

class SalesPosColors {
  SalesPosColors._();

  // --- BRAND & SYSTEM COLORS ---
  static const Color brandGold = LotusColors.gold;
  static const Color brandGoldLight = Color(0x1AD4AF37);
  static const Color brandSilver = LotusColors.secondaryInk;

  // 🚀 NEW: Extracted Metal Colors
  static const Color brandPlatinum = Color(0xFF607D8B);
  static const Color brandDiamond = Color(0xFF00BCD4);

  // 🚀 NEW: Extracted Gold Gradients & Accents
  static const Color goldGradientStart = LotusColors.goldLight;
  static const Color goldGradientEnd = LotusColors.gold;
  static const Color goldHoverDark = Color(0xFFB8860B);

  static const Color success = LotusColors.success;
  static const Color warning = LotusColors.warning;
  static const Color danger = LotusColors.error;
  static const Color onlineIndicator = LotusColors.positive;

  // 🚀 NEW: Extracted Action Colors
  static const Color upiButtonBg =
      Color(0xFF00796B); // Extracted from UPI Return Button

  // --- DARK SHELL (App Bar & Global Background) ---
  static const Color shellBg = LotusColors.ink;
  static const Color shellPanelBg = LotusColors.panel;
  static const Color shellBorder = LotusColors.outline;
  static const Color shellTextTitle = LotusColors.heading;
  static const Color shellTextMuted = LotusColors.muted;

  // --- LOGIN BADGE SPECIFIC ---
  static const Color badgeBg = Color(0xFF1A1D24);
  static const Color badgeMenuBg = LotusColors.canvas;
  static const Color badgeBorder = Color(0x1AFFFFFF);
  static const Color badgeDeepShadow =
      Color(0xFF111520); // 🚀 NEW: Extracted from Login Badge depth

  // ==========================================
  // 🌟 EYE-COMFORT THEME (LIGHT BODY)
  // ==========================================

  static const Color bodyBg = Color(0xFFF7F3E9);
  static const Color invoiceOutline = Color(0xFF5582B8);
  static const Color goldInk = LotusColors.goldInk;
  static const Color warningInk = Color(0xFF914800);
  static const Color successInk = Color(0xFF006449);
  static const Color goldOutline = Color(0xFFBB8635);
  static const Color customerOutline = Color(0xFF448D80);
  static const Color exchangeOutline = Color(0xFFBF735A);
  static const Color billingOutline = Color(0xFF53748F);
  static const Color bodyPanelBg = Color(0xFFFFFFFF);
  static const Color bodyBorder = Color(0xFFC8BCA5);

  // 🚀 NEW: Extracted Form Field Colors
  static const Color formInputBg =
      Color(0xFFFAFAFA); // Extracted from Input TextFields

  static const Color bodyTextMain = LotusColors.documentInk;
  static const Color bodyTextMuted = LotusColors.documentInk;

  // --- ROLE COLORS ---
  static const Color roleOwner = brandGold;
  static const Color roleManager = Color(0xFF9C27B0);
  static const Color roleStaff = Color(0xFF64B5F6);

  static const Color textDark = LotusColors.documentInk;

  // --- EFFECTS & OVERLAYS ---
  static const Color shadowLight = Color(0x0F000000);
  static const Color shadowDark = Color(0x1A000000);
  static const Color overlayBg = Color(0x80000000);

  // ==========================================
  // SEMANTIC CARD CONTROLS (Future-Proofing)
  // ==========================================
  static const Color topControlBarBg = bodyPanelBg;
  static const Color invoiceStripBg = bodyPanelBg;
  static const Color customerCardBg = bodyPanelBg;
  static const Color itemsTableBg = bodyPanelBg;
  static const Color tradeInTableBg = bodyPanelBg;
  static const Color billingRightPanelBg = bodyPanelBg;

  static const Color cardHoverBg = Color(0xFFF6F3EC);
}
