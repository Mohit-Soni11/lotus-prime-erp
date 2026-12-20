import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lotus_erp/features/stock/shared/application/add_stock_controller.dart';
import 'package:lotus_erp/theme/stock/add_stock/add_stock_theme.dart';
import 'package:lotus_erp/features/stock/shared/presentation/add_stock/stock_metal_ui.dart';
part 'add_stock_app_bar_step_indicator.dart';

class AddStockAppBar extends StatefulWidget implements PreferredSizeWidget {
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
  Size get preferredSize => Size.fromHeight(showStepper ? 114.0 : 70.0);

  @override
  State<AddStockAppBar> createState() => _AddStockAppBarState();
}

class _AddStockAppBarState extends State<AddStockAppBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _blinkCtrl;

  @override
  void initState() {
    super.initState();
    _blinkCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
  }

  @override
  void dispose() {
    _blinkCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.ctrl,
      builder: (_, __) {
        final ui = stockMetalUiFor(widget.ctrl.selectedMetal);
        return Container(
          width: double.infinity,
          decoration: const BoxDecoration(
            color: AddStockColors.shellPanelBg,
            boxShadow: [
              BoxShadow(
                color: Color(0x26000000),
                blurRadius: 16,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: SafeArea(
            top: false,
            bottom: false,
            child: Column(
              children: [
                // â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
                // TOP ROW: Premium Header
                // â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
                Container(
                  height: 70.0,
                  padding: const EdgeInsets.symmetric(horizontal: 20.0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      _HoverBackButton(onTap: widget.onBack),
                      const SizedBox(width: 18),
                      _buildVerticalDivider(),
                      const SizedBox(width: 18),
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          gradient: ui.gradient,
                          borderRadius: BorderRadius.circular(10),
                          boxShadow: [
                            BoxShadow(
                              color: ui.accent.withValues(alpha: 0.4),
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            )
                          ],
                        ),
                        child: Icon(ui.icon, color: Colors.white, size: 18),
                      ),
                      const SizedBox(width: 14),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Text(
                            AddStockStrings.screenTitle,
                            style: AddStockStyles.shellTitle.copyWith(
                              fontSize: 18,
                              letterSpacing: 1.2,
                            ),
                          ),
                          const SizedBox(width: 12),
                          _metalBadge(ui),
                        ],
                      ),
                      const Spacer(),
                      _RadarWidget(blinkCtrl: _blinkCtrl),
                    ],
                  ),
                ),

                // â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
                // BOTTOM ROW: Clean Process Stepper (hidden when showStepper=false)
                // â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
                if (widget.showStepper)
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
                          currentStep: widget.ctrl.step,
                          accentColor: ui.accent,
                        ),
                        _StepLine(
                          done: widget.ctrl.step.index > 0,
                          accentColor: ui.accent,
                        ),
                        _StepDot(
                          index: 1,
                          label: AddStockStrings.stepItems,
                          currentStep: widget.ctrl.step,
                          accentColor: ui.accent,
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: widget.ctrl.rowsWithErrorsCount == 0
                                ? AddStockColors.success.withValues(alpha: 0.12)
                                : AddStockColors.danger.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: widget.ctrl.rowsWithErrorsCount == 0
                                  ? AddStockColors.success
                                      .withValues(alpha: 0.3)
                                  : AddStockColors.danger
                                      .withValues(alpha: 0.3),
                            ),
                          ),
                          child: Text(
                            widget.ctrl.rowsWithErrorsCount == 0
                                ? AddStockStrings.readyToSave
                                : '${widget.ctrl.rowsWithErrorsCount} ${AddStockStrings.rowsNeedAttention}',
                            style: GoogleFonts.inter(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.5,
                              color: widget.ctrl.rowsWithErrorsCount == 0
                                  ? AddStockColors.success
                                  : AddStockColors.danger,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildVerticalDivider() {
    return Container(
      width: 1.5,
      height: 32,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.transparent,
            AddStockColors.shellBorder,
            Colors.transparent,
          ],
        ),
      ),
    );
  }

  Widget _metalBadge(StockMetalUiData ui) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: ui.accent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: ui.accent.withValues(alpha: 0.4)),
      ),
      child: Text(
        ui.title.toUpperCase(),
        style: GoogleFonts.inter(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.8,
          color: ui.accent,
        ),
      ),
    );
  }
}
