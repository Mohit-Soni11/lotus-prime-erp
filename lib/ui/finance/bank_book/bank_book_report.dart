import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../logic/finance/bank_book/bank_book_controller.dart';
import '../../../models/finance/bank_book/bank_account_model.dart';
import '../../../models/finance/bank_book/bank_book_enums.dart';
import '../../../models/finance/bank_book/bank_book_summary_model.dart';
import '../../../theme/finance/bank_book/bank_book_theme.dart';
import 'bank_book_insight_components.dart';

class BankBookReport extends StatelessWidget {
  const BankBookReport(
      {super.key, required this.controller, required this.onExport});

  final BankBookController controller;
  final ValueChanged<String> onExport;

  @override
  Widget build(BuildContext context) {
    final summary = controller.summary;
    final transactions = controller.periodTransactions;
    final modeTotals = <BankPaymentMode, double>{};
    final modeCounts = <BankPaymentMode, int>{};
    for (final transaction in transactions) {
      modeTotals.update(
          transaction.paymentMode, (value) => value + transaction.amount,
          ifAbsent: () => transaction.amount);
      modeCounts.update(transaction.paymentMode, (value) => value + 1,
          ifAbsent: () => 1);
    }
    final modes = modeTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final totalModeVolume = modeTotals.values.fold<double>(0, (a, b) => a + b);
    final accountMovements = controller.selectedAccount == null
        ? controller.accounts
        : [controller.selectedAccount!];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${controller.activeDateLabel} Financial Report',
              style: const TextStyle(
                  color: bankBookInk,
                  fontSize: 20,
                  fontWeight: FontWeight.w900)),
          const SizedBox(height: 4),
          Text(
              controller.selectedAccount == null
                  ? 'All active bank accounts'
                  : '${controller.selectedAccount!.bankName} · ${controller.selectedAccount!.accountNumberMasked}',
              style: const TextStyle(
                  color: bankBookInk,
                  fontSize: 13,
                  fontWeight: FontWeight.w700)),
        ])),
        BankBookExportButton(
            enabled: controller.exportData != null, onExport: onExport),
      ]),
      const SizedBox(height: 15),
      LayoutBuilder(builder: (context, constraints) {
        final columns = constraints.maxWidth >= 900
            ? 4
            : constraints.maxWidth >= 500
                ? 2
                : 1;
        final width = (constraints.maxWidth - (columns - 1) * 10) / columns;
        final cards = [
          BankBookMetricTile(
              label: 'Opening Balance',
              value: summary.openingBalanceStr,
              icon: Icons.account_balance_outlined,
              caption: 'At period start'),
          BankBookMetricTile(
              label: 'Total Credits',
              value: summary.totalCreditStr,
              icon: Icons.south_rounded,
              accent: BankBookColors.creditAccent,
              caption: '${summary.creditCount} entries'),
          BankBookMetricTile(
              label: 'Total Debits',
              value: summary.totalDebitStr,
              icon: Icons.north_rounded,
              accent: BankBookColors.debitAccent,
              caption: '${summary.debitCount} entries'),
          BankBookMetricTile(
              label: 'Closing Balance',
              value: summary.closingBalanceStr,
              icon: Icons.account_balance_wallet_rounded,
              caption: 'Opening + credits − debits',
              highlighted: true),
        ];
        return Wrap(spacing: 10, runSpacing: 10, children: [
          for (final card in cards) SizedBox(width: width, child: card),
        ]);
      }),
      if (summary.openingAdjustment.abs() > 0.005) ...[
        const SizedBox(height: 10),
        Text(
            'New account opening balances in this period: '
            '${BankAccountModel.formatAmount(summary.openingAdjustment)}',
            style: const TextStyle(
                color: bankBookInk, fontSize: 13, fontWeight: FontWeight.w800)),
      ],
      const SizedBox(height: 16),
      LayoutBuilder(builder: (context, constraints) {
        final sideBySide = constraints.maxWidth >= 720;
        final width =
            sideBySide ? (constraints.maxWidth - 12) / 2 : constraints.maxWidth;
        return Wrap(spacing: 12, runSpacing: 12, children: [
          SizedBox(
              width: width,
              child: _sourceSection('Credit Sources', summary.creditBreakdown,
                  BankBookColors.creditAccent)),
          SizedBox(
              width: width,
              child: _sourceSection('Debit Uses', summary.debitBreakdown,
                  BankBookColors.debitAccent)),
        ]);
      }),
      const SizedBox(height: 12),
      BankBookInsightSection(
          title: 'Payment Channels',
          subtitle: 'Recorded movement by payment mode in this period',
          child: modes.isEmpty
              ? const Text('No digital payments in this period.',
                  style: TextStyle(
                      color: bankBookInk, fontWeight: FontWeight.w700))
              : Column(children: [
                  for (final entry in modes)
                    BankBookBreakdownRow(
                        label: entry.key.displayLabel,
                        amount: BankAccountModel.formatAmount(entry.value),
                        caption: '${modeCounts[entry.key]} transactions',
                        fraction: totalModeVolume == 0
                            ? 0
                            : entry.value / totalModeVolume,
                        color: bankBookGold),
                ])),
      if (accountMovements.length > 1) ...[
        const SizedBox(height: 12),
        BankBookInsightSection(
            title: 'Account Activity',
            subtitle: 'Credits and debits across active bank accounts',
            child: Column(children: [
              for (final account in accountMovements)
                BankBookBreakdownRow(
                    label: '${account.bankName} · ${account.accountName}',
                    amount: BankAccountModel.formatAmount(
                        controller.movementForAccount(account.id).credits +
                            controller.movementForAccount(account.id).debits),
                    caption:
                        'Credits ${BankAccountModel.formatAmount(controller.movementForAccount(account.id).credits)}'
                        '  ·  Debits ${BankAccountModel.formatAmount(controller.movementForAccount(account.id).debits)}',
                    fraction: _accountFraction(account.id),
                    color: bankBookGold),
            ])),
      ],
    ]);
  }

  double _accountFraction(int accountId) {
    final own = controller.movementForAccount(accountId);
    final total = controller.accounts.fold<double>(0, (sum, account) {
      final movement = controller.movementForAccount(account.id);
      return sum + movement.credits + movement.debits;
    });
    return total == 0 ? 0 : math.max(0, own.credits + own.debits) / total;
  }

  Widget _sourceSection(
      String title, List<BankCategoryBreakdownItem> items, Color color) {
    final total = items.fold<double>(0, (sum, item) => sum + item.amount);
    return BankBookInsightSection(
        title: title,
        subtitle:
            '${items.fold<int>(0, (sum, item) => sum + item.count)} transactions',
        child: items.isEmpty
            ? const Text('No entries in this period.',
                style:
                    TextStyle(color: bankBookInk, fontWeight: FontWeight.w700))
            : Column(children: [
                for (final item in items)
                  BankBookBreakdownRow(
                      label: item.label,
                      amount: item.amountFormatted,
                      caption: '${item.count} transactions',
                      fraction: total == 0 ? 0 : item.amount / total,
                      color: color),
              ]));
  }
}
