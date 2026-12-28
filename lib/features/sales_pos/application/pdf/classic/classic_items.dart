part of '../pos_jewellery_invoice_pdf_layout.dart';

extension _ClassicItems on PosJewelleryInvoicePdfLayout {
  static const _serialWidth = pw.FixedColumnWidth(28);

  pw.Widget _classicMetalTitle(String title) {
    const brass = PdfColor.fromInt(0xFFA47A35);
    pw.Widget rule() =>
        pw.Expanded(child: pw.Container(height: .55, color: brass));
    pw.Widget diamond() => pw.Transform.rotate(
          angle: math.pi / 4,
          child: pw.Container(width: 4, height: 4, color: brass),
        );
    return pw.Row(children: [
      rule(),
      diamond(),
      pw.Padding(
        padding: const pw.EdgeInsets.symmetric(horizontal: 12),
        child: pw.Text(title,
            tightBounds: true,
            style: pw.TextStyle(
              font: LotusPdfTheme.standardShopNameFont,
              fontSize: 11,
              fontWeight: pw.FontWeight.bold,
              letterSpacing: 1.05,
              color: PdfColors.black,
            )),
      ),
      diamond(),
      rule(),
    ]);
  }

  // Keep this table at page level so long invoices can repeat the column labels.
  pw.Table _saleTable(PosInvoiceSaleTable group) {
    final labels = group.headers;
    // One grid paints every junction, including the rule below the header.
    const ink = PosJewelleryInvoicePdfLayout._tableInk;
    return pw.Table(
      defaultVerticalAlignment: pw.TableCellVerticalAlignment.middle,
      border: isEconomy
          ? EconomyInvoiceStyle.itemBorder
          : pw.TableBorder.symmetric(
              outside: const pw.BorderSide(color: ink, width: .8),
              inside: const pw.BorderSide(color: ink, width: .5),
            ),
      columnWidths: {
        for (var i = 0; i < labels.length; i++)
          i: switch (labels[i]) {
            PosInvoiceSaleTable.serialHeader => _serialWidth,
            'HSN' => const pw.FixedColumnWidth(40),
            'Purity' || 'Qty' => const pw.FixedColumnWidth(32),
            'Item Description' => const pw.FlexColumnWidth(2.15),
            'Gross Wt.' => const pw.FlexColumnWidth(1.04),
            'Less Wt.' ||
            'Net Wt.' ||
            'Fine Wt.' =>
              const pw.FlexColumnWidth(.96),
            'Amount' => const pw.FlexColumnWidth(1.48),
            _ => const pw.FlexColumnWidth(1.24),
          },
      },
      children: [
        pw.TableRow(
          repeat: true,
          decoration: pw.BoxDecoration(
              color: isEconomy
                  ? EconomyInvoiceStyle.tint
                  : PosJewelleryInvoicePdfLayout._tableHeader),
          children: [
            for (final label in labels) _saleCell(label, label, header: true)
          ],
        ),
        for (final row in group.rows)
          pw.TableRow(children: [
            for (var i = 0; i < labels.length; i++)
              _saleCell(labels[i], row[i]),
          ]),
      ],
    );
  }

  pw.Widget _saleCell(String column, String value,
      {bool header = false, PdfColor color = PdfColors.black}) {
    // Empty optional values have no width for FittedBox to scale.
    if (value.trim().isEmpty) {
      return pw.SizedBox(height: 12, child: pw.Text(''));
    }
    final alignment = switch (column) {
      'Item Description' => pw.Alignment.centerLeft,
      'Rate' ||
      'Making' ||
      'Labour' ||
      'Amount' when !header =>
        pw.Alignment.centerRight,
      _ => pw.Alignment.center,
    };
    final amount = column == 'Amount';
    final description = column == 'Item Description';
    final style = pw.TextStyle(
      fontSize: header
          ? 8.2
          : (description || amount)
              ? 9
              : 8.5,
      fontWeight: pw.FontWeight.bold,
      color: color,
    );
    final detail = value.indexOf('\n');
    // A making total plus its basis can be too wide for a single line.
    final wrapCharge =
        (column == 'Making' || column == 'Labour') && value.contains(' ');
    return pw.Padding(
      padding: pw.EdgeInsets.symmetric(
          horizontal:
              description || amount || alignment == pw.Alignment.centerRight
                  ? 5
                  : 3,
          vertical: isEconomy ? 4 : 5),
      child: description && !header
          ? pw.RichText(
              text: pw.TextSpan(
              style: style,
              text: detail == -1 ? value : value.substring(0, detail),
              children: [
                if (detail != -1)
                  pw.TextSpan(
                    text: value.substring(detail),
                    style: style.copyWith(fontSize: 7.8),
                  ),
              ],
            ))
          : wrapCharge
              ? pw.Text(value, style: style, textAlign: pw.TextAlign.right)
              : pw.SizedBox(
                  height: 12,
                  child: pw.FittedBox(
                    fit: pw.BoxFit.scaleDown,
                    alignment: alignment,
                    child: pw.Text(value, style: style, maxLines: 1),
                  )),
    );
  }

  pw.Widget _tradeInTable(PosInvoiceModel invoice) {
    final visibleItems = _visibleTradeInItems(invoice);
    final headers = [
      PosInvoiceSaleTable.serialHeader,
      'Metal',
      'Item',
      'Gross',
      'Less',
      visibleItems.any((item) => item.usesNetRate) ? 'Net / Fine' : 'Fine',
      'Rate',
      'Deduction',
    ];

    final rows = visibleItems.asMap().entries.map((entry) {
      final item = entry.value;
      return [
        '${entry.key + 1}',
        item.metal.displayName,
        _fallback(item.descCtrl.text, '${item.metal.displayName} Settlement'),
        _weightText(item.grossCtrl.text),
        _weightText(item.lessCtrl.text),
        item.usesNetRate
            ? 'Net ${_weightText(item.netWt.toStringAsFixed(3))}'
            : _weightText(item.fineWt.toStringAsFixed(3)),
        PosInvoicePdfValueFormatter.ratePerGram(item.rate),
        _amount(item.totalValue),
      ];
    }).toList();

    return _table(headers, rows);
  }

  pw.Widget _table(List<String> headers, List<List<String>> rows) {
    return pw.Table(
      border: isEconomy
          ? EconomyInvoiceStyle.itemBorder
          : const pw.TableBorder(
              top: pw.BorderSide(
                  color: PosJewelleryInvoicePdfLayout._navy, width: 0.9),
              bottom: pw.BorderSide(
                  color: PosJewelleryInvoicePdfLayout._line, width: 0.6),
              left: pw.BorderSide(
                  color: PosJewelleryInvoicePdfLayout._line, width: 0.6),
              right: pw.BorderSide(
                  color: PosJewelleryInvoicePdfLayout._line, width: 0.6),
              horizontalInside: pw.BorderSide(
                  color: PosJewelleryInvoicePdfLayout._line, width: 0.45),
              verticalInside: pw.BorderSide(
                  color: PosJewelleryInvoicePdfLayout._line, width: 0.45),
            ),
      defaultVerticalAlignment: pw.TableCellVerticalAlignment.middle,
      defaultColumnWidth: const pw.FlexColumnWidth(),
      columnWidths: const {
        0: _serialWidth,
        2: pw.FlexColumnWidth(2.2),
        6: pw.FlexColumnWidth(1.45),
        7: pw.FlexColumnWidth(1.55),
      },
      children: [
        pw.TableRow(
          repeat: true,
          decoration: pw.BoxDecoration(
              color: isEconomy
                  ? EconomyInvoiceStyle.tint
                  : PosJewelleryInvoicePdfLayout._navy),
          children: [
            _saleCell(headers.first, headers.first,
                header: true,
                color: isEconomy ? PdfColors.black : PdfColors.white),
            ...headers.skip(1).map(_headerCell),
          ],
        ),
        ...rows.asMap().entries.map(
              (entry) => pw.TableRow(
                decoration: pw.BoxDecoration(
                  color: isEconomy || entry.key.isEven
                      ? PdfColors.white
                      : PosJewelleryInvoicePdfLayout._surface,
                ),
                children: [
                  _saleCell(headers.first, entry.value.first),
                  ...entry.value.skip(1).map(_bodyCell),
                ],
              ),
            ),
      ],
    );
  }
}
