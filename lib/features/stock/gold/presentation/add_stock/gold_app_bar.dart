import 'package:lotus_erp/ui/shared/lotus_module_app_bar.dart';
import 'package:lotus_erp/theme/lotus_tokens.dart';
import 'package:flutter/material.dart';
import 'package:lotus_erp/features/stock/gold/application/gold_stock_controller.dart';
import 'package:lotus_erp/theme/stock/add_stock/add_stock_gold/gold_stock_theme.dart';

class GoldAppBar extends StatelessWidget implements PreferredSizeWidget {
  final VoidCallback onBack;
  final GoldStockController ctrl;

  const GoldAppBar({
    super.key,
    required this.onBack,
    required this.ctrl,
  });
  @override
  Size get preferredSize => const Size.fromHeight(LotusLayout.header);
  @override
  Widget build(BuildContext context) => LotusModuleAppBar(
        onBack: onBack,
        icon: Icons.diamond_rounded,
        title: _moduleTitle().toUpperCase(),
      );
  String _moduleTitle() {
    final purity = ctrl.purityDisplay.trim().toUpperCase();
    if (purity.isEmpty) {
      return GoldStockStrings.headerTitle;
    }

    final normalized = purity.replaceAll('KT', 'K');
    if (normalized.contains('24K') || normalized.contains('999')) {
      return '24KT Fine Gold Stock';
    }
    if (normalized.contains('22K') || normalized.contains('916')) {
      return '22KT Hallmark Gold Stock';
    }
    if (normalized.contains('18K') || normalized.contains('750')) {
      return '18KT Studded Gold Stock';
    }
    if (normalized.contains('14K') || normalized.contains('585')) {
      return '14KT Lightweight Gold Stock';
    }
    if (normalized.contains('9K') || normalized.contains('375')) {
      return '9KT Low Karat Gold Stock';
    }
    return '$purity Gold Stock';
  }
}
