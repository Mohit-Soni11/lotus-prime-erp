import 'package:flutter/material.dart';

import '../../../logic/finance/due_receipt_history/due_receipt_history_controller.dart';
import '../../../models/finance/due_receipt_history/due_receipt_history_model.dart';
import '../../../theme/finance/due_receipt_history/due_receipt_history_theme.dart';
part 'due_receipt_history_list_rows.dart';

Color _receiptStatusColor(DueReceiptModel receipt) {
  return receipt.hasCurrentDue
      ? DueReceiptHistoryColors.warning
      : DueReceiptHistoryColors.success;
}

Color _receiptStatusSoftColor(DueReceiptModel receipt) {
  return receipt.hasCurrentDue
      ? DueReceiptHistoryColors.warningSoft
      : DueReceiptHistoryColors.successSoft;
}

class DueReceiptHistoryList extends StatelessWidget {
  final DueReceiptHistoryController ctrl;

  const DueReceiptHistoryList({super.key, required this.ctrl});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: DueReceiptHistoryStyles.panel(),
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 720;
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
                child: Row(
                  children: [
                    const Icon(DueReceiptHistoryIcons.receipts,
                        size: 19, color: DueReceiptHistoryColors.gold),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        DueReceiptHistoryStrings.receiptLedger,
                        style: DueReceiptHistoryStyles.sectionTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    _CountBadge(
                        count: ctrl.receipts.length,
                        total: ctrl.allReceiptCount),
                  ],
                ),
              ),
              if (!compact) const _TableHeader(),
              Expanded(
                child: ctrl.errorMessage != null
                    ? _ErrorState(
                        message: ctrl.errorMessage!, onRetry: ctrl.refresh)
                    : ctrl.receipts.isEmpty
                        ? const _EmptyState()
                        : ListView.builder(
                            itemCount: ctrl.receipts.length,
                            itemBuilder: (context, index) {
                              final receipt = ctrl.receipts[index];
                              return compact
                                  ? _CompactReceiptRow(
                                      receipt: receipt,
                                      selected: ctrl.selectedReceipt?.id ==
                                          receipt.id,
                                      onTap: () => ctrl.selectReceipt(receipt),
                                    )
                                  : _ReceiptRow(
                                      receipt: receipt,
                                      selected: ctrl.selectedReceipt?.id ==
                                          receipt.id,
                                      alternate: index.isOdd,
                                      onTap: () => ctrl.selectReceipt(receipt),
                                    );
                            },
                          ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _CompactReceiptRow extends StatelessWidget {
  const _CompactReceiptRow({
    required this.receipt,
    required this.selected,
    required this.onTap,
  });

  final DueReceiptModel receipt;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected
              ? DueReceiptHistoryColors.rowSelected
              : DueReceiptHistoryColors.panelBg,
          border: const Border(
              bottom: BorderSide(color: DueReceiptHistoryColors.divider)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    receipt.customerName,
                    style:
                        DueReceiptHistoryStyles.rowTitle.copyWith(fontSize: 14),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  DueReceiptHistoryController.formatCompact(receipt.amount),
                  style: DueReceiptHistoryStyles.amount.copyWith(fontSize: 15),
                ),
              ],
            ),
            const SizedBox(height: 7),
            Text(
              '${receipt.receiptNo}  •  Bill ${receipt.billNo}',
              style: DueReceiptHistoryStyles.rowTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Text(receipt.paymentModeLabel,
                    style: DueReceiptHistoryStyles.rowSub),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    DueReceiptHistoryController.formatShortDate(
                        receipt.receiptDate),
                    style: DueReceiptHistoryStyles.rowSub,
                    maxLines: 1,
                  ),
                ),
                _StatusBadge(receipt: receipt),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CountBadge extends StatelessWidget {
  final int count;
  final int total;

  const _CountBadge({required this.count, required this.total});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: DueReceiptHistoryColors.goldSoft,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(
            color: DueReceiptHistoryColors.gold.withValues(alpha: 0.35)),
      ),
      child: Text(
        '$count of $total',
        style: DueReceiptHistoryStyles.label
            .copyWith(color: DueReceiptHistoryColors.gold),
      ),
    );
  }
}

class _TableHeader extends StatelessWidget {
  const _TableHeader();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 38,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      color: DueReceiptHistoryColors.tableHeaderBg,
      child: const Row(
        children: [
          Expanded(flex: 4, child: _HeaderCell('Customer')),
          Expanded(flex: 3, child: _HeaderCell('Receipt')),
          Expanded(flex: 2, child: _HeaderCell('Mode', center: true)),
          Expanded(flex: 2, child: _HeaderCell('Bill', center: true)),
          Expanded(flex: 2, child: _HeaderCell('Amount', center: true)),
          Expanded(flex: 2, child: _HeaderCell('Date', center: true)),
          Expanded(flex: 2, child: _HeaderCell('Status', center: true)),
          SizedBox(width: 28),
        ],
      ),
    );
  }
}

class _HeaderCell extends StatelessWidget {
  final String text;
  final bool center;

  const _HeaderCell(this.text, {this.center = false});

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      textAlign: center ? TextAlign.center : TextAlign.left,
      style: DueReceiptHistoryStyles.tableHeader,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}
