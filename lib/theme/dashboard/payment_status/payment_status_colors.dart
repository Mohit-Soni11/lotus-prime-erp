// =============================================================================
// FILE        : payment_status_colors.dart
// MODULE      : Dashboard / Payment Status
// =============================================================================

import '../dashboard_palette.dart';
import 'package:flutter/material.dart';
import '../../../models/dashboard/payment_bill_item.dart';

class PaymentStatusColors {
  static const Color cardBgStart = DashboardPalette.surface;
  static const Color cardBgEnd = DashboardPalette.surface;

  static const Color accentGold = DashboardPalette.gold;
  static const Color accentGoldBright = DashboardPalette.gold;
  static const Gradient goldGradient = LinearGradient(
    colors: [DashboardPalette.gold, DashboardPalette.amber],
  );

  static const Color statChipBg = DashboardPalette.inset;
  static const Color statChipBorder = DashboardPalette.border;

  static const Color tabActiveBg = Color(0xFFFAE9C9);
  static const Color tabInactiveBg = Colors.transparent;
  static const Color tabActiveText = DashboardPalette.gold;
  static const Color tabInactiveText = DashboardPalette.secondary;
  static const Color tabBorder = DashboardPalette.border;

  static const Color rowBg = DashboardPalette.inset;
  static const Color rowBorder = DashboardPalette.border;
  static const Color rowDivider = DashboardPalette.border;

  static const Color paidAccent = DashboardPalette.teal;
  static const Color paidAccentDim = Color(0x2010B981);
  static const Color paidBadgeBg = Color(0x2810B981);
  static const Color paidBadgeText = DashboardPalette.teal;
  static const Color paidText = DashboardPalette.teal;

  static const Color partialAccent = DashboardPalette.gold;
  static const Color partialAccentDim = Color(0x25F59E0B);
  static const Color partialBadgeBg = Color(0x30F59E0B);
  static const Color partialBadgeText = DashboardPalette.gold;
  static const Color partialText = DashboardPalette.gold;

  static const Color unpaidAccent = DashboardPalette.coral;
  static const Color unpaidAccentDim = Color(0x25EF4444);
  static const Color unpaidBadgeBg = Color(0x30EF4444);
  static const Color unpaidBadgeText = DashboardPalette.coral;
  static const Color unpaidText = DashboardPalette.coral;

  static const Color textPrimary = DashboardPalette.ink;
  static const Color textSecondary = DashboardPalette.secondary;
  static const Color textMuted = DashboardPalette.secondary;

  static const Color amountPaid = DashboardPalette.teal;
  static const Color amountDue = DashboardPalette.coral;
  static const Color amountZero = DashboardPalette.secondary;

  static const Color shimmerBase = DashboardPalette.border;
  static const Color shimmerHighlight = DashboardPalette.surface;

  static Color accentFor(PaymentStatus s) {
    switch (s) {
      case PaymentStatus.paid:
        return paidAccent;
      case PaymentStatus.partial:
        return partialAccent;
      case PaymentStatus.unpaid:
        return unpaidAccent;
    }
  }

  static Color accentDimFor(PaymentStatus s) {
    switch (s) {
      case PaymentStatus.paid:
        return paidAccentDim;
      case PaymentStatus.partial:
        return partialAccentDim;
      case PaymentStatus.unpaid:
        return unpaidAccentDim;
    }
  }

  static Color badgeBgFor(PaymentStatus s) {
    switch (s) {
      case PaymentStatus.paid:
        return paidBadgeBg;
      case PaymentStatus.partial:
        return partialBadgeBg;
      case PaymentStatus.unpaid:
        return unpaidBadgeBg;
    }
  }

  static Color badgeTextFor(PaymentStatus s) {
    switch (s) {
      case PaymentStatus.paid:
        return paidBadgeText;
      case PaymentStatus.partial:
        return partialBadgeText;
      case PaymentStatus.unpaid:
        return unpaidBadgeText;
    }
  }

  static String badgeLabelFor(PaymentStatus s) {
    switch (s) {
      case PaymentStatus.paid:
        return 'PAID';
      case PaymentStatus.partial:
        return 'PARTIAL';
      case PaymentStatus.unpaid:
        return 'UNPAID';
    }
  }
}
