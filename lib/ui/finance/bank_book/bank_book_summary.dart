import 'package:flutter/material.dart';

import '../../../logic/finance/bank_book/bank_book_controller.dart';
import '../../../models/finance/bank_book/bank_account_model.dart';
import '../../../theme/finance/bank_book/bank_book_theme.dart';
import 'bank_book_insight_components.dart';
import 'bank_book_unassigned_movements.dart';

class BankBookSummaryView extends StatelessWidget {
  const BankBookSummaryView({super.key, required this.controller});
  final BankBookController controller;

  @override
  Widget build(BuildContext context) {
    final accounts = [...controller.accounts]..sort((a, b) {
        final first = controller.movementForAccount(a.id);
        final second = controller.movementForAccount(b.id);
        return (second.credits + second.debits)
            .compareTo(first.credits + first.debits);
      });
    final volume = controller.portfolioCredits + controller.portfolioDebits;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const Text('Bank Portfolio',
          style: TextStyle(
              color: bankBookInk, fontSize: 20, fontWeight: FontWeight.w900)),
      const SizedBox(height: 4),
      Text('${controller.activeDateLabel} · ${accounts.length} active accounts',
          style: const TextStyle(
              color: bankBookInk, fontSize: 13, fontWeight: FontWeight.w700)),
      const SizedBox(height: 15),
      LayoutBuilder(builder: (context, constraints) {
        final columns = constraints.maxWidth >= 750
            ? 3
            : constraints.maxWidth >= 500
                ? 2
                : 1;
        final width = (constraints.maxWidth - (columns - 1) * 10) / columns;
        return Wrap(spacing: 10, runSpacing: 10, children: [
          SizedBox(
              width: width,
              child: BankBookMetricTile(
                  label: 'Available Bank Balance',
                  value: BankAccountModel.formatAmount(
                      controller.totalAvailableBalance),
                  icon: Icons.account_balance_wallet_rounded,
                  highlighted: true,
                  caption: 'Across ${accounts.length} active accounts')),
          SizedBox(
              width: width,
              child: BankBookMetricTile(
                  label: 'Period Credits',
                  value: BankAccountModel.formatAmount(
                      controller.portfolioCredits),
                  icon: Icons.south_rounded,
                  accent: BankBookColors.creditAccent,
                  caption: controller.activeDateLabel)),
          SizedBox(
              width: width,
              child: BankBookMetricTile(
                  label: 'Period Debits',
                  value:
                      BankAccountModel.formatAmount(controller.portfolioDebits),
                  icon: Icons.north_rounded,
                  accent: BankBookColors.debitAccent,
                  caption: controller.activeDateLabel)),
        ]);
      }),
      const SizedBox(height: 12),
      BankBookInsightSection(
          title: 'Account Performance',
          subtitle: 'Live balances and movement from recorded transactions',
          child: accounts.isEmpty
              ? const Text('No active accounts in Shop Profile · Banking.',
                  style: TextStyle(
                      color: bankBookInk, fontWeight: FontWeight.w700))
              : Column(children: [
                  for (var index = 0; index < accounts.length; index++) ...[
                    _AccountPerformanceRow(
                      account: accounts[index],
                      controller: controller,
                      share: volume == 0
                          ? 0
                          : (controller
                                      .movementForAccount(accounts[index].id)
                                      .credits +
                                  controller
                                      .movementForAccount(accounts[index].id)
                                      .debits) /
                              volume,
                      rank: index + 1,
                    ),
                    if (index < accounts.length - 1)
                      const Divider(
                          height: 22, color: BankBookColors.bodyBorder),
                  ],
                ])),
      if (accounts.isNotEmpty && volume > 0) ...[
        const SizedBox(height: 12),
        BankBookInsightSection(
            title: 'Most Active Bank',
            subtitle:
                'Highest combined credits and debits in the selected period',
            child: Row(children: [
              const Icon(Icons.trending_up_rounded,
                  color: bankBookGold, size: 26),
              const SizedBox(width: 10),
              Expanded(
                  child: Text(
                      '${accounts.first.bankName} · ${accounts.first.accountName}',
                      style: const TextStyle(
                          color: bankBookInk,
                          fontSize: 16,
                          fontWeight: FontWeight.w900))),
              Text(
                  BankAccountModel.formatAmount(controller
                          .movementForAccount(accounts.first.id)
                          .credits +
                      controller.movementForAccount(accounts.first.id).debits),
                  style: const TextStyle(
                      color: bankBookInk,
                      fontSize: 17,
                      fontWeight: FontWeight.w900)),
            ])),
      ],
      if (controller.unassignedMovements.isNotEmpty) ...[
        const SizedBox(height: 12),
        BankBookUnassignedMovements(controller: controller),
      ],
    ]);
  }
}

class _AccountPerformanceRow extends StatelessWidget {
  const _AccountPerformanceRow(
      {required this.account,
      required this.controller,
      required this.share,
      required this.rank});

  final BankAccountModel account;
  final BankBookController controller;
  final double share;
  final int rank;

  @override
  Widget build(BuildContext context) {
    final movement = controller.movementForAccount(account.id);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
                color: const Color(0xFFFFF2CC),
                borderRadius: BorderRadius.circular(9)),
            child: Text('$rank',
                style: const TextStyle(
                    color: bankBookInk,
                    fontSize: 13,
                    fontWeight: FontWeight.w900))),
        const SizedBox(width: 10),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${account.bankName} · ${account.accountName}',
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  color: bankBookInk,
                  fontSize: 14,
                  fontWeight: FontWeight.w900)),
          Text(
              '${account.holderName?.isNotEmpty == true ? account.holderName : account.accountName}  ·  ${account.accountNumberMasked}',
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  color: bankBookInk,
                  fontSize: 12,
                  fontWeight: FontWeight.w700)),
        ])),
        const SizedBox(width: 8),
        Text(account.currentBalanceFormatted,
            style: const TextStyle(
                color: bankBookInk, fontSize: 16, fontWeight: FontWeight.w900)),
      ]),
      const SizedBox(height: 9),
      ClipRRect(
          borderRadius: BorderRadius.circular(5),
          child: LinearProgressIndicator(
              value: share.clamp(0.0, 1.0),
              minHeight: 7,
              backgroundColor: BankBookColors.bodyBg,
              valueColor: const AlwaysStoppedAnimation<Color>(bankBookGold))),
      const SizedBox(height: 7),
      Wrap(spacing: 18, runSpacing: 4, children: [
        Text('Credits ${BankAccountModel.formatAmount(movement.credits)}',
            style: const TextStyle(
                color: bankBookInk, fontSize: 12, fontWeight: FontWeight.w800)),
        Text('Debits ${BankAccountModel.formatAmount(movement.debits)}',
            style: const TextStyle(
                color: bankBookInk, fontSize: 12, fontWeight: FontWeight.w800)),
        Text('${(share * 100).toStringAsFixed(1)}% of period movement',
            style: const TextStyle(
                color: bankBookInk, fontSize: 12, fontWeight: FontWeight.w800)),
      ]),
    ]);
  }
}
