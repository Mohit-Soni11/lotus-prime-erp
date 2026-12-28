part of '../pos_jewellery_invoice_pdf_layout.dart';

extension _ClassicHeader on PosJewelleryInvoicePdfLayout {
  static final _detailStyle = pw.TextStyle(
    fontSize: 9.1,
    fontWeight: pw.FontWeight.bold,
    color: PdfColors.black,
  );

  pw.Widget _header(PosInvoiceModel invoice) {
    final name = invoice.printShopName.trim();
    final address = invoice.printShopAddress.trim();
    final numbers = LotusStandardHeaderPrimitives.phoneNumbers(
      invoice.shopPrintValue('owner_mobile'),
      invoice.shopPrintValue('help_desk_number'),
    );
    // Older invoices may only have the original shop contact.
    final phones = numbers.isEmpty ? invoice.printShopPhone.trim() : numbers;
    final email = invoice.shopPrintValue('business_email').trim();
    final gstin = invoice.printShopGstin.trim();
    final bis = PosInvoiceShopPrintBlocks.bisRegistrationNumber(invoice);
    final contact = [
      if (phones.isNotEmpty)
        LotusStandardHeaderPrimitives.infoLine('phone', phones, maxLines: null),
      if (email.isNotEmpty)
        LotusStandardHeaderPrimitives.infoLine('mail', email, maxLines: null),
    ];
    final registrations = [
      if (gstin.isNotEmpty && gstin.toLowerCase() != 'not registered')
        LotusStandardHeaderPrimitives.infoLine('gst', 'GSTIN: $gstin'),
      if (bis.isNotEmpty)
        LotusStandardHeaderPrimitives.infoLine('bis', 'BIS: $bis',
            maxLines: null),
    ];

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            if (invoice.shouldPrintBrandMark &&
                (name.isNotEmpty || invoice.shopLogoPath.isNotEmpty)) ...[
              _brandMark(invoice, name),
              pw.SizedBox(width: 13),
            ],
            pw.Expanded(
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  if (name.isNotEmpty)
                    pw.Text(name,
                        tightBounds: true,
                        style: pw.TextStyle(
                          lineSpacing: 2,
                          font: isEconomy
                              ? null
                              : LotusPdfTheme.standardShopNameFont,
                          fontWeight: pw.FontWeight.bold,
                          fontSize:
                              name.length > 30 ? 17 : (isEconomy ? 21 : 23),
                          letterSpacing: .35,
                          color: isEconomy
                              ? EconomyInvoiceStyle.ink
                              : PdfColors.black,
                        )),
                  if (address.isNotEmpty)
                    LotusStandardHeaderPrimitives.infoLine('location', address,
                        maxLines: null),
                  // Give long email addresses the full line at the same print size.
                  if (email.length > 26)
                    ...contact
                  else if (contact.isNotEmpty)
                    _letterheadLine(contact),
                  if (registrations.isNotEmpty) _letterheadLine(registrations),
                ],
              ),
            ),
            pw.SizedBox(width: 12),
            pw.Container(width: .5, height: 56, color: const PdfColorGrey(.65)),
            pw.SizedBox(width: 12),
            pw.SizedBox(width: 137, child: _documentReference(invoice)),
          ],
        ),
        pw.SizedBox(height: 7),
        if (isEconomy) EconomyInvoiceStyle.doubleRule() else _jewelRule(),
      ],
    );
  }

  pw.Widget _letterheadLine(List<pw.Widget> fields) {
    if (fields.length == 1) return fields.single;
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        for (final (index, field) in fields.indexed) ...[
          if (index > 0) pw.SizedBox(width: 8),
          pw.Expanded(child: field),
        ],
      ],
    );
  }

  pw.Widget _documentReference(PosInvoiceModel invoice) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.end,
      children: [
        pw.Text(_billTypeLabel(invoice),
            style: _detailStyle.copyWith(
                fontSize: 14,
                color:
                    isEconomy ? EconomyInvoiceStyle.accent : PdfColors.black)),
        pw.SizedBox(height: 4),
        pw.Text('CUSTOMER COPY', style: _detailStyle),
        if (invoice.billType == BillType.gst &&
            invoice.gstPricingMode == GstPricingMode.inclusive)
          pw.Text('GST INCLUDED', style: _detailStyle),
      ],
    );
  }

  pw.Widget _brandMark(PosInvoiceModel invoice, String name) {
    final logo = _loadLogoImage(invoice.shopLogoPath);
    final circle = invoice.shopLogoShape.trim().toLowerCase() == 'circle';
    final mark = logo != null
        ? pw.Image(logo, fit: pw.BoxFit.contain)
        : pw.Container(
            alignment: pw.Alignment.center,
            decoration: pw.BoxDecoration(
              border: pw.Border.all(
                  color: isEconomy
                      ? EconomyInvoiceStyle.accent
                      : const PdfColorGrey(.4),
                  width: .6),
              shape: circle ? pw.BoxShape.circle : pw.BoxShape.rectangle,
            ),
            child: pw.Text(_initials(name),
                style: pw.TextStyle(
                  font: isEconomy ? null : LotusPdfTheme.standardShopNameFont,
                  fontSize: 22,
                  color: PdfColors.black,
                )),
          );
    return pw.SizedBox(
        width: 61, height: 61, child: circle ? pw.ClipOval(child: mark) : mark);
  }

  // A single thin vector ornament prints at the printer's native resolution.
  pw.Widget _jewelRule() => pw.CustomPaint(
        size: const PdfPoint(double.infinity, 9),
        painter: (canvas, size) {
          final x = size.x / 2;
          canvas
            ..setStrokeColor(const PdfColorGrey(.24))
            ..setLineWidth(.55)
            ..drawLine(0, 4.5, x - 11, 4.5)
            ..drawLine(x + 11, 4.5, size.x, 4.5)
            ..moveTo(x - 6, 5.5)
            ..lineTo(x - 3.5, 8.5)
            ..lineTo(x + 3.5, 8.5)
            ..lineTo(x + 6, 5.5)
            ..lineTo(x, .5)
            ..closePath()
            ..drawLine(x - 6, 5.5, x + 6, 5.5)
            ..moveTo(x - 3.5, 8.5)
            ..lineTo(x - 2, 5.5)
            ..lineTo(x, .5)
            ..lineTo(x + 2, 5.5)
            ..lineTo(x + 3.5, 8.5)
            ..strokePath();
        },
      );
}
