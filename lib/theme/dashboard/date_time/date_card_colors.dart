import 'package:lotus_erp/theme/lotus_tokens.dart';
import 'package:flutter/material.dart';

class DateCardColors {
  // 🔥 PREMIUM DARK THEME (Synced with Bill Card)

  // Backgrounds (Matching Bill Card's Deep Gradient)
  static const Color cardBgStart = LotusColors.panel; // Dark Slate
  static const Color cardBgEnd = Color(0xFF0F172A); // Rich Navy Black

  // Accents
  static const Color goldAccent = LotusColors.warning;
  static const Color goldBright = LotusColors.goldLight;

  // Icon Box
  static const Color iconBoxBg = LotusColors.outline;
  static const Color iconBoxBorder = Color(0x33F59E0B); // Low opacity gold

  // --- TEXT COLORS ---
  static const Color textTime = Color(0xFFFFFFFF); // Pure White for contrast
  static const Color textDay = LotusColors.gold; // Gold (Will use Shader)
  static const Color textDate = LotusColors.muted; // Cool Grey

  // --- GLOWS ---
  static const Color glowColor1 = Color(0x1AF59E0B); // Top Right Glow
  static const Color glowColor2 = Color(0x0DF59E0B); // Bottom Left Glow

  // ✨ GOLDEN GRADIENT (For Day Name)
  static const Gradient goldTextGradient = LinearGradient(
    colors: [LotusColors.goldLight, LotusColors.warning],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );
}
