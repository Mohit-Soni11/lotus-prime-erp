import 'package:lotus_erp/ui/shared/lotus_module_app_bar.dart';
import 'package:lotus_erp/theme/lotus_tokens.dart';
import 'package:flutter/material.dart';
import 'package:lotus_erp/features/stock/silver/application/silver_stock_controller.dart';
import 'package:lotus_erp/theme/stock/add_stock/add_stock_silver/silver_stock_theme.dart';

class SilverAppBar extends StatelessWidget implements PreferredSizeWidget {
  final VoidCallback onBack;
  final SilverStockController ctrl;

  const SilverAppBar({
    super.key,
    required this.onBack,
    required this.ctrl,
  });
  @override
  Size get preferredSize => const Size.fromHeight(LotusLayout.header);
  @override
  Widget build(BuildContext context) => LotusModuleAppBar(
        onBack: onBack,
        icon: Icons.diamond_outlined,
        title: _headerTitle,
      );
  String get _headerTitle {
    final title = ctrl.intakeModeTitle.trim();
    if (title.isEmpty || ctrl.step.name == 'purity') {
      return SilverStockStrings.headerTitle;
    }
    if (ctrl.isMixedInvoiceMode) {
      return 'MIXED SILVER SUPPLIER INVOICE';
    }
    return '${_professionalGradeName(title).toUpperCase()} STOCK';
  }

  String _professionalGradeName(String grade) {
    final normalized = grade.trim().toUpperCase();
    if (normalized.contains('SILVER') &&
        !RegExp(r'^(999|925|800|700|600)\b').hasMatch(normalized)) {
      return grade;
    }
    if (normalized.contains('99.9') || normalized.contains('999')) {
      return '999 Fine Silver';
    }
    if (normalized.contains('92.5') || normalized.contains('925')) {
      return '925 Sterling Silver';
    }
    if (normalized.contains('80') || normalized.contains('800')) {
      return '800 Premium Silver';
    }
    if (normalized.contains('70') || normalized.contains('700')) {
      return '700 Utility Silver';
    }
    if (normalized.contains('60')) {
      return '600 Lightweight Silver';
    }
    return normalized.contains('SILVER') ? grade : '$grade Silver';
  }
}
