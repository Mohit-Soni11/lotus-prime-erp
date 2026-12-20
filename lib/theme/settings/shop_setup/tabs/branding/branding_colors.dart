// -----------------------------------------------------------------------------
// FILE: branding_colors.dart
// TYPE: Theme Layer / Colors
// AUTHOR: Senior System Architect
// DESCRIPTION: Centralized color palette with pre-calculated opacity states
//              to prevent runtime color calculation in the UI layer.
// -----------------------------------------------------------------------------

import 'package:lotus_erp/theme/lotus_tokens.dart';
import 'package:flutter/material.dart';

class BrandingColors {
  // Private constructor
  BrandingColors._();

  // --- Backgrounds ---
  static const Color bgMain = Color(0xFFF8F5F1);
  static const Color cardBg = Color(0xFFFFFFFF);
  static const Color inputBg = LotusColors.heading;
  static const Color inputBgLocked = Color(0xFFF3F4F6);
  static const Color transparent = Colors.transparent;

  // --- Branding ---
  static const Color goldAccent = LotusColors.gold;
  static const Color borderLight = LotusColors.label;
  static const Color shadowSubtle = Color(0x0A000000);

  // ðŸš€ UPGRADE: Extracted Hardcoded Opacities from UI
  static Color goldAccentLight = goldAccent.withValues(alpha: 0.1);
  static Color borderLockedState = textHint.withValues(alpha: 0.3);
  static Color borderActiveState = statusActiveText.withValues(alpha: 0.3);

  // --- Text ---
  static const Color textDark = LotusColors.documentInk;
  static const Color textBody = LotusColors.ink;
  static const Color textHint = LotusColors.secondaryInk;
  static const Color textMuted = LotusColors.secondaryInk;
  static const Color textWhite = Colors.white;
  static const Color textWhite70 = Colors.white70;

  // --- Actions & States ---
  static const Color btnDanger = LotusColors.error;
  static const Color iconEdit = LotusColors.outline;
  static const Color saveBtn = Color(0xFF166534);
  static const Color iconSuccess = Color(0xFF059669);

  // --- Badges ---
  static const Color statusActiveBg = Color(0xFFDCFCE7);
  static const Color statusActiveText = Color(0xFF166534);

  // --- Social Brand Colors ---
  static const Color brandInsta = Color(0xFFE1306C);
  static const Color brandFb = Color(0xFF1877F2);
  static const Color brandYoutube = Color(0xFFFF0000);
  static const Color brandWeb = LotusColors.link;
  static const Color brandWhatsapp = Color(0xFF25D366);
  static const Color brandEmail = Color(0xFFEA4335);
  static const Color brandPhone = Color(0xFF34A853);
}
