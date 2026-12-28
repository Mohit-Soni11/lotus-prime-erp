part of '../pos_lotus_signature_invoice_pdf_layout.dart';

extension _SignatureItems on PosLotusSignatureInvoicePdfLayout {
  pw.Table _saleTable(PosInvoiceSaleTable group, {required bool compact}) =>
      _table(group.headers, group.rows, compact: compact);

  pw.Table _tradeInTable(List<TradeInItemModel> items,
      {required bool compact}) {
    String weight(double value) =>
        '${PosInvoicePdfValueFormatter.grams(value)} g';
    return _table([
      'S.No.',
      'Metal',
      'Description',
      'Gross',
      'Less',
      items.any((e) => e.usesNetRate) ? 'Net / Fine' : 'Fine',
      'Rate',
      'Value'
    ], [
      for (final (i, item) in items.indexed)
        [
          '${i + 1}',
          item.metal.displayName,
          item.descCtrl.text.trim().isEmpty
              ? '${item.metal.displayName} Settlement'
              : item.descCtrl.text,
          weight(double.tryParse(item.grossCtrl.text.trim()) ?? 0),
          weight(double.tryParse(item.lessCtrl.text.trim()) ?? 0),
          item.usesNetRate ? 'Net ${weight(item.netWt)}' : weight(item.fineWt),
          PosInvoicePdfValueFormatter.ratePerGram(item.rate),
          PosInvoiceStatement.amount(item.totalValue),
        ]
    ], compact: compact);
  }

  // Keep column headings on each page when a metal group spans sheets.
  pw.Table _table(List<String> labels, List<List<String>> rows,
      {bool compact = false}) {
    return pw.Table(
        border: const pw.TableBorder(
            left: SignatureStyle.hairline,
            right: SignatureStyle.hairline,
            horizontalInside: SignatureStyle.hairline,
            bottom: pw.BorderSide(color: SignatureStyle.gold, width: .9)),
        defaultVerticalAlignment: pw.TableCellVerticalAlignment.middle,
        columnWidths: {
          for (final (i, label) in labels.indexed)
            i: switch (label) {
              'S.No.' => const pw.FixedColumnWidth(25),
              'HSN' => const pw.FixedColumnWidth(35),
              'Purity' || 'Qty' => const pw.FixedColumnWidth(31),
              'Item Description' ||
              'Description' =>
                const pw.FlexColumnWidth(2.12),
              'Amount' || 'Value' => const pw.FlexColumnWidth(1.56),
              'Rate' || 'Making' || 'Labour' => const pw.FlexColumnWidth(1.27),
              _ => const pw.FlexColumnWidth(1),
            },
        },
        children: [
          pw.TableRow(
              repeat: true,
              decoration: const pw.BoxDecoration(color: SignatureStyle.navy),
              children: [
                for (final label in labels)
                  _cell(label, label, header: true, compact: compact)
              ]),
          for (final (i, row) in rows.indexed)
            pw.TableRow(
                decoration: i.isOdd
                    ? const pw.BoxDecoration(color: SignatureStyle.silk)
                    : null,
                children: [
                  for (final (j, value) in row.indexed)
                    _cell(labels[j], value, compact: compact)
                ]),
        ]);
  }

  pw.Widget _cell(String column, String value,
      {bool header = false, bool compact = false}) {
    final desc = column == 'Item Description' || column == 'Description';
    final amount = column == 'Amount' || column == 'Value';
    final charge = column == 'Making' || column == 'Labour';
    final right = amount || charge || column == 'Rate';
    final align = desc
        ? pw.TextAlign.left
        : right
            ? pw.TextAlign.right
            : pw.TextAlign.center;
    final style = SignatureStyle.ink(
        header
            ? 8.4
            : desc || amount
                ? 9.5
                : 8.9,
        color: header ? PdfColors.white : PdfColors.black);
    return pw.Padding(
        padding: pw.EdgeInsets.symmetric(
            horizontal: amount ? 6 : 3,
            vertical: compact
                ? 2
                : header
                    ? 5.4
                    : 6.5),
        child: value.isEmpty
            ? pw.SizedBox(height: 12)
            : !header && (desc || charge && value.contains(' '))
                ? pw.Text(value, textAlign: align, style: style)
                : pw.SizedBox(
                    height: 12,
                    child: pw.FittedBox(
                        fit: pw.BoxFit.scaleDown,
                        alignment: desc
                            ? pw.Alignment.centerLeft
                            : right
                                ? pw.Alignment.centerRight
                                : pw.Alignment.center,
                        child: pw.Text(value, style: style))));
  }
}
