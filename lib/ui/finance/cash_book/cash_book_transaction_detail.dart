part of 'cash_book_transaction_list.dart';

class _TxnDetailSheet extends StatelessWidget {
  final CashTransactionModel txn;
  final double? runningBalance;
  const _TxnDetailSheet({required this.txn, required this.runningBalance});

  @override
  Widget build(BuildContext context) {
    final isIncome = txn.isIncome;
    final color =
        isIncome ? CashBookColors.incomeAccent : CashBookColors.expenseAccent;

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Drag handle
          Center(
              child: Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: CashBookColors.divider,
              borderRadius: BorderRadius.circular(2),
            ),
          )),

          const SizedBox(height: 20),

          // Amount hero
          Center(
              child: Text(
            txn.signedAmountFormatted,
            style: CashBookStyles.amountHero.copyWith(color: color),
          )),

          const SizedBox(height: 4),

          Center(
              child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(txn.categoryLabel,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: color,
                )),
          )),

          const SizedBox(height: 24),

          _DetailRow('Transaction ID', txn.txnId),
          _DetailRow(
              'Date & Time', '${txn.dateFormatted}  ${txn.timeFormatted}'),
          _DetailRow('Payment Mode', txn.paymentMode.displayLabel),
          if (runningBalance != null)
            _DetailRow('Balance After',
                CashTransactionModel.formatAmount(runningBalance!)),
          if (txn.partyName != null) _DetailRow('Party', txn.partyName!),
          if (txn.description != null)
            _DetailRow('Description', txn.description!),
          if (txn.referenceId != null)
            _DetailRow('Reference', '${txn.referenceType}: ${txn.referenceId}'),
          _DetailRow('Source', txn.sourceLabel),

          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  const _DetailRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(label, style: CashBookStyles.labelSecondary),
          ),
          Expanded(
            child: Text(value, style: CashBookStyles.labelPrimary),
          ),
        ],
      ),
    );
  }
}

// â”€â”€ Auto Badge â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

class _AutoBadge extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: CashBookColors.autoBadgeBg,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(
            color: CashBookColors.autoBadgeText.withValues(alpha: 0.2)),
      ),
      child: const Row(children: [
        Icon(CashBookIcons.auto, size: 10, color: CashBookColors.autoBadgeText),
        SizedBox(width: 2),
        Text(CashBookStrings.autoLabel,
            style: TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w800,
              color: CashBookColors.autoBadgeText,
              letterSpacing: 0.5,
            )),
      ]),
    );
  }
}

// â”€â”€ Payment Mode Icon â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

class _PaymentModeIcon extends StatelessWidget {
  final PaymentMode mode;
  const _PaymentModeIcon({required this.mode});

  @override
  Widget build(BuildContext context) {
    final icon = switch (mode) {
      PaymentMode.cash => CashBookIcons.cash,
      PaymentMode.upi => CashBookIcons.upi,
      PaymentMode.card => CashBookIcons.card,
      PaymentMode.bank => CashBookIcons.bank,
      PaymentMode.cheque => CashBookIcons.cheque,
    };

    return Tooltip(
      message: mode.displayLabel,
      child: Icon(icon, size: 16, color: CashBookColors.textMuted),
    );
  }
}

// â”€â”€ Loading Shimmer â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
