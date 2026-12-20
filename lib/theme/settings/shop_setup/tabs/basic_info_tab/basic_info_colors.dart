// -----------------------------------------------------------------------------
// FILE: basic_info_colors.dart
// TYPE: Theme / Colors
// -----------------------------------------------------------------------------
import 'package:lotus_erp/theme/lotus_tokens.dart';
import 'package:flutter/material.dart';

class BasicInfoColors {
  // --- Backgrounds ---
  static const Color bgMain = Color(0xFFF8F5F1); // Page Background
  static const Color cardBg = Color(0xFFFFFFFF); // Card Surface
  static const Color inputBg = LotusColors.heading; // Text Field Background
  static const Color inputBgLocked =
      Color(0xFFF3F4F6); // Locked Field Background (Greyish)

  // --- UTILS & NEW EXTRACTED SURFACES ---
  static const Color surfaceWhite = Color(0xFFFFFFFF);
  static const Color surfaceBlack = Color(0xFF000000);
  static const Color transparent = Colors.transparent;
  static const Color overlayDark = Color(0xCC000000); // For Dialog Backgrounds

  // --- Common Elements ---
  static const Color goldAccent =
      LotusColors.gold; // Focus/Active State (Premium Gold)
  static const Color borderLight = LotusColors.label; // Subtle Borders
  static const Color shadowSubtle = Color(0x0A000000); // Soft Shadow for Cards

  // --- Typography (Contrast Optimized) ---
  static const Color textDark =
      LotusColors.documentInk; // Headings (Near Black)
  static const Color textBody = LotusColors.ink; // Labels (Dark Grey)
  static const Color textHeaderSub =
      LotusColors.ink; // 🚀 UPGRADE: Darker grey for Header visibility
  static const Color textHint = LotusColors.secondaryInk; // Placeholders
  static const Color textMuted = LotusColors.secondaryInk; // Secondary Text
  static const Color textBlack87 = Colors.black87;

  // --- Extracted Greys (For Photo Widget Dialogs) ---
  static const Color bgGrey50 = LotusColors.heading;
  static const Color bgGrey100 = Color(0xFFF3F4F6);
  static const Color borderGrey300 = Color(0xFFE0E0E0);
  static const Color textGrey500 = LotusColors.ink;
  static const Color textGrey600 = LotusColors.ink;
  static const Color textGrey700 = LotusColors.canvas;

  // --- Actions & Status ---
  static const Color btnDanger = LotusColors.error; // Delete/Remove (Red)
  static const Color iconEdit = LotusColors.outline; // Edit Icon (Dark Grey)
  static const Color saveBtn = Color(0xFF166534); // Save Icon (Forest Green)
  static const Color actionBlue =
      Colors.blueAccent; // 🚀 UPGRADE: Extracted from UI

  static const Color statusActiveBg = Color(0xFFDCFCE7); // Verified Badge Bg
  static const Color statusActiveText =
      Color(0xFF166534); // Verified Badge Text

  static const Color borderWarning = Color(0xFFFCD34D); // Warning Border
  static const Color imgPlaceholderBg =
      Color(0xFFF3F4F6); // Image Upload Placeholder

  // --- PROFESSIONAL CONTEXT COLORS ---
  static const Color iconDefaultSuccess = Color(0xFF059669); // Default Green

  // 1. Enterprise Section
  static const Color brandIdentity = Color(0xFF7C3AED); // 💜 Violet
  static const Color brandPhone = LotusColors.link; // 💙 Royal Blue
  static const Color brandWhatsapp = Color(0xFF25D366); // 💚 WhatsApp Green
  static const Color brandTime = Color(0xFFD97706); // 🧡 Amber
  static const Color brandLocation = Color(0xFFDC2626); // ❤️ Red

  // 2. Communication Section
  static const Color brandDisplay = Color(0xFF0891B2); // 🩵 Cyan
  static const Color brandEmail = Color(0xFFEA4335); // 🔴 Gmail Red

  // 3. Special
  static const Color signatureInk = Color(0xFF000080); // ✒️ Navy Blue
}
