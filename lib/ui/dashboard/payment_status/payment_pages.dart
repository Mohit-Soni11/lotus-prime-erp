import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../models/dashboard/payment_status_model.dart';
import '../../../theme/dashboard/dashboard_palette.dart';
import '../../../theme/lotus_tokens.dart';
import 'payment_invoice_row.dart';

/// The available height excludes the collection summary and filter buttons.
class PaymentPages extends StatefulWidget {
  const PaymentPages(
      {super.key,
      required this.data,
      required this.onOpenCustomer,
      required this.onOpenInvoice});
  final PaymentStatusModel data;
  final ValueChanged<int> onOpenCustomer;
  final void Function(int, int?) onOpenInvoice;
  @override
  State<PaymentPages> createState() => _PaymentPagesState();
}

class _PaymentPagesState extends State<PaymentPages> {
  int _first = 0;
  static const _controlsHeight = 72.0;

  @override
  void didUpdateWidget(PaymentPages oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.data.activeTab != oldWidget.data.activeTab) _first = 0;
    _first =
        math.min(_first, math.max(0, widget.data.filteredBills.length - 1));
  }

  @override
  Widget build(BuildContext context) {
    final bills = widget.data.filteredBills;
    if (bills.isEmpty) {
      final label = switch (widget.data.activeTab) {
        PaymentFilterTab.all => 'No invoices issued today.',
        PaymentFilterTab.due => 'No due invoices issued today.',
        PaymentFilterTab.paid => 'No fully paid invoices issued today.',
      };
      return Padding(
          padding: const EdgeInsets.symmetric(vertical: 22),
          child: Center(
              heightFactor: 1,
              child: Text(label,
                  textAlign: TextAlign.center, style: DashboardPalette.body)));
    }
    return LayoutBuilder(builder: (context, box) {
      final row = PaymentInvoiceRow.extent(context);
      final bounded = box.hasBoundedHeight;
      final paging =
          bounded ? bills.length * row > box.maxHeight : bills.length > 3;
      final count = !bounded
          ? 3
          : math.max(1,
              ((box.maxHeight - (paging ? _controlsHeight : 0)) / row).floor());
      final pages = (bills.length / count).ceil();
      final current = math.min(_first ~/ count, pages - 1);
      final start = current * count;
      final end = math.min(start + count, bills.length);
      final controls = pages > 1;
      final content = Column(mainAxisSize: MainAxisSize.min, children: [
        for (final bill in bills.getRange(start, end))
          PaymentInvoiceRow(
              key: ValueKey('payment-invoice-${bill.billId}'),
              bill: bill,
              onOpenCustomer: widget.onOpenCustomer,
              onOpenInvoice: () =>
                  widget.onOpenInvoice(bill.billId, bill.customerId)),
      ]);
      final listHeight = row * (end - start);
      if (!controls && listHeight <= box.maxHeight) return content;
      final viewport = bounded
          ? math.max(0.0, box.maxHeight - (controls ? _controlsHeight : 0))
          : listHeight;
      return Column(mainAxisSize: MainAxisSize.min, children: [
        SizedBox(
            height: viewport,
            child: listHeight > viewport
                ? SingleChildScrollView(primary: false, child: content)
                : Align(alignment: Alignment.topCenter, child: content)),
        if (controls)
          SizedBox(
              height: _controlsHeight,
              child: Column(children: [
                SizedBox(
                    height: 22,
                    child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text('Page ${current + 1} of $pages',
                            style: DashboardPalette.caption))),
                Expanded(
                    child: _pager(current, pages,
                        (i) => setState(() => _first = i * count)))
              ])),
      ]);
    });
  }

  Widget _pager(int current, int pages, ValueChanged<int> select) {
    final start = (current - 1).clamp(0, math.max(0, pages - 3)).toInt();
    return Row(children: [
      IconButton(
          tooltip: 'Previous page',
          onPressed: current > 0 ? () => select(current - 1) : null,
          color: DashboardPalette.ink,
          disabledColor: DashboardPalette.border,
          icon: const Icon(Icons.chevron_left)),
      for (var i = start; i < math.min(start + 3, pages); i++)
        Expanded(
            child: Semantics(
                selected: current == i,
                label: 'Page ${i + 1} of $pages',
                child: TextButton(
                  key: ValueKey('payment-page-${i + 1}'),
                  style: TextButton.styleFrom(
                    backgroundColor:
                        i == current ? LotusColors.gold : Colors.transparent,
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    foregroundColor: DashboardPalette.ink,
                    textStyle:
                        DashboardPalette.body.copyWith(fontFamily: 'Segoe UI'),
                  ),
                  onPressed: () => select(i),
                  child:
                      FittedBox(fit: BoxFit.scaleDown, child: Text('${i + 1}')),
                ))),
      IconButton(
          tooltip: 'Next page',
          onPressed: current + 1 < pages ? () => select(current + 1) : null,
          color: DashboardPalette.ink,
          disabledColor: DashboardPalette.border,
          icon: const Icon(Icons.chevron_right)),
    ]);
  }
}
