import 'package:flutter/material.dart';

import '../../../theme/sales/sales_pos_theme/sales_pos_theme.dart';
import '../../../logic/sales_orders/sales_pos/pos_billing_controller.dart';
import '../../../logic/dashboard/date_card/date_card_logic.dart';
import '../../../models/sales_orders/sales_pos_enums/sales_pos_enums.dart';

class PosInvoiceStatusBar extends StatefulWidget {
  final PosBillingController ctrl;

  const PosInvoiceStatusBar({
    super.key,
    required this.ctrl,
  });

  @override
  State<PosInvoiceStatusBar> createState() => _PosInvoiceStatusBarState();
}

class _PosInvoiceStatusBarState extends State<PosInvoiceStatusBar> {
  final _clock = DateCardLogic();
  @override
  void initState() {
    super.initState();
    _clock.init();
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: widget.ctrl,
      builder: (context, _) {
        final gst = widget.ctrl.billType == BillType.gst;
        final accent = gst ? const Color(0xFF00664D) : const Color(0xFF254F84);
        return Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            decoration: SalesPosStyles.panel(gst
                ? SalesPosColors.customerOutline
                : SalesPosColors.invoiceOutline),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(children: [
                    Icon(Icons.receipt_long_rounded, color: accent, size: 28),
                    const SizedBox(width: 12),
                    Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                          const Text('INVOICE NUMBER',
                              style: SalesPosStyles.highVisHeader),
                          const SizedBox(height: 3),
                          FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(widget.ctrl.formattedInvoice,
                                  style: TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w900,
                                      color: accent))),
                        ])),
                    Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(18),
                            color: accent.withValues(alpha: .075),
                            border: Border.all(
                                color: accent.withValues(alpha: .5))),
                        child: Text(gst ? 'GST INVOICE' : 'SALES INVOICE',
                            style: SalesPosStyles.captionStrong
                                .copyWith(color: accent))),
                  ]),
                  const Padding(
                      padding: EdgeInsets.symmetric(vertical: 13),
                      child:
                          Divider(height: 1, color: SalesPosColors.bodyBorder)),
                  StreamBuilder<DateCardModel>(
                      stream: _clock.timeStream,
                      initialData: _clock.initialData,
                      builder: (context, snapshot) {
                        final now = snapshot.data!;
                        return Row(children: [
                          _chip(SalesPosIcons.calendarDate, 'DATE', now.date,
                              accent),
                          const SizedBox(width: 10),
                          _chip(SalesPosIcons.clockTime, 'TIME', now.time,
                              const Color(0xFF00664D)),
                        ]);
                      })
                ]));
      });
  Widget _chip(IconData icon, String label, String value, Color accent) =>
      Expanded(
          child: Container(
              height: 52,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                  color: accent.withValues(alpha: .055),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: accent.withValues(alpha: .4))),
              child: Row(children: [
                Icon(icon, size: 19, color: accent),
                const SizedBox(width: 8),
                Expanded(
                    child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      Text(label,
                          style: SalesPosStyles.captionStrong
                              .copyWith(color: accent, height: 1)),
                      const SizedBox(height: 4),
                      FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(value,
                              style: SalesPosStyles.bodyStrong
                                  .copyWith(height: 1)))
                    ]))
              ])));
}
