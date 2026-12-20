part of 'due_collection_entry_screen.dart';

extension _DueCollectionEntryReceipt on _DueCollectionEntryScreenState {
  Future<void> _printDueReceipt(DueCollectionBillModel bill) async {
    final receiptNo = _ctrl.lastReceiptNo ?? 'DUE-RECEIPT';
    final received = _ctrl.lastCollectedAmount;
    final discount = _ctrl.lastDiscountAmount;
    final balance = _ctrl.lastBalanceDue;
    final mode = _ctrl.lastPaymentModeLabel ?? _ctrl.paymentMode.label;
    final promiseDate = _ctrl.lastPromiseDate;
    final receiptDate = DateTime.now();
    final status =
        balance <= RupeePrecision.tolerance ? 'Due Cleared' : 'Partial Due';
    final pdf = pw.Document();

    String amount(double value) =>
        DueCollectionEntryController.formatAmount(value);
    String date(DateTime value) =>
        DueCollectionEntryController.formatDate(value);

    pw.Widget receiptMeta(String label, String value, {bool bold = false}) {
      return pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            label,
            style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
          ),
          pw.SizedBox(width: 12),
          pw.Expanded(
            child: pw.Text(
              value,
              textAlign: pw.TextAlign.right,
              style: pw.TextStyle(
                fontSize: 10,
                fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
              ),
            ),
          ),
        ],
      );
    }

    pw.Widget summaryLine(String label, String value,
        {bool total = false, PdfColor? color}) {
      return pw.Container(
        padding: const pw.EdgeInsets.symmetric(vertical: 6),
        decoration: const pw.BoxDecoration(
          border: pw.Border(
            bottom: pw.BorderSide(color: PdfColors.grey300, width: 0.5),
          ),
        ),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              label,
              style: pw.TextStyle(
                fontSize: total ? 11 : 9,
                color: PdfColors.grey700,
                fontWeight: total ? pw.FontWeight.bold : pw.FontWeight.normal,
              ),
            ),
            pw.Text(
              value,
              style: pw.TextStyle(
                fontSize: total ? 14 : 10,
                color: color ?? PdfColors.black,
                fontWeight: total ? pw.FontWeight.bold : pw.FontWeight.normal,
              ),
            ),
          ],
        ),
      );
    }

    pw.Widget infoCell(String label, String value) {
      return pw.Container(
        padding: const pw.EdgeInsets.all(10),
        decoration: pw.BoxDecoration(
          border: pw.Border.all(color: PdfColors.grey300, width: 0.6),
          borderRadius: const pw.BorderRadius.all(pw.Radius.circular(5)),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              label.toUpperCase(),
              style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey600),
            ),
            pw.SizedBox(height: 4),
            pw.Text(
              value,
              style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
            ),
          ],
        ),
      );
    }

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(24),
        build: (_) => pw.Container(
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: PdfColors.grey500, width: 0.8),
          ),
          padding: const pw.EdgeInsets.all(18),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Expanded(
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'LOTUS ERP',
                          style: pw.TextStyle(
                            fontSize: 22,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        pw.SizedBox(height: 4),
                        pw.Text(
                          'Jewellery Billing & Accounts',
                          style: const pw.TextStyle(
                            fontSize: 9,
                            color: PdfColors.grey700,
                          ),
                        ),
                        pw.SizedBox(height: 8),
                        pw.Text(
                          'Customer payment receipt against an outstanding invoice.',
                          style: const pw.TextStyle(fontSize: 9),
                        ),
                      ],
                    ),
                  ),
                  pw.Container(
                    width: 190,
                    padding: const pw.EdgeInsets.all(12),
                    decoration: const pw.BoxDecoration(
                      color: PdfColors.grey900,
                      borderRadius: pw.BorderRadius.all(pw.Radius.circular(6)),
                    ),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                      children: [
                        pw.Text(
                          'PAYMENT RECEIPT',
                          textAlign: pw.TextAlign.right,
                          style: pw.TextStyle(
                            color: PdfColors.white,
                            fontSize: 16,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        pw.SizedBox(height: 8),
                        pw.Text(
                          'Due Collection | $receiptNo',
                          textAlign: pw.TextAlign.right,
                          style: const pw.TextStyle(
                            color: PdfColors.amber200,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              pw.SizedBox(height: 18),
              pw.Row(
                children: [
                  pw.Expanded(
                    flex: 3,
                    child: pw.Container(
                      padding: const pw.EdgeInsets.all(12),
                      decoration: const pw.BoxDecoration(
                        color: PdfColors.grey100,
                        borderRadius:
                            pw.BorderRadius.all(pw.Radius.circular(6)),
                      ),
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            'RECEIVED FROM',
                            style: const pw.TextStyle(
                              fontSize: 8,
                              color: PdfColors.grey600,
                            ),
                          ),
                          pw.SizedBox(height: 5),
                          pw.Text(
                            bill.customerName.trim().isEmpty
                                ? 'Walk-in Customer'
                                : bill.customerName,
                            style: pw.TextStyle(
                              fontSize: 13,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                          if (bill.mobile.trim().isNotEmpty)
                            pw.Padding(
                              padding: const pw.EdgeInsets.only(top: 3),
                              child: pw.Text(
                                'Mobile: ${bill.mobile}',
                                style: const pw.TextStyle(fontSize: 9),
                              ),
                            ),
                          if (bill.city.trim().isNotEmpty ||
                              bill.address.trim().isNotEmpty)
                            pw.Padding(
                              padding: const pw.EdgeInsets.only(top: 3),
                              child: pw.Text(
                                [
                                  bill.address.trim(),
                                  bill.city.trim(),
                                ].where((part) => part.isNotEmpty).join(', '),
                                style: const pw.TextStyle(
                                  fontSize: 9,
                                  color: PdfColors.grey700,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  pw.SizedBox(width: 14),
                  pw.Expanded(
                    flex: 2,
                    child: pw.Column(
                      children: [
                        receiptMeta('Receipt Date', date(receiptDate),
                            bold: true),
                        pw.SizedBox(height: 7),
                        receiptMeta('Invoice No', bill.billNo, bold: true),
                        pw.SizedBox(height: 7),
                        receiptMeta('Bill Date', date(bill.billDate)),
                        pw.SizedBox(height: 7),
                        receiptMeta('Status', status, bold: true),
                      ],
                    ),
                  ),
                ],
              ),
              pw.SizedBox(height: 18),
              pw.Table(
                border:
                    pw.TableBorder.all(color: PdfColors.grey300, width: 0.6),
                columnWidths: const {
                  0: pw.FlexColumnWidth(2.1),
                  1: pw.FlexColumnWidth(1.2),
                  2: pw.FlexColumnWidth(1.4),
                  3: pw.FlexColumnWidth(1.4),
                  4: pw.FlexColumnWidth(1.4),
                  5: pw.FlexColumnWidth(1.4),
                },
                children: [
                  pw.TableRow(
                    decoration:
                        const pw.BoxDecoration(color: PdfColors.grey900),
                    children: [
                      'Invoice',
                      'Bill Date',
                      'Bill Amount',
                      'Previous Due',
                      'Received',
                      'Balance',
                    ]
                        .map(
                          (text) => pw.Padding(
                            padding: const pw.EdgeInsets.all(7),
                            child: pw.Text(
                              text,
                              style: pw.TextStyle(
                                fontSize: 8,
                                color: PdfColors.white,
                                fontWeight: pw.FontWeight.bold,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                  pw.TableRow(
                    children: [
                      bill.billNo,
                      date(bill.billDate),
                      amount(bill.finalAmount),
                      amount(bill.dueAmount),
                      amount(received),
                      amount(balance),
                    ]
                        .map(
                          (text) => pw.Padding(
                            padding: const pw.EdgeInsets.all(7),
                            child: pw.Text(text,
                                style: const pw.TextStyle(fontSize: 8.5)),
                          ),
                        )
                        .toList(),
                  ),
                ],
              ),
              pw.SizedBox(height: 18),
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Expanded(
                    child: pw.Column(
                      children: [
                        infoCell('Payment Mode', mode.toUpperCase()),
                        pw.SizedBox(height: 8),
                        infoCell(
                          'Next Promise',
                          promiseDate != null &&
                                  balance > RupeePrecision.tolerance
                              ? date(promiseDate)
                              : '-',
                        ),
                        pw.SizedBox(height: 8),
                        pw.Container(
                          width: double.infinity,
                          padding: const pw.EdgeInsets.all(10),
                          decoration: const pw.BoxDecoration(
                            color: PdfColors.grey100,
                            borderRadius: pw.BorderRadius.all(
                              pw.Radius.circular(5),
                            ),
                          ),
                          child: pw.Text(
                            'Narration: Received ${amount(received)} against invoice ${bill.billNo}${discount > RupeePrecision.tolerance ? ' with ${amount(discount)} discount / waiver' : ''}.',
                            style: const pw.TextStyle(fontSize: 9),
                          ),
                        ),
                      ],
                    ),
                  ),
                  pw.SizedBox(width: 18),
                  pw.Container(
                    width: 220,
                    padding: const pw.EdgeInsets.all(12),
                    decoration: pw.BoxDecoration(
                      border:
                          pw.Border.all(color: PdfColors.grey300, width: 0.7),
                      borderRadius:
                          const pw.BorderRadius.all(pw.Radius.circular(6)),
                    ),
                    child: pw.Column(
                      children: [
                        summaryLine('Bill Amount', amount(bill.finalAmount)),
                        summaryLine('Previous Due', amount(bill.dueAmount)),
                        summaryLine('Received', amount(received),
                            color: PdfColors.green800),
                        if (discount > RupeePrecision.tolerance)
                          summaryLine('Discount / Waiver', amount(discount),
                              color: PdfColors.amber800),
                        summaryLine('Balance Due', amount(balance),
                            total: true,
                            color: balance <= RupeePrecision.tolerance
                                ? PdfColors.green800
                                : PdfColors.amber800),
                      ],
                    ),
                  ),
                ],
              ),
              pw.Spacer(),
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Expanded(
                    child: pw.Text(
                      'This receipt is generated from Lotus ERP against the above invoice payment.',
                      style: const pw.TextStyle(
                        fontSize: 8,
                        color: PdfColors.grey700,
                      ),
                    ),
                  ),
                  pw.SizedBox(width: 40),
                  pw.Column(
                    children: [
                      pw.Container(
                        width: 150,
                        height: 1,
                        color: PdfColors.grey500,
                      ),
                      pw.SizedBox(height: 5),
                      pw.Text(
                        'Authorized Signature',
                        style: const pw.TextStyle(fontSize: 8),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    try {
      await Printing.layoutPdf(onLayout: (_) async => pdf.save());
    } catch (_) {
      if (!mounted) return;
      _showPremiumNotice(
        'Receipt saved, but print preview could not open.',
        type: _PremiumNoticeType.warning,
      );
    }
  }
}
