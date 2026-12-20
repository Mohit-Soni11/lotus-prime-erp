part of 'expense_entry_dialog.dart';

// â”€â”€ Amount Field â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

class _AmountField extends StatelessWidget {
  final ExpenseController ctrl;
  const _AmountField({required this.ctrl});

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: ctrl.amountCtrl,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      autofocus: true,
      style: ExpenseStyles.amountInput,
      decoration: InputDecoration(
        hintText: ExpenseStrings.amountHint,
        hintStyle:
            ExpenseStyles.amountInput.copyWith(color: ExpenseColors.textMuted),
        prefix: Text('â‚¹  ',
            style: ExpenseStyles.amountInput
                .copyWith(color: ExpenseColors.moduleAccent)),
        filled: true,
        fillColor: ExpenseColors.moduleAccentLight,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: ExpenseColors.moduleAccent),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
              color: ExpenseColors.moduleAccent.withValues(alpha: 0.4)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide:
              const BorderSide(color: ExpenseColors.moduleAccent, width: 1.5),
        ),
      ),
    );
  }
}

// â”€â”€ Category Dropdown â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

class _CategoryDropdown extends StatelessWidget {
  final ExpenseController ctrl;
  final bool isSelected;
  final ValueChanged<ExpenseCategory> onSelected;

  const _CategoryDropdown({
    required this.ctrl,
    required this.isSelected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: ExpenseColors.searchBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: ExpenseColors.searchBorder),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<ExpenseCategory>(
          value: isSelected ? ctrl.entryCategory : null,
          hint: const Text('Select a category'),
          isExpanded: true,
          style: ExpenseStyles.labelPrimary,
          dropdownColor: ExpenseColors.bodyPanel,
          items: ExpenseCategory.values.map((cat) {
            final isOther = cat == ExpenseCategory.otherExpense;
            return DropdownMenuItem(
              value: cat,
              child: Row(children: [
                if (isOther) ...[
                  const Icon(ExpenseIcons.edit,
                      size: 14, color: ExpenseColors.moduleAccent),
                  const SizedBox(width: 6),
                ],
                Text(cat.displayLabel, style: ExpenseStyles.labelPrimary),
              ]),
            );
          }).toList(),
          onChanged: (val) {
            if (val != null) onSelected(val);
          },
        ),
      ),
    );
  }
}

// â”€â”€ Custom Label Field â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

class _CustomLabelField extends StatelessWidget {
  final ExpenseController ctrl;
  const _CustomLabelField({required this.ctrl});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOutCubic,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              width: 4,
              height: 4,
              decoration: const BoxDecoration(
                  color: ExpenseColors.moduleAccent, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
            Text('Specify Category *',
                style: ExpenseStyles.labelSecondary
                    .copyWith(color: ExpenseColors.moduleAccent)),
          ]),
          const SizedBox(height: 6),
          TextField(
            controller: ctrl.customLabelCtrl,
            style: ExpenseStyles.inputText,
            decoration: InputDecoration(
              hintText: 'e.g. Temple Donation, Tool Purchase, Medicalâ€¦',
              hintStyle: ExpenseStyles.labelMuted,
              filled: true,
              fillColor: ExpenseColors.moduleAccentLight,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: ExpenseColors.moduleAccent),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(
                    color: ExpenseColors.moduleAccent.withValues(alpha: 0.4)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(
                    color: ExpenseColors.moduleAccent, width: 1.5),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// â”€â”€ Payment Mode Chips â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

class _PaymentModeChips extends StatelessWidget {
  final ExpenseController ctrl;
  final bool isSelected;
  final ValueChanged<PaymentMode> onSelected;

  const _PaymentModeChips({
    required this.ctrl,
    required this.isSelected,
    required this.onSelected,
  });

  IconData _modeIcon(PaymentMode mode) => switch (mode) {
        PaymentMode.cash => ExpenseIcons.cash,
        PaymentMode.upi => ExpenseIcons.upi,
        PaymentMode.card => ExpenseIcons.card,
        PaymentMode.bank => ExpenseIcons.bank,
        PaymentMode.cheque => ExpenseIcons.cheque,
      };

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: PaymentMode.values.map((mode) {
        final isActive = isSelected && ctrl.entryMode == mode;
        return GestureDetector(
          onTap: () => onSelected(mode),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: isActive
                  ? ExpenseColors.moduleAccentLight
                  : ExpenseColors.summaryChipBg,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: isActive
                    ? ExpenseColors.moduleAccent.withValues(alpha: 0.5)
                    : ExpenseColors.bodyBorder,
              ),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(_modeIcon(mode),
                  size: 14,
                  color: isActive
                      ? ExpenseColors.moduleAccent
                      : ExpenseColors.textSecondary),
              const SizedBox(width: 6),
              Text(mode.displayLabel,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                    color: isActive
                        ? ExpenseColors.moduleAccent
                        : ExpenseColors.textSecondary,
                  )),
            ]),
          ),
        );
      }).toList(),
    );
  }
}

// â”€â”€ Date Selector â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

class _DateSelector extends StatelessWidget {
  final ExpenseController ctrl;
  const _DateSelector({required this.ctrl});

  @override
  Widget build(BuildContext ctx) {
    return GestureDetector(
      onTap: () async {
        final picked = await showDatePicker(
          context: ctx,
          initialDate: ctrl.entryDate,
          firstDate: DateTime(2020),
          lastDate: DateTime.now(),
          builder: (_, child) => Theme(
            data: ThemeData.light().copyWith(
              colorScheme: const ColorScheme.light(
                primary: ExpenseColors.brandGold,
                onPrimary: Color(0xFF111827),
              ),
            ),
            child: child!,
          ),
        );
        if (picked != null) ctrl.setEntryDate(picked);
      },
      child: Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: ExpenseColors.searchBg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: ExpenseColors.searchBorder),
        ),
        child: Row(children: [
          const Icon(ExpenseIcons.calendar,
              size: 16, color: ExpenseColors.textSecondary),
          const SizedBox(width: 10),
          Text(
            DateFormat('d MMMM yyyy').format(ctrl.entryDate),
            style: ExpenseStyles.labelPrimary,
          ),
          const Spacer(),
          const Icon(Icons.arrow_drop_down_rounded,
              color: ExpenseColors.textMuted),
        ]),
      ),
    );
  }
}

// â”€â”€ Save Button â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

class _SaveButton extends StatelessWidget {
  final ExpenseController ctrl;
  final BuildContext context;
  final bool selectionsConfirmed;

  const _SaveButton({
    required this.ctrl,
    required this.context,
    required this.selectionsConfirmed,
  });

  @override
  Widget build(BuildContext ctx) {
    final isDisabled = !selectionsConfirmed ||
        (ctrl.entryMode != PaymentMode.cash &&
            ctrl.entryBankAccountId == null) ||
        (ctrl.entryNeedsCustomLabel &&
            ctrl.customLabelCtrl.text.trim().isEmpty);

    return GestureDetector(
      onTap: (ctrl.isSaving || isDisabled)
          ? null
          : () async {
              final ok = await ctrl.saveExpense();
              if (ok && ctx.mounted) {
                Navigator.pop(ctx);
                AppFeedback.show(
                  ctx,
                  type: AppFeedbackType.success,
                  message: ExpenseStrings.saveSuccess,
                  duration: const Duration(seconds: 2),
                );
              } else if (!ok && ctx.mounted) {
                AppFeedback.show(
                  ctx,
                  type: AppFeedbackType.error,
                  message: ExpenseStrings.saveFailed,
                  duration: const Duration(seconds: 2),
                );
              }
            },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        height: 48,
        decoration: BoxDecoration(
          color: (ctrl.isSaving || isDisabled)
              ? ExpenseColors.moduleAccent.withValues(alpha: 0.5)
              : ExpenseColors.moduleAccent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Center(
          child: ctrl.isSaving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.white),
                )
              : const Text(
                  ExpenseStrings.saveExpense,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
        ),
      ),
    );
  }
}

// â”€â”€ Shared Helpers â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

class _FieldLabel extends StatelessWidget {
  final String text;
  const _FieldLabel(this.text);

  @override
  Widget build(BuildContext context) =>
      Text(text, style: ExpenseStyles.labelSecondary);
}

class _InputField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final int maxLines;

  const _InputField({
    required this.controller,
    required this.hint,
    this.maxLines = 1,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      style: ExpenseStyles.inputText,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: ExpenseStyles.labelMuted,
        filled: true,
        fillColor: ExpenseColors.searchBg,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: ExpenseColors.searchBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: ExpenseColors.searchBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide:
              const BorderSide(color: ExpenseColors.moduleAccent, width: 1.5),
        ),
      ),
    );
  }
}
