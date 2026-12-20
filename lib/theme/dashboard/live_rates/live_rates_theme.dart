import 'package:lotus_erp/theme/dashboard/dashboard_palette.dart';
import 'package:flutter/material.dart';

class LiveRatesColors {
  const LiveRatesColors._();

  static const background = DashboardPalette.surface;
  static const goldPanel = Color(0xFFFFF8E7);
  static const silverPanel = Color(0xFFF2F6FA);
  static const gold = DashboardPalette.gold;
  static const silver = Color(0xFF355574);
  static const text = DashboardPalette.ink;
  static const muted = DashboardPalette.secondary;
  static const green = DashboardPalette.teal;
  static const divider = Color(0x22202E3A);
}

class LiveRatesStrings {
  const LiveRatesStrings._();

  static const title = "Today's Metal Rates";
  static const live = 'Live Rate';
  static const gold = 'GOLD';
  static const silver = 'SILVER';
  static const purity = 'Purity';
  static const perGram = 'Per gram';
  static const perTenGrams = 'Per 10g';
  static const perKilogram = 'Per kg';
  static const viewPurchase = 'View Purchase Rates';
  static const hidePurchase = 'Hide Purchase Rates';
}

class LiveRatesStyles {
  const LiveRatesStyles._();

  static BoxDecoration get card => BoxDecoration(
        color: LiveRatesColors.background,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: LiveRatesColors.gold.withValues(alpha: 0.72)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.22),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
        ],
      );

  static BoxDecoration panel({required bool isGold}) {
    final accent = isGold ? LiveRatesColors.gold : LiveRatesColors.silver;
    return BoxDecoration(
      gradient: LinearGradient(
        colors: isGold
            ? const [Color(0xFFFFEFC9), LiveRatesColors.goldPanel]
            : const [Color(0xFFDCE8F4), LiveRatesColors.silverPanel],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderRadius: BorderRadius.circular(11),
      border: Border.all(width: 1.3, color: accent.withValues(alpha: 0.60)),
      boxShadow: [
        BoxShadow(
          color: accent.withValues(alpha: 0.04),
          blurRadius: 12,
          offset: const Offset(0, 3),
        ),
      ],
    );
  }

  static const title = TextStyle(
    color: LiveRatesColors.text,
    fontSize: 20,
    fontWeight: FontWeight.w800,
  );
  static const date = TextStyle(
    color: LiveRatesColors.muted,
    fontSize: 13,
    fontWeight: FontWeight.w700,
  );
  static const panelTitle = TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.w800,
    letterSpacing: 0.2,
  );
  static const column = TextStyle(
    color: LiveRatesColors.muted,
    fontSize: 13,
    fontWeight: FontWeight.w700,
  );
  static const purity = TextStyle(
    color: LiveRatesColors.text,
    fontSize: 14,
    fontWeight: FontWeight.w800,
  );
  static const rate = TextStyle(
    color: LiveRatesColors.text,
    fontSize: 14,
    fontWeight: FontWeight.w800,
  );
  static const purchaseLabel = TextStyle(
    color: LiveRatesColors.text,
    fontSize: 13,
    fontWeight: FontWeight.w800,
  );
  static const purchaseMeta = TextStyle(
    color: LiveRatesColors.muted,
    fontSize: 13,
    fontWeight: FontWeight.w700,
  );
  static const action = TextStyle(
    color: LiveRatesColors.silver,
    fontSize: 13,
    fontWeight: FontWeight.w800,
  );
  static const live = TextStyle(
    color: LiveRatesColors.green,
    fontSize: 13,
    fontWeight: FontWeight.w800,
  );
}
