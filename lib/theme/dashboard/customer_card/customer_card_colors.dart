import 'package:lotus_erp/theme/lotus_tokens.dart';
import 'package:flutter/material.dart';

class NewCustomerColors {
  // --- Base Theme (Matches BillCard) ---
  static const Color cardBgStart = LotusColors.panel; // Dark Slate
  static const Color cardBgEnd = Color(0xFF0F172A); // Rich Navy Black

  // --- Icon Container (New) ---
  static const Color iconBoxBg = LotusColors.outline;
  static const Color iconBoxBorder = Color(0x33F59E0B);

  // --- Text Colors ---
  static const Color textTitle = LotusColors.muted;
  static const Color textCount = Color(0xFFFFFFFF);

  // --- Dynamic Accents (Logic based) ---
  static const Color valueGrowth = LotusColors.positive; // Neon Green
  static const Color iconGrowth = LotusColors.positive;

  static const Color valueDefault = Colors.white;
  static const Color iconDefault = LotusColors.goldLight; // Gold

  // --- Glows (Dynamic) ---
  static const Color glowDefault = Color(0x1AD4AF37); // Gold Glow
  static const Color glowGrowth = Color(0x3300E676); // Green Glow (Stronger)

  // ✨ GOLD GRADIENT (For Title Sync)
  static const Gradient goldTextGradient = LinearGradient(
    colors: [LotusColors.goldLight, LotusColors.warning],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );
}
