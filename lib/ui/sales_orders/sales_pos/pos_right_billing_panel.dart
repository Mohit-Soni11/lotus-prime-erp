import 'package:flutter/material.dart';
import '../../../theme/sales/sales_pos_theme/sales_pos_theme.dart';
import '../../../logic/sales_orders/sales_pos/pos_billing_controller.dart';
import '../../../models/sales_orders/sales_pos_enums/sales_pos_enums.dart';
import 'pos_billing_action_bar.dart';
import 'gst_summary/pos_gst_classification_card.dart';
import 'pos_payment_settlement_section.dart';
import 'advance_stock/pos_advance_stock_resolution_dialog.dart';
import 'advance_stock/pos_advance_quick_stock_dialog.dart';

import 'pos_invoice_preview_screen.dart';
import 'package:lotus_erp/core/feedback/app_feedback.dart';
part 'billing_panel/retail_summary.dart';
part 'billing_panel/wholesale_summary.dart';
part 'billing_panel/discount_controls.dart';
part 'billing_panel/charges_and_gst.dart';

class PosRightBillingPanel extends StatefulWidget {
  final PosBillingController ctrl;
  const PosRightBillingPanel({super.key, required this.ctrl});

  @override
  State<PosRightBillingPanel> createState() => _PosRightBillingPanelState();
}

class _PosRightBillingPanelState extends State<PosRightBillingPanel> {
  void _updateView(VoidCallback change) => setState(change);

  bool _makingExpanded = false;
  bool _gstExpanded = false;
  bool _tradeInExpanded = false;
  bool _openingInvoicePreview = false;

  Future<void> _handleGenerateInvoicePressed() async {
    if (_openingInvoicePreview) return;
    setState(() => _openingInvoicePreview = true);
    try {
      await widget.ctrl.resolvePendingHuidStockSelections();
      if (!mounted) {
        return;
      }

      var stockIssue = await widget.ctrl.validateStockLinkReadiness();
      if (!mounted) {
        return;
      }
      while (stockIssue != null) {
        widget.ctrl.focusSaleItemDescription(stockIssue.rowIndex);
        final action = await PosAdvanceStockResolutionDialog.show(
          context: context,
          controller: widget.ctrl,
          issue: stockIssue,
        );
        if (!mounted || action == null) {
          return;
        }
        if (action == PosAdvanceStockResolutionAction.selectExistingStock) {
          widget.ctrl.focusSaleItemDescription(stockIssue.rowIndex);
          return;
        }
        if (action == PosAdvanceStockResolutionAction.quickAddStock) {
          final linked = await PosAdvanceQuickStockDialog.show(
            context: context,
            controller: widget.ctrl,
            rowIndex: stockIssue.rowIndex,
          );
          if (!mounted) {
            return;
          }
          if (linked) {
            AppFeedback.show(
              context,
              type: AppFeedbackType.success,
              message: 'Stock added and linked with the sale row.',
            );
            stockIssue = await widget.ctrl.validateStockLinkReadiness();
            if (!mounted) return;
            continue;
          }
          return;
        }
      }

      final validationMessage = widget.ctrl.validateInvoiceReadiness();
      if (validationMessage != null) {
        widget.ctrl.focusFirstInvoiceIssue();
        AppFeedback.show(
          context,
          type: AppFeedbackType.error,
          message: validationMessage,
        );
        return;
      }

      await PosInvoicePreviewScreen.push(
        context,
        billingCtrl: widget.ctrl,
      );
    } catch (error) {
      if (mounted) {
        AppFeedback.error(
          context,
          message: 'Invoice preview could not be opened. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _openingInvoicePreview = false);
    }
  }

  Future<void> _pickPromiseDate(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: widget.ctrl.promiseDate ??
          DateTime.now().add(const Duration(days: 7)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(
            primary: SalesPosColors.brandGold,
            onPrimary: Colors.white,
            surface: SalesPosColors.bodyPanelBg,
            onSurface: SalesPosColors.bodyTextMain,
          ),
          dialogTheme: const DialogThemeData(
              backgroundColor: SalesPosColors.bodyPanelBg),
        ),
        child: child!,
      ),
    );
    if (picked != null) widget.ctrl.setPromiseDate(picked);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.ctrl,
      builder: (context, _) {
        return Container(
          decoration: BoxDecoration(
            color: SalesPosColors.billingRightPanelBg,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: SalesPosColors.bodyBorder, width: 1.5),
            boxShadow: const [
              BoxShadow(
                  color: SalesPosColors.shadowLight,
                  blurRadius: 8,
                  offset: Offset(0, 2)),
              BoxShadow(
                  color: SalesPosColors.shadowDark,
                  blurRadius: 24,
                  offset: Offset(0, 8)),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: Column(
                      children: [
                        widget.ctrl.billingMode == BillingMode.wholesale
                            ? _buildWholesaleSummaryBoard()
                            : _buildRetailSummaryBoard(),
                        _buildPanelDivider(),
                        PosPaymentSettlementSection(
                          ctrl: widget.ctrl,
                          header: _buildSectionHead(
                            icon: SalesPosIcons.paymentHubWallet,
                            title: 'PAYMENT SETTLEMENT',
                            subtitle: 'Record received payment amounts',
                          ),
                          onPickPromiseDate: () => _pickPromiseDate(context),
                        ),
                      ],
                    ),
                  ),
                ),
                _buildPanelDivider(),
                PosBillingActionBar(
                  ctrl: widget.ctrl,
                  isOpeningInvoicePreview: _openingInvoicePreview,
                  onGenerateInvoicePressed: _handleGenerateInvoicePressed,
                  onParkBillPressed: _handleParkBillPressed,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildPanelDivider() => Container(
        height: 2.0,
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: [
            SalesPosColors.brandGold.withValues(alpha: 0.05),
            SalesPosColors.bodyBorder,
            SalesPosColors.brandGold.withValues(alpha: 0.05),
          ]),
        ),
      );
}
