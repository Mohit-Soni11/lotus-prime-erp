import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/feedback/app_feedback.dart';
import '../../../logic/purchase/purchase_entry_controller.dart';
import '../../../theme/purchase/purchase_entry/purchase_entry_theme.dart';
import 'customer_metal_purchase_invoice_preview_screen.dart';
import '../../shared/active_bank_account_picker.dart';
part 'purchase_right_panel_checkout.dart';
part 'purchase_right_panel_payment_fields.dart';

class PurchaseRightPanel extends StatefulWidget {
  final PurchaseEntryController ctrl;

  const PurchaseRightPanel({super.key, required this.ctrl});

  @override
  State<PurchaseRightPanel> createState() => _PurchaseRightPanelState();
}

class _PurchaseRightPanelState extends State<PurchaseRightPanel> {
  String _currency(double amount) => 'Rs. ${amount.toStringAsFixed(2)}';

  bool get _hasInvoiceItems {
    return widget.ctrl.items.any((item) => item.hasContent);
  }

  Future<void> _generateInvoice() async {
    final readinessError = widget.ctrl.invoiceReadinessError;
    if (readinessError != null) {
      AppFeedback.show(
        context,
        type: AppFeedbackType.error,
        message: readinessError,
      );
      return;
    }

    await CustomerMetalPurchaseInvoicePreviewScreen.push(
      context,
      controller: widget.ctrl,
    );
  }

  Future<void> _pickPayoutCommitmentDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final selected = widget.ctrl.payoutCommitmentDate;
    final initialDate =
        selected == null || selected.isBefore(today) ? today : selected;

    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: today,
      lastDate: DateTime(today.year + 5, today.month, today.day),
      builder: (context, child) {
        final baseTheme = Theme.of(context);
        const colorScheme = ColorScheme.light(
          primary: PurchaseEntryColors.purchaseAccent,
          onPrimary: Colors.white,
          surface: PurchaseEntryColors.bodyPanel,
          onSurface: PurchaseEntryColors.textMain,
        );

        return Theme(
          data: baseTheme.copyWith(
            colorScheme: colorScheme,
            dialogTheme: baseTheme.dialogTheme.copyWith(
              backgroundColor: PurchaseEntryColors.bodyPanel,
            ),
            datePickerTheme: DatePickerThemeData(
              backgroundColor: PurchaseEntryColors.bodyPanel,
              headerBackgroundColor: PurchaseEntryColors.purchaseAccent,
              headerForegroundColor: Colors.white,
              dayForegroundColor: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.disabled)) {
                  return PurchaseEntryColors.textMain.withValues(alpha: 0.35);
                }
                if (states.contains(WidgetState.selected)) {
                  return Colors.white;
                }
                return PurchaseEntryColors.textMain;
              }),
              dayBackgroundColor: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.selected)) {
                  return PurchaseEntryColors.purchaseAccent;
                }
                return null;
              }),
              todayForegroundColor: const WidgetStatePropertyAll(
                PurchaseEntryColors.purchaseAccent,
              ),
              todayBorder: const BorderSide(
                color: PurchaseEntryColors.purchaseAccent,
                width: 1.5,
              ),
              yearForegroundColor: const WidgetStatePropertyAll(
                PurchaseEntryColors.textMain,
              ),
            ),
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(
                foregroundColor: PurchaseEntryColors.purchaseAccent,
                textStyle: const TextStyle(fontWeight: FontWeight.w900),
              ),
            ),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );

    if (picked != null) {
      widget.ctrl.setPayoutCommitmentDate(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.ctrl,
      builder: (context, _) {
        return Container(
          decoration: BoxDecoration(
            color: PurchaseEntryColors.bodyPanel,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: PurchaseEntryColors.bodyBorder,
              width: 1.5,
            ),
            boxShadow: const [
              BoxShadow(
                color: PurchaseEntryColors.shadowLight,
                blurRadius: 8,
                offset: Offset(0, 2),
              ),
              BoxShadow(
                color: PurchaseEntryColors.shadowDark,
                blurRadius: 24,
                offset: Offset(0, 8),
              ),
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
                        _buildSummaryBoard(),
                        _panelDivider(),
                        _buildPaymentHub(),
                      ],
                    ),
                  ),
                ),
                _panelDivider(),
                _buildActionButtons(),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _panelDivider() => Container(
        height: 2,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              PurchaseEntryColors.purchaseAccent.withValues(alpha: 0.05),
              PurchaseEntryColors.bodyBorder,
              PurchaseEntryColors.purchaseAccent.withValues(alpha: 0.05),
            ],
          ),
        ),
      );
}
