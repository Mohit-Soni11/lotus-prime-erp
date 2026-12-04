import 'package:flutter/material.dart';
import '../../../logic/finance/cash_book/cash_book_dashboard_controller.dart';
import '../../../models/finance/cash_book/cash_book_summary_model.dart';
import 'cash_book_design.dart';
import 'cash_book_ledger.dart';

class CashBookReports extends StatelessWidget {
  const CashBookReports(
      {super.key, required this.controller, required this.onExport});
  final CashBookDashboardController controller;
  final ValueChanged<String> onExport;

  @override
  Widget build(BuildContext context) {
    final summary = controller.summary;
    return CashBookSurface(
        child: Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 12,
              children: [
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Period Cash Report',
                      style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w900,
                          color: CashBookDesign.ink)),
                  Text(controller.periodLabel,
                      style: const TextStyle(
                          color: CashBookDesign.ink,
                          fontWeight: FontWeight.w700)),
                ]),
                CashBookExportButton(
                    enabled: !controller.loading, onExport: onExport),
              ]),
          const SizedBox(height: 18),
          _reportLine('Opening Cash', summary.openingBalance),
          _reportLine('Cash In', summary.totalIncome),
          _reportLine('Cash Out', summary.totalExpense),
          const Divider(height: 24),
          _reportLine('Closing Cash', summary.closingBalance, strong: true),
          _reportLine('Net Movement', summary.netFlow),
          _reportLine('Transactions', summary.totalTransactions.toDouble(),
              count: true),
          const SizedBox(height: 18),
          const Text('CASH IN BY CATEGORY',
              style: TextStyle(
                  color: CashBookDesign.ink, fontWeight: FontWeight.w900)),
          _breakdown(summary.incomeBreakdown),
          const SizedBox(height: 16),
          const Text('CASH OUT BY CATEGORY',
              style: TextStyle(
                  color: CashBookDesign.ink, fontWeight: FontWeight.w900)),
          _breakdown(summary.expenseBreakdown),
        ],
      ),
    ));
  }
}

class CashBookSummaryView extends StatelessWidget {
  const CashBookSummaryView({super.key, required this.controller});
  final CashBookDashboardController controller;

  @override
  Widget build(BuildContext context) {
    final summary = controller.summary;
    final total = summary.totalIncome + summary.totalExpense;
    return CashBookSurface(
        child: Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('${controller.periodLabel} · Cash Summary',
              style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                  color: CashBookDesign.ink)),
          const SizedBox(height: 16),
          _reportLine('Opening Cash', summary.openingBalance),
          _reportLine('Cash In', summary.totalIncome),
          _reportLine('Cash Out', summary.totalExpense),
          const Divider(height: 24),
          _reportLine('Closing Cash', summary.closingBalance, strong: true),
          const SizedBox(height: 18),
          _ShareBar(
              label: 'Cash In Share',
              value: summary.totalIncome,
              total: total,
              color: CashBookDesign.green),
          const SizedBox(height: 12),
          _ShareBar(
              label: 'Cash Out Share',
              value: summary.totalExpense,
              total: total,
              color: CashBookDesign.red),
          const SizedBox(height: 20),
          Text(
              '${summary.incomeCount} cash receipts · ${summary.expenseCount} cash payments',
              style: const TextStyle(
                  color: CashBookDesign.ink, fontWeight: FontWeight.w700)),
        ],
      ),
    ));
  }
}

Widget _reportLine(String label, double value,
        {bool strong = false, bool count = false}) =>
    Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(children: [
        Expanded(
            child: Text(label,
                style: TextStyle(
                    fontSize: strong ? 16 : 13,
                    color: CashBookDesign.ink,
                    fontWeight: strong ? FontWeight.w900 : FontWeight.w700))),
        Text(count ? value.toInt().toString() : CashBookDesign.money(value),
            style: TextStyle(
                fontSize: strong ? 20 : 14,
                color: CashBookDesign.ink,
                fontWeight: strong ? FontWeight.w900 : FontWeight.w800)),
      ]),
    );

Widget _breakdown(List<CategoryBreakdownItem> items) => items.isEmpty
    ? const Padding(
        padding: EdgeInsets.only(top: 10),
        child: Text('No transactions in this category.'))
    : Column(children: [
        for (final item in items) _reportLine(item.label, item.amount),
      ]);

class _ShareBar extends StatelessWidget {
  const _ShareBar(
      {required this.label,
      required this.value,
      required this.total,
      required this.color});
  final String label;
  final double value;
  final double total;
  final Color color;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            Expanded(
                child: Text(label,
                    style: const TextStyle(
                        color: CashBookDesign.ink,
                        fontWeight: FontWeight.w800))),
            Text(
                total <= 0
                    ? '0%'
                    : '${(value / total * 100).toStringAsFixed(1)}%',
                style: const TextStyle(
                    color: CashBookDesign.ink, fontWeight: FontWeight.w800)),
          ]),
          const SizedBox(height: 5),
          ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                  value: total <= 0 ? 0 : value / total,
                  minHeight: 9,
                  color: color,
                  backgroundColor: CashBookDesign.border)),
        ],
      );
}
