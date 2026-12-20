// =============================================================================
// FILE        : expense_entry_dialog.dart
// MODULE      : Expense Entry
// LAYER       : UI
// DESCRIPTION : Slide-up animated dialog for adding a new expense entry.
//               ✅ All 12 expense categories with dropdown.
//               ✅ Custom label field for OTHER_EXPENSE category.
//               ✅ Payment mode selector chips.
//               ✅ Date picker (gold themed).
//               ✅ Save button disables until required fields filled.
//               ✅ ListenableBuilder — zero setState inside dialog body.
// =============================================================================

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../logic/finance/expense/expense_controller.dart';
import '../../../features/finance/stock_funding/presentation/stock_funding_form.dart';
import '../../../models/finance/cash_book/cash_book_enums.dart';
import '../../../models/finance/expense/expense_draft.dart';
import '../../../theme/finance/expense/expense_theme.dart';
import '../../shared/active_bank_account_picker.dart';
import 'dashboard/expense_dashboard_tokens.dart';
import 'package:lotus_erp/core/feedback/app_feedback.dart';
part 'expense_entry_dialog_fields.dart';

class ExpenseEntryDialog extends StatefulWidget {
  final ExpenseController ctrl;
  final double? initialAmount;
  final ExpenseDraft? initialDraft;

  const ExpenseEntryDialog({
    super.key,
    required this.ctrl,
    this.initialAmount,
    this.initialDraft,
  });

  @override
  State<ExpenseEntryDialog> createState() => _ExpenseEntryDialogState();
}

class _ExpenseEntryDialogState extends State<ExpenseEntryDialog>
    with SingleTickerProviderStateMixin {
  late AnimationController _slideCtrl;
  late Animation<Offset> _slideAnim;
  late Animation<double> _fadeAnim;
  late bool _categoryConfirmed;
  late bool _modeConfirmed;

  @override
  void initState() {
    super.initState();
    widget.ctrl.resetEntryForm();
    final amount = widget.initialDraft?.amount ?? widget.initialAmount;
    final isDraft = amount != null && amount.isFinite && amount > 0;
    _categoryConfirmed = !isDraft;
    _modeConfirmed = !isDraft || widget.initialDraft != null;
    if (isDraft) {
      widget.ctrl.amountCtrl.text = amount.toStringAsFixed(2);
    }
    if (widget.initialDraft case final draft?) {
      widget.ctrl.setEntryMode(draft.paymentMode);
      widget.ctrl.setEntryDate(draft.date);
    }
    _slideCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
    );
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 1),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _slideCtrl, curve: Curves.easeOutCubic));
    _fadeAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _slideCtrl, curve: Curves.easeOut),
    );
    _slideCtrl.forward();
  }

  @override
  void dispose() {
    _slideCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fadeAnim,
      child: SlideTransition(
        position: _slideAnim,
        child: Dialog(
          backgroundColor: Colors.transparent,
          insetPadding:
              const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
          child: Container(
            width: 540,
            decoration: BoxDecoration(
              color: ExpenseColors.bodyPanel,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: ExpenseColors.cardBorderLight),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.15),
                  blurRadius: 32,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: ListenableBuilder(
              listenable: widget.ctrl,
              builder: (_, __) => _buildContent(),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildContent() {
    final ctrl = widget.ctrl;

    if (_categoryConfirmed &&
        ctrl.entryCategory == ExpenseCategory.purchasePayment) {
      return SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Add Stock Payment',
                style: ExpenseStyles.labelPrimary.copyWith(fontSize: 18)),
            const SizedBox(height: 16),
            Theme(
              data: ExpenseDashboardTokens.lightTheme(Theme.of(context)),
              child: DefaultTextStyle.merge(
                style: ExpenseDashboardTokens.body(14),
                child: StockFundingForm(
                  initialDate: ctrl.entryDate,
                  initialAmount: double.tryParse(ctrl.amountCtrl.text),
                  onCancel: () => setState(() {
                    ctrl.setEntryCategory(ExpenseCategory.shopRent);
                  }),
                  onSaved: () => Navigator.of(context).pop(),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── Dialog Header ─────────────────────────────────────────────
          Row(children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: ExpenseColors.moduleAccentLight,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                ExpenseIcons.expense,
                size: 20,
                color: ExpenseColors.moduleAccent,
              ),
            ),
            const SizedBox(width: 12),
            Text(ExpenseStrings.addExpense,
                style: ExpenseStyles.labelPrimary.copyWith(fontSize: 16)),
            const Spacer(),
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: ExpenseColors.summaryChipBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(ExpenseIcons.close,
                    size: 16, color: ExpenseColors.textSecondary),
              ),
            ),
          ]),

          const SizedBox(height: 24),

          // ── Amount ────────────────────────────────────────────────────
          const _FieldLabel(ExpenseStrings.amount),
          const SizedBox(height: 6),
          _AmountField(ctrl: ctrl),

          const SizedBox(height: 16),

          // ── Category ──────────────────────────────────────────────────
          const _FieldLabel(ExpenseStrings.category),
          const SizedBox(height: 6),
          _CategoryDropdown(
            ctrl: ctrl,
            isSelected: _categoryConfirmed,
            onSelected: (category) {
              ctrl.setEntryCategory(category);
              setState(() => _categoryConfirmed = true);
            },
          ),

          // ── Custom Label (only for OTHER_EXPENSE) ─────────────────────
          if (ctrl.entryNeedsCustomLabel) ...[
            const SizedBox(height: 10),
            _CustomLabelField(ctrl: ctrl),
          ],

          const SizedBox(height: 16),

          // ── Payment Mode ──────────────────────────────────────────────
          const _FieldLabel(ExpenseStrings.paymentMode),
          const SizedBox(height: 8),
          _PaymentModeChips(
            ctrl: ctrl,
            isSelected: _modeConfirmed,
            onSelected: (mode) {
              ctrl.setEntryMode(mode);
              setState(() => _modeConfirmed = true);
            },
          ),
          if (ctrl.entryMode != PaymentMode.cash) ...[
            const SizedBox(height: 12),
            ActiveBankAccountPicker(
              selectedId: ctrl.entryBankAccountId,
              onSelected: ctrl.setEntryBankAccount,
            ),
          ],
          const SizedBox(height: 16),

          // ── Date ──────────────────────────────────────────────────────
          const _FieldLabel(ExpenseStrings.date),
          const SizedBox(height: 6),
          _DateSelector(ctrl: ctrl),

          const SizedBox(height: 16),

          // ── Vendor / Party Name ───────────────────────────────────────
          const _FieldLabel(ExpenseStrings.partyName),
          const SizedBox(height: 6),
          _InputField(
            controller: ctrl.partyNameCtrl,
            hint: ExpenseStrings.partyHint,
          ),

          const SizedBox(height: 16),

          // ── Description ───────────────────────────────────────────────
          const _FieldLabel(ExpenseStrings.description),
          const SizedBox(height: 6),
          _InputField(
            controller: ctrl.descriptionCtrl,
            hint: ExpenseStrings.descriptionHint,
            maxLines: 2,
          ),

          const SizedBox(height: 24),

          // ── Action Buttons ────────────────────────────────────────────
          Row(children: [
            Expanded(
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  side: const BorderSide(color: ExpenseColors.bodyBorder),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                  foregroundColor: ExpenseColors.textSecondary,
                ),
                onPressed: () => Navigator.pop(context),
                child: Text(ExpenseStrings.cancel,
                    style: ExpenseStyles.labelSecondary),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: _SaveButton(
                ctrl: ctrl,
                context: context,
                selectionsConfirmed: _categoryConfirmed && _modeConfirmed,
              ),
            ),
          ]),
        ],
      ),
    );
  }
}
