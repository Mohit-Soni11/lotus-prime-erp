import 'package:flutter/material.dart';

import '../../../logic/finance/bank_book/bank_book_controller.dart';
import '../../../models/finance/bank_book/bank_account_model.dart';
import '../../../models/finance/bank_book/bank_book_enums.dart';
import '../../../theme/finance/bank_book/bank_book_theme.dart';
import 'bank_book_source_navigation.dart';

class BankBookLedger extends StatefulWidget {
  const BankBookLedger({
    super.key,
    required this.controller,
    required this.reconciliationOnly,
    required this.onExport,
  });

  final BankBookController controller;
  final bool reconciliationOnly;
  final ValueChanged<String> onExport;

  @override
  State<BankBookLedger> createState() => _BankBookLedgerState();
}

class _BankBookLedgerState extends State<BankBookLedger> {
  int _page = 0;
  static const _pageSize = 20;

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final summary = controller.summary;
    final transactions = widget.reconciliationOnly
        ? controller.transactions.where((txn) => !txn.isReconciled).toList()
        : controller.transactions;
    final pageCount = (transactions.length / _pageSize).ceil();
    final currentPage = pageCount == 0 ? 0 : _page.clamp(0, pageCount - 1);
    final visible = transactions
        .skip(currentPage * _pageSize)
        .take(_pageSize)
        .toList(growable: false);
    final modes = <BankPaymentMode, double>{};
    for (final transaction in controller.transactions) {
      modes.update(
          transaction.paymentMode, (amount) => amount + transaction.amount,
          ifAbsent: () => transaction.amount);
    }

    return _surface(Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.all(15),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 14,
            runSpacing: 10,
            children: [
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (!widget.reconciliationOnly)
                    SizedBox(
                      width: 315,
                      child: TextField(
                        controller: controller.searchCtrl,
                        style:
                            const TextStyle(color: BankBookColors.textPrimary),
                        decoration: const InputDecoration(
                          isDense: true,
                          prefixIcon: Icon(Icons.search_rounded),
                          hintText: 'Search name, source or reference',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  if (!widget.reconciliationOnly)
                    for (final item in const [
                      (BankBookFilter.all, 'All'),
                      (BankBookFilter.creditOnly, 'Credits'),
                      (BankBookFilter.debitOnly, 'Debits'),
                    ])
                      ChoiceChip(
                        selected: controller.filter == item.$1,
                        selectedColor: const Color(0xFFB98600),
                        backgroundColor: Colors.white,
                        side: BorderSide(
                          color: controller.filter == item.$1
                              ? const Color(0xFFB98600)
                              : BankBookColors.bodyBorder,
                        ),
                        label: Text(item.$2,
                            style: TextStyle(
                                color: controller.filter == item.$1
                                    ? Colors.white
                                    : BankBookColors.textPrimary,
                                fontWeight: FontWeight.w700)),
                        onSelected: (_) {
                          controller.setFilter(item.$1);
                          setState(() => _page = 0);
                        },
                      ),
                ],
              ),
              PopupMenuButton<String>(
                enabled: controller.exportData != null,
                tooltip: 'Download or print the selected period',
                onSelected: widget.onExport,
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'csv', child: Text('Download CSV')),
                  PopupMenuItem(value: 'pdf', child: Text('Print / Save PDF')),
                ],
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF8E6),
                    border: Border.all(color: const Color(0xFFB98600)),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.download_rounded,
                        color: BankBookColors.textPrimary, size: 18),
                    SizedBox(width: 8),
                    Text('Export',
                        style: TextStyle(
                            color: BankBookColors.textPrimary,
                            fontWeight: FontWeight.w800)),
                  ]),
                ),
              ),
            ],
          ),
        ),
        if (modes.isNotEmpty && !widget.reconciliationOnly)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final entry in modes.entries)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF5F7FA),
                      border: Border.all(color: BankBookColors.bodyBorder),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Text(
                      '${entry.key.displayLabel} · ${BankAccountModel.formatAmount(entry.value)}',
                      style: const TextStyle(
                          color: BankBookColors.textPrimary,
                          fontWeight: FontWeight.w700,
                          fontSize: 12),
                    ),
                  ),
              ],
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(15, 0, 15, 14),
          child: LayoutBuilder(builder: (context, constraints) {
            final tileWidth = constraints.maxWidth >= 700
                ? (constraints.maxWidth - 20) / 3
                : constraints.maxWidth;
            return Wrap(spacing: 10, runSpacing: 10, children: [
              SizedBox(
                width: tileWidth,
                child: _SummaryTile(
                  label: 'Total Credits',
                  amount: summary.totalCreditStr,
                  icon: Icons.south_rounded,
                  accent: BankBookColors.creditAccent,
                ),
              ),
              SizedBox(
                width: tileWidth,
                child: _SummaryTile(
                  label: 'Total Debits',
                  amount: summary.totalDebitStr,
                  icon: Icons.north_rounded,
                  accent: BankBookColors.debitAccent,
                ),
              ),
              SizedBox(
                width: tileWidth,
                child: _SummaryTile(
                  label: 'Closing Balance',
                  amount: summary.closingBalanceStr,
                  icon: Icons.account_balance_wallet_rounded,
                  accent: const Color(0xFFB98600),
                ),
              ),
            ]);
          }),
        ),
        const Divider(height: 1),
        if (controller.isLoading)
          const Padding(
            padding: EdgeInsets.all(36),
            child: Center(child: CircularProgressIndicator()),
          )
        else ...[
          LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: ConstrainedBox(
                constraints: BoxConstraints(minWidth: constraints.maxWidth),
                child: DataTable(
                  headingRowColor:
                      WidgetStateProperty.all(BankBookColors.shellPanel),
                  dataRowMinHeight: 53,
                  dataRowMaxHeight: 60,
                  columns: [
                    for (final title in [
                      'No.',
                      'Date',
                      if (controller.selectedAccount == null) 'Bank',
                      'Name',
                      'Source',
                      'Payment Mode',
                      'Type',
                      'Amount',
                      'Invoice'
                    ])
                      DataColumn(
                        label: Text(title,
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700)),
                      ),
                  ],
                  rows: [
                    for (var index = 0; index < visible.length; index++)
                      _row(context, visible[index],
                          currentPage * _pageSize + index + 1),
                  ],
                ),
              ),
            ),
          ),
          if (transactions.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 38),
              child: Column(children: [
                const Icon(Icons.receipt_long_outlined,
                    size: 30, color: Color(0xFF64748B)),
                const SizedBox(height: 8),
                Text(
                    widget.reconciliationOnly
                        ? 'No unreconciled entries in this period.'
                        : 'No bank transactions in this period.',
                    style: const TextStyle(
                        color: BankBookColors.textPrimary,
                        fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                const Text('Choose Month or Year to see a wider period.',
                    style: TextStyle(color: Color(0xFF64748B))),
              ]),
            )
          else
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
              child: Row(children: [
                Text(
                    '${currentPage * _pageSize + 1}–${currentPage * _pageSize + visible.length} of ${transactions.length}'),
                const Spacer(),
                IconButton(
                  tooltip: 'Previous page',
                  onPressed: currentPage > 0
                      ? () => setState(() => _page = currentPage - 1)
                      : null,
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
                Text('${currentPage + 1} / $pageCount'),
                IconButton(
                  tooltip: 'Next page',
                  onPressed: currentPage + 1 < pageCount
                      ? () => setState(() => _page = currentPage + 1)
                      : null,
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
              ]),
            ),
        ],
      ],
    ));
  }

  DataRow _row(
      BuildContext context, BankTransactionModel transaction, int number) {
    final profileLink =
        BankBookSourceNavigation.canOpen(transaction, profileOnly: true);
    final invoiceLink = BankBookSourceNavigation.canOpen(transaction);
    return DataRow(cells: [
      DataCell(Text('$number')),
      DataCell(Text(transaction.dateFormatted)),
      if (widget.controller.selectedAccount == null)
        DataCell(Text(transaction.accountName)),
      DataCell(profileLink
          ? TextButton(
              onPressed: () => BankBookSourceNavigation.open(
                  context, transaction,
                  profileOnly: true),
              child: Text(transaction.partyName ?? 'Customer'),
            )
          : Text(transaction.partyName?.isNotEmpty == true
              ? transaction.partyName!
              : '—')),
      DataCell(Text(transaction.referenceType?.isNotEmpty == true
          ? transaction.referenceType!
          : transaction.categoryLabel)),
      DataCell(Text(transaction.paymentMode.displayLabel)),
      DataCell(Text(transaction.isCredit ? 'Credit' : 'Debit',
          style: TextStyle(
            color: transaction.isCredit
                ? BankBookColors.creditText
                : BankBookColors.debitText,
            fontWeight: FontWeight.w700,
          ))),
      DataCell(Text(transaction.amountFormatted,
          style: const TextStyle(fontWeight: FontWeight.w800))),
      DataCell(widget.reconciliationOnly
          ? TextButton(
              onPressed: () => _confirmReconciliation(context, transaction),
              child: const Text('Match statement'),
            )
          : invoiceLink
              ? IconButton(
                  tooltip: 'Open source record',
                  onPressed: () =>
                      BankBookSourceNavigation.open(context, transaction),
                  icon: const Icon(Icons.open_in_new_rounded),
                )
              : const Text('—')),
    ]);
  }

  Future<void> _confirmReconciliation(
      BuildContext context, BankTransactionModel transaction) async {
    var reference = '';
    final statementReference = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Match bank statement'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
                '${transaction.amountFormatted} · ${transaction.dateFormatted}'),
            const SizedBox(height: 12),
            TextField(
              onChanged: (value) => reference = value,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Bank statement reference or note *',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final value = reference.trim();
              if (value.isNotEmpty) Navigator.pop(dialogContext, value);
            },
            child: const Text('Confirm match'),
          ),
        ],
      ),
    );
    if (statementReference == null) return;
    final ok = await widget.controller.markReconciled(
      transaction.id,
      note: statementReference,
    );
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(ok
            ? 'Bank statement match recorded.'
            : 'Statement match could not be recorded.'),
      ));
    }
  }

  Widget _surface(Widget child) => Container(
        decoration: BoxDecoration(
          color: BankBookColors.bodyPanel,
          border: Border.all(color: BankBookColors.bodyBorder),
          borderRadius: BorderRadius.circular(14),
        ),
        child: child,
      );
}

class _SummaryTile extends StatelessWidget {
  const _SummaryTile({
    required this.label,
    required this.amount,
    required this.icon,
    required this.accent,
  });

  final String label;
  final String amount;
  final IconData icon;
  final Color accent;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF8E7),
          border: Border.all(color: const Color(0xFFF1E2B5)),
          borderRadius: BorderRadius.circular(11),
        ),
        child: Row(children: [
          Container(
            width: 39,
            height: 39,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: accent, size: 23),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: const TextStyle(
                        color: BankBookColors.textPrimary,
                        fontSize: 12,
                        fontWeight: FontWeight.w700)),
                const SizedBox(height: 3),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(amount,
                      style: const TextStyle(
                          color: BankBookColors.textPrimary,
                          fontSize: 19,
                          fontWeight: FontWeight.w900)),
                ),
              ],
            ),
          ),
        ]),
      );
}
