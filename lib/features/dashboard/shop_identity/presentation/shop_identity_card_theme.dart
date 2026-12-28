import 'package:lotus_erp/theme/dashboard/dashboard_palette.dart';
import 'package:flutter/material.dart';

abstract final class ShopIdentityCardTheme {
  static const gold = DashboardPalette.gold;
  static const shopName = Color(0xFF17365D);
  static const primary = DashboardPalette.ink;
  static const goldBorder = Color(0xFFCDAB71);
  static const secondaryText = DashboardPalette.secondary;
  static const mutedText = DashboardPalette.secondary;
  static const rule = DashboardPalette.border;

  static const EdgeInsets padding =
      EdgeInsets.symmetric(vertical: 13, horizontal: 16);
  static const double logoSize = 136;
  static const double borderRadius = 16;

  static BoxDecoration get decoration => DashboardPalette.panel.copyWith(
      gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [DashboardPalette.surface, Color(0xFFF9F0DC)]),
      border: Border.all(width: 1.4, color: DashboardPalette.border));
}
