import 'package:flutter/material.dart';

import '../../../logic/finance/bank_book/bank_book_controller.dart';
import '../../../models/finance/bank_book/bank_account_model.dart';
import '../../../theme/finance/bank_book/bank_book_theme.dart';

class BankBookInsights extends StatelessWidget {
  const BankBookInsights({
    super.key,
    required this.controller,
    required this.isReport,
    required this.onExport,
  });

  final BankBookController controller;
  final bool isReport;
  final ValueChanged<String> onExport;

  @override
  Widget build(BuildContext context) {
    final accounts = [...controller.accounts]
      ..sort((a, b) => b.currentBalance.compareTo(a.currentBalance));
    final mostActive = [...controller.accounts]..sort((a, b) {
        final aMovement = controller.movementForAccount(a.id);
        final bMovement = controller.movementForAccount(b.id);
        return (bMovement.credits + bMovement.debits)
            .compareTo(aMovement.credits + aMovement.debits);
      });
    final summary = controller.summary;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: BankBookColors.bodyBorder),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(
              child: Text(
                  isReport
                      ? '${controller.activeDateLabel} · Bank Report'
                      : 'Bank Account Summary',
                  style: const TextStyle(
                      fontSize: 19, fontWeight: FontWeight.w800)),
            ),
            if (isReport)
              PopupMenuButton<String>(
                enabled: controller.exportData != null,
                onSelected: onExport,
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'csv', child: Text('Download CSV')),
                  PopupMenuItem(value: 'pdf', child: Text('Print / Save PDF')),
                ],
                child: const Chip(
                  avatar: Icon(Icons.download_rounded, size: 18),
                  label: Text('Export'),
                ),
              ),
          ]),
          const SizedBox(height: 12),
          Text(isReport
              ? 'Report for ${controller.selectedAccount?.bankName ?? 'all active banks'} in the selected period.'
              : 'Balances below come from recorded payments and opening balances.'),
          const SizedBox(height: 18),
          if (isReport) ...[
            _line('Opening balance', summary.openingBalanceStr),
            _line('Credits', summary.totalCreditStr),
            _line('Debits', summary.totalDebitStr),
            _line('Closing balance', summary.closingBalanceStr, bold: true),
            _line('Transactions', '${summary.totalTransactions}'),
            const SizedBox(height: 16),
            const Text('Credit sources',
                style: TextStyle(fontWeight: FontWeight.w800)),
            for (final item in summary.creditBreakdown)
              _line(item.label, item.amountFormatted),
            const SizedBox(height: 12),
            const Text('Debit sources',
                style: TextStyle(fontWeight: FontWeight.w800)),
            for (final item in summary.debitBreakdown)
              _line(item.label, item.amountFormatted),
          ] else ...[
            _line('Active accounts', '${accounts.length}'),
            _line('Total available balance',
                BankAccountModel.formatAmount(controller.totalAvailableBalance),
                bold: true),
            _line('Period credits',
                BankAccountModel.formatAmount(controller.portfolioCredits)),
            _line('Period debits',
                BankAccountModel.formatAmount(controller.portfolioDebits)),
            for (final account in accounts) ...[
              _line(
                '${account.bankName} · ${account.holderName?.isNotEmpty == true ? account.holderName : account.accountName}',
                account.currentBalanceFormatted,
              ),
              _line(
                '  Credits / debits',
                '${BankAccountModel.formatAmount(controller.movementForAccount(account.id).credits)} / ${BankAccountModel.formatAmount(controller.movementForAccount(account.id).debits)}',
              ),
            ],
            if (mostActive.isNotEmpty) ...[
              const SizedBox(height: 12),
              _line('Most activity this period', mostActive.first.bankName),
            ],
          ],
        ],
      ),
    );
  }

  Widget _line(String label, String value, {bool bold = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(children: [
          Expanded(
              child: Text(label,
                  style: TextStyle(fontWeight: bold ? FontWeight.w700 : null))),
          Text(value,
              style: TextStyle(
                  fontWeight: bold ? FontWeight.w900 : FontWeight.w600)),
        ]),
      );
}
