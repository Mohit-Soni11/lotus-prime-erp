import 'package:lotus_erp/ui/shared/lotus_module_app_bar.dart';
import 'package:lotus_erp/theme/lotus_tokens.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lotus_erp/features/stock/shared/application/add_stock_controller.dart';
import 'package:lotus_erp/theme/stock/add_stock/add_stock_theme.dart';
import 'package:lotus_erp/features/stock/shared/presentation/add_stock/stock_metal_ui.dart';
part 'add_stock_app_bar_step_indicator.dart';

class AddStockAppBar extends StatelessWidget implements PreferredSizeWidget {
  final VoidCallback onBack;
  final AddStockController ctrl;
  final bool showStepper;

  const AddStockAppBar({
    super.key,
    required this.onBack,
    required this.ctrl,
    this.showStepper = true,
  });
  @override
  Size get preferredSize =>
      Size.fromHeight(LotusLayout.header + (showStepper ? 44 : 0));
  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: ctrl,
      builder: (_, __) {
        final ui = stockMetalUiFor(ctrl.selectedMetal);
        return Column(children: [
          LotusModuleAppBar(
              onBack: onBack,
              icon: ui.icon,
              title: 'ADD ${ui.title.toUpperCase()} STOCK'),
          if (showStepper)
            Container(
              height: 44.0,
              padding: const EdgeInsets.symmetric(horizontal: 20.0),
              decoration: const BoxDecoration(
                color: AddStockColors.shellBg,
                border: Border(
                  top: BorderSide(
                    color: AddStockColors.shellBorder,
                    width: 1.0,
                  ),
                  bottom: BorderSide(
                    color: AddStockColors.shellBorder,
                    width: 1.0,
                  ),
                ),
              ),
              child: Row(
                children: [
                  _StepDot(
                    index: 0,
                    label: AddStockStrings.stepPurity,
                    currentStep: ctrl.step,
                    accentColor: ui.accent,
                  ),
                  _StepLine(
                    done: ctrl.step.index > 0,
                    accentColor: ui.accent,
                  ),
                  _StepDot(
                    index: 1,
                    label: AddStockStrings.stepItems,
                    currentStep: ctrl.step,
                    accentColor: ui.accent,
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: ctrl.rowsWithErrorsCount == 0
                          ? AddStockColors.success.withValues(alpha: 0.12)
                          : AddStockColors.danger.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: ctrl.rowsWithErrorsCount == 0
                            ? AddStockColors.success.withValues(alpha: 0.3)
                            : AddStockColors.danger.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Text(
                      ctrl.rowsWithErrorsCount == 0
                          ? AddStockStrings.readyToSave
                          : '${ctrl.rowsWithErrorsCount} ${AddStockStrings.rowsNeedAttention}',
                      style: GoogleFonts.inter(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                        color: ctrl.rowsWithErrorsCount == 0
                            ? AddStockColors.success
                            : AddStockColors.danger,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ]);
      });
}
