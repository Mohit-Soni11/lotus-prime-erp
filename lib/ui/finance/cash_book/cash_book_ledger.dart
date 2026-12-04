import 'package:flutter/material.dart';

import '../../../logic/finance/cash_book/cash_book_dashboard_controller.dart';
import '../../../models/finance/cash_book/cash_transaction_model.dart';
import 'cash_book_design.dart';
import 'cash_book_source_navigation.dart';

class CashBookExportButton extends StatelessWidget {
  const CashBookExportButton(
      {super.key, required this.onExport, required this.enabled});
  final ValueChanged<String> onExport;
  final bool enabled;

  @override
  Widget build(BuildContext context) => PopupMenuButton<String>(
        enabled: enabled,
        tooltip: 'Export Cash Book',
        onSelected: onExport,
        itemBuilder: (_) => const [
          PopupMenuItem(value: 'csv', child: Text('Download CSV')),
          PopupMenuItem(value: 'pdf', child: Text('Print / Save PDF')),
        ],
        child: Container(
          height: 42,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
              color: const Color(0xFFFFF8E6),
              border: Border.all(color: CashBookDesign.gold),
              borderRadius: BorderRadius.circular(10)),
          child: const Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.download_rounded, size: 19, color: CashBookDesign.ink),
            SizedBox(width: 8),
            Text('Export',
                style: TextStyle(
                    color: CashBookDesign.ink, fontWeight: FontWeight.w800)),
          ]),
        ),
      );
}

class CashBookLedger extends StatefulWidget {
  const CashBookLedger(
      {super.key, required this.controller, required this.onExport});
  final CashBookDashboardController controller;
  final ValueChanged<String> onExport;

  @override
  State<CashBookLedger> createState() => _CashBookLedgerState();
}

class _CashBookLedgerState extends State<CashBookLedger> {
  static const _pageSize = 20;
  int _page = 0;

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final transactions = controller.transactions;
    final pageCount = (transactions.length / _pageSize).ceil();
    final page = pageCount == 0 ? 0 : _page.clamp(0, pageCount - 1);
    final visible = transactions
        .skip(page * _pageSize)
        .take(_pageSize)
        .toList(growable: false);
    return CashBookSurface(
        child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
            padding: const EdgeInsets.all(15),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 10,
              children: [
                Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      SizedBox(
                          width: 310,
                          child: TextField(
                            onChanged: (value) {
                              controller.setSearch(value);
                              setState(() => _page = 0);
                            },
                            style: const TextStyle(color: CashBookDesign.ink),
                            decoration: const InputDecoration(
                                isDense: true,
                                prefixIcon: Icon(Icons.search_rounded),
                                hintText: 'Search name, source or reference'),
                          )),
                      for (final item in const [
                        (CashBookDirection.all, 'All'),
                        (CashBookDirection.cashIn, 'Cash In'),
                        (CashBookDirection.cashOut, 'Cash Out'),
                      ])
                        ChoiceChip(
                          selected: controller.direction == item.$1,
                          selectedColor: CashBookDesign.gold,
                          backgroundColor: Colors.white,
                          side: BorderSide(
                              color: controller.direction == item.$1
                                  ? CashBookDesign.gold
                                  : CashBookDesign.border),
                          label: Text(item.$2,
                              style: TextStyle(
                                  color: controller.direction == item.$1
                                      ? Colors.white
                                      : CashBookDesign.ink,
                                  fontWeight: FontWeight.w800)),
                          onSelected: (_) {
                            controller.setDirection(item.$1);
                            setState(() => _page = 0);
                          },
                        ),
                    ]),
                CashBookExportButton(
                    enabled: !controller.loading, onExport: widget.onExport),
              ],
            )),
        Padding(
            padding: const EdgeInsets.fromLTRB(15, 0, 15, 15),
            child: LayoutBuilder(builder: (context, constraints) {
              final width = constraints.maxWidth >= 700
                  ? (constraints.maxWidth - 20) / 3
                  : constraints.maxWidth;
              return Wrap(spacing: 10, runSpacing: 10, children: [
                SizedBox(
                    width: width,
                    child: CashBookMetric(
                        label: 'Total Cash In',
                        value: controller.summary.totalIncome,
                        icon: Icons.south_rounded,
                        accent: CashBookDesign.green)),
                SizedBox(
                    width: width,
                    child: CashBookMetric(
                        label: 'Total Cash Out',
                        value: controller.summary.totalExpense,
                        icon: Icons.north_rounded,
                        accent: CashBookDesign.red)),
                SizedBox(
                    width: width,
                    child: CashBookMetric(
                        label: 'Closing Cash',
                        value: controller.summary.closingBalance,
                        icon: Icons.savings_rounded,
                        accent: CashBookDesign.gold,
                        highlighted: true)),
              ]);
            })),
        const Divider(height: 1),
        if (controller.loading)
          const Padding(
              padding: EdgeInsets.all(40),
              child: Center(child: CircularProgressIndicator()))
        else if (visible.isEmpty)
          const Padding(
              padding: EdgeInsets.all(40),
              child: Center(
                  child: Text('No cash transactions in this selection.',
                      style: TextStyle(
                          color: CashBookDesign.ink,
                          fontWeight: FontWeight.w700))))
        else
          LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: ConstrainedBox(
                      constraints:
                          BoxConstraints(minWidth: constraints.maxWidth),
                      child: DataTable(
                        headingRowColor:
                            WidgetStateProperty.all(const Color(0xFF1F2937)),
                        headingTextStyle: const TextStyle(
                            color: Colors.white, fontWeight: FontWeight.w800),
                        dataTextStyle: const TextStyle(
                            color: CashBookDesign.ink,
                            fontWeight: FontWeight.w700),
                        dataRowMinHeight: 52,
                        dataRowMaxHeight: 58,
                        columns: const [
                          DataColumn(label: Text('No.')),
                          DataColumn(label: Text('Date')),
                          DataColumn(label: Text('Particulars')),
                          DataColumn(label: Text('Source')),
                          DataColumn(label: Text('Type')),
                          DataColumn(label: Text('Amount')),
                          DataColumn(label: Text('Balance')),
                          DataColumn(label: Text('Remarks')),
                          DataColumn(label: Text('Invoice')),
                        ],
                        rows: [
                          for (var index = 0; index < visible.length; index++)
                            _row(context, visible[index],
                                page * _pageSize + index + 1),
                        ],
                      ),
                    ),
                  )),
        Padding(
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
            child: Row(children: [
              Expanded(
                  child: Text(
                      transactions.isEmpty
                          ? '0 entries'
                          : '${page * _pageSize + 1}–${page * _pageSize + visible.length} of ${transactions.length}',
                      style: const TextStyle(
                          color: CashBookDesign.ink,
                          fontWeight: FontWeight.w700))),
              IconButton(
                  tooltip: 'Previous page',
                  onPressed:
                      page > 0 ? () => setState(() => _page = page - 1) : null,
                  icon: const Icon(Icons.chevron_left_rounded)),
              Text('${pageCount == 0 ? 0 : page + 1} / $pageCount',
                  style: const TextStyle(
                      color: CashBookDesign.ink, fontWeight: FontWeight.w800)),
              IconButton(
                  tooltip: 'Next page',
                  onPressed: page + 1 < pageCount
                      ? () => setState(() => _page = page + 1)
                      : null,
                  icon: const Icon(Icons.chevron_right_rounded)),
            ])),
      ],
    ));
  }

  DataRow _row(
      BuildContext context, CashTransactionModel transaction, int number) {
    final canProfile = transaction.partyName?.trim().isNotEmpty == true &&
        CashBookSourceNavigation.canOpen(transaction, profileOnly: true);
    final canSource = CashBookSourceNavigation.canOpen(transaction);
    final reference = CashBookSourceNavigation.documentLabel(transaction);
    final balance = widget.controller.runningBalances[transaction.id];
    final name = transaction.partyName?.trim().isNotEmpty == true
        ? transaction.partyName!.trim()
        : transaction.categoryLabel;
    return DataRow(cells: [
      DataCell(Text('$number')),
      DataCell(Text(transaction.dateFormatted)),
      DataCell(canProfile
          ? TextButton(
              onPressed: () => CashBookSourceNavigation.open(
                  context, transaction, profileOnly: true),
              child: Text(name,
                  style: const TextStyle(
                      color: CashBookDesign.ink, fontWeight: FontWeight.w800)))
          : Text(name)),
      DataCell(Text(transaction.sourceLabel)),
      DataCell(Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: transaction.isIncome
              ? const Color(0xFFECFDF5)
              : const Color(0xFFFEF2F2),
          borderRadius: BorderRadius.circular(9),
        ),
        child: Text(transaction.isIncome ? 'Cash In' : 'Cash Out',
            style: const TextStyle(
                color: CashBookDesign.ink,
                fontSize: 12,
                fontWeight: FontWeight.w800)),
      )),
      DataCell(Text(CashBookDesign.money(transaction.amount))),
      DataCell(Text(balance == null ? '—' : CashBookDesign.money(balance))),
      DataCell(Text(transaction.description?.trim().isNotEmpty == true
          ? transaction.description!.trim()
          : '—')),
      DataCell(canSource
          ? TextButton.icon(
              onPressed: () =>
                  CashBookSourceNavigation.open(context, transaction),
              style: TextButton.styleFrom(
                backgroundColor: const Color(0xFFFFF2CB),
                foregroundColor: CashBookDesign.ink,
                side: const BorderSide(color: Color(0xFFE2B73F)),
                textStyle: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    decoration: TextDecoration.underline),
              ),
              icon: const Icon(Icons.open_in_new_rounded, size: 15),
              label: Text(reference))
          : Text(reference)),
    ]);
  }
}
