import 'package:flutter/material.dart';

import '../../../../models/finance/cash_book/cash_book_enums.dart';
import '../../../../models/finance/expense/expense_entry_options.dart';

class ExpensePaymentModeSelector extends StatelessWidget {
  const ExpensePaymentModeSelector({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final PaymentMode selected;
  final ValueChanged<PaymentMode> onSelected;

  @override
  Widget build(BuildContext context) => Row(children: [
        for (final mode in expenseEntryPaymentModes) ...[
          if (mode != expenseEntryPaymentModes.first) const SizedBox(width: 8),
          Expanded(
            child: _PaymentOption(
              mode: mode,
              selected: selected == mode,
              onTap: () => onSelected(mode),
            ),
          ),
        ],
      ]);
}

class _PaymentOption extends StatelessWidget {
  const _PaymentOption({
    required this.mode,
    required this.selected,
    required this.onTap,
  });

  final PaymentMode mode;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (icon, accent, tint) = switch (mode) {
      PaymentMode.cash => (
          Icons.payments_outlined,
          const Color(0xFF9A6700),
          const Color(0xFFFFF1CF),
        ),
      PaymentMode.upi => (
          Icons.qr_code_2_rounded,
          const Color(0xFF1455A8),
          const Color(0xFFE8F1FF),
        ),
      PaymentMode.bank => (
          Icons.account_balance_outlined,
          const Color(0xFF087663),
          const Color(0xFFE4F5EF),
        ),
      _ => throw StateError('Unsupported expense payment mode: $mode'),
    };
    return Semantics(
      button: true,
      selected: selected,
      label: mode.displayLabel,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: ValueKey('expense-payment-${mode.name}'),
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            height: 64,
            decoration: BoxDecoration(
              color: selected ? tint : Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: selected ? accent : const Color(0xFFD9DFE8),
                width: selected ? 1.5 : 1,
              ),
              boxShadow: selected
                  ? [
                      BoxShadow(
                        color: accent.withValues(alpha: 0.12),
                        blurRadius: 9,
                        offset: const Offset(0, 3),
                      ),
                    ]
                  : null,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: accent, size: 20),
                const SizedBox(height: 4),
                Text(
                  mode.displayLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: selected ? accent : const Color(0xFF111827),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
