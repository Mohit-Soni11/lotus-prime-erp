import 'package:lotus_erp/ui/shared/lotus_module_app_bar.dart';
import 'package:lotus_erp/theme/lotus_tokens.dart';
import 'package:flutter/material.dart';
import 'package:lotus_erp/features/stock/shared/application/add_supplier_logic.dart';
import 'package:lotus_erp/theme/stock/supplier/add_supplier/add_supplier_theme.dart';
import 'package:lotus_erp/ui/shared/system_status_badge.dart';

class AddSupplierAppBar extends StatelessWidget implements PreferredSizeWidget {
  const AddSupplierAppBar({
    super.key,
    required this.onBack,
    required this.logic,
  });

  final VoidCallback onBack;
  final AddSupplierLogic logic;

  @override
  Size get preferredSize => const Size.fromHeight(LotusLayout.header);
  @override
  Widget build(BuildContext context) => LotusModuleAppBar(
        onBack: onBack,
        title: logic.isEditMode
            ? AddSupplierStrings.appBarTitleEdit
            : AddSupplierStrings.appBarTitleAdd,
        icon: AddSupplierIcons.moduleIcon,
        status: logic.isSaving
            ? SystemStatus.loading
            : logic.errorMessage != null
                ? SystemStatus.unavailable
                : SystemStatus.online,
      );
}
