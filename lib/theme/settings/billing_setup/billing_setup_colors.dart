// =============================================================================
// FILE        : lib/theme/settings/billing_setup/billing_setup_colors.dart
// MODULE      : Billing Setup
// LAYER       : Theme / Colors
// DESCRIPTION : Master color palette for billing setup workspaces.
//               Dark shell AppBar + warm cream body. 4 accent families.
//               v14 UPDATE: Metal-specific accents added for Sales/Purchase hub.
// =============================================================================

import 'package:lotus_erp/theme/lotus_tokens.dart';
import 'package:flutter/material.dart';

class BillingSetupColors {
  BillingSetupColors._();

  // ── BRAND ─────────────────────────────────────────────────────────────────
  static const Color brandGold = LotusColors.gold;
  static const Color brandGoldBright = LotusColors.goldLight;
  static const Color brandGoldLight = Color(0x1AD4AF37);
  static const Color brandGoldGlow = Color(0x40D4AF37);

  // ── STATUS ────────────────────────────────────────────────────────────────
  static const Color success = LotusColors.success;
  static const Color successBg = Color(0x1A10B981);
  static const Color successBorder = Color(0x3310B981);
  static const Color warning = LotusColors.warning;
  static const Color warningBg = Color(0x1AF59E0B);
  static const Color danger = LotusColors.error;
  static const Color dangerBg = Color(0x1AEF4444);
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
  static const Color inputBgLocked = Color(0xFFF3F4F6);
  static const Color divider = Color(0xFFEEEBE4);
  static const Color transparent = Colors.transparent;
  static const Color overlayDark = Color(0xCC000000);

  // ── TYPOGRAPHY ────────────────────────────────────────────────────────────
  static const Color textDark = LotusColors.documentInk;
  static const Color textBody = LotusColors.ink;
  static const Color textMuted = LotusColors.secondaryInk;
  static const Color textHint = LotusColors.secondaryInk;

  // ── MODULE BADGE ─────────────────────────────────────────────────────────
  static const Color moduleBadgeBg = Color(0xFF1A2332);
  static const Color moduleBadgeBorder = Color(0x2AFFFFFF);

  // ── ACTIONS ──────────────────────────────────────────────────────────────
  static const Color saveBtn = Color(0xFF166534);
  static const Color statusActiveBg = Color(0xFFDCFCE7);
  static const Color statusActiveText = Color(0xFF166534);
  static const Color goldAccent = LotusColors.gold;
  static const Color borderLight = LotusColors.label;
  static const Color shadowSubtle = Color(0x0A000000);
  static const Color shadowLight = Color(0x0F000000);

  // ══ 💎 SALES — Sky Blue (#0EA5E9) ═════════════════════════════════════════
  static const Color salesBrand = Color(0xFF0EA5E9);
  static const Color salesBrandLight = Color(0x1A0EA5E9);
  static const Color salesBrandBorder = Color(0x330EA5E9);
  static const Color salesInvoice = Color(0xFF0891B2);
  static const Color salesEstimate = Color(0xFF7C3AED);
  static const Color salesPayment = Color(0xFF059669);
  static const Color salesDiscount = Color(0xFFD97706);
  static const Color salesDisplay = LotusColors.link;
  static const Color salesTerms = LotusColors.outline;

  // ══ 📦 PURCHASE — Royal Blue (#2563EB) ════════════════════════════════════
  static const Color purchaseBrand = LotusColors.link;
  static const Color purchaseBrandLight = Color(0x1A2563EB);
  static const Color purchaseBrandBorder = Color(0x332563EB);
  static const Color purInvoice = LotusColors.link;
  static const Color purPayment = Color(0xFF0EA5E9);
  static const Color purItem = Color(0xFF0891B2);
  static const Color purTerms = LotusColors.outline;

  // ══ 🔒 GIRVI — Amber (#D97706) ════════════════════════════════════════════
  static const Color girviBrand = Color(0xFFD97706);
  static const Color girviBrandLight = Color(0x1AD97706);
  static const Color girviBrandBorder = Color(0x33D97706);
  static const Color grvVoucher = Color(0xFFD97706);
  static const Color grvInterest = Color(0xFFDC2626);
  static const Color grvNotice = Color(0xFF9333EA);
  static const Color grvTerms = LotusColors.outline;

  // ══ 🔄 RETURN — Rose Red (#E11D48) ════════════════════════════════════════
  static const Color returnBrand = Color(0xFFE11D48);
  static const Color returnBrandLight = Color(0x1AE11D48);
  static const Color returnBrandBorder = Color(0x33E11D48);
  static const Color retPolicy = Color(0xFFE11D48);
  static const Color retBuyback = Color(0xFFD97706);
  static const Color retTerms = LotusColors.outline;

  // ══════════════════════════════════════════════════════════════════════════
  // v14 — METAL TYPE ACCENTS (Sales & Purchase Metal Hub)
  // ══════════════════════════════════════════════════════════════════════════

  // 🥇 Gold
  static const Color metalGold = Color(0xFFB8860B);
  static const Color metalGoldLight = Color(0x1AB8860B);
  static const Color metalGoldBg = Color(0xFFFFFBEB);

  // 🥈 Silver
  static const Color metalSilver = Color(0xFF6B7280);
  static const Color metalSilverLight = Color(0x1A6B7280);
  static const Color metalSilverBg = LotusColors.heading;

  // 💎 Diamond
  static const Color metalDiamond = Color(0xFF0EA5E9);
  static const Color metalDiamondLight = Color(0x1A0EA5E9);
  static const Color metalDiamondBg = Color(0xFFF0F9FF);

  // ⬜ Platinum
  static const Color metalPlatinum = Color(0xFF7C3AED);
  static const Color metalPlatinumLight = Color(0x1A7C3AED);
  static const Color metalPlatinumBg = Color(0xFFF5F3FF);

  // Helper — returns accent color for a given metal string
  static Color metalAccent(String metal) {
    switch (metal) {
      case 'gold':
        return metalGold;
      case 'silver':
        return metalSilver;
      case 'diamond':
        return metalDiamond;
      case 'platinum':
        return metalPlatinum;
      default:
        return metalSilver;
    }
  }

  static Color metalBg(String metal) {
    switch (metal) {
      case 'gold':
        return metalGoldBg;
      case 'silver':
        return metalSilverBg;
      case 'diamond':
        return metalDiamondBg;
      case 'platinum':
        return metalPlatinumBg;
      default:
        return metalSilverBg;
    }
  }
}
