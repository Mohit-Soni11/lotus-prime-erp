part of '../pos_lotus_signature_invoice_pdf_layout.dart';

extension _SignatureHeader on PosLotusSignatureInvoicePdfLayout {
  pw.Widget _header(PosInvoiceModel invoice) {
    final name = invoice.printShopName.trim();
    final address = invoice.printShopAddress.trim();
    final primary = [
      invoice.shopPrintValue('owner_mobile'),
      invoice.shopPrintValue('mobile_number'),
      invoice.printShopPhone,
      invoice.shopPrintValue('whatsapp_number')
    ].firstWhere((v) => v.trim().isNotEmpty, orElse: () => '');
    final phones = LotusStandardHeaderPrimitives.phoneNumbers(
        primary, invoice.shopPrintValue('help_desk_number'));
    final email = invoice.shopPrintValue('business_email').trim();
    final gstin = invoice.printShopGstin.trim();
    final bis = PosInvoiceShopPrintBlocks.bisRegistrationNumber(invoice);
    final gst = invoice.billType == BillType.gst;
    final nameSize = name.length > 26
        ? 17.0
        : name.length > 18
            ? 20.0
            : 24.0;
    const titleSize = 12.7;
    final logo = invoice.shouldPrintBrandMark &&
        (name.isNotEmpty || invoice.shopLogoPath.isNotEmpty);
    return pw
        .Column(crossAxisAlignment: pw.CrossAxisAlignment.stretch, children: [
      pw.Row(children: [
        if (logo) ...[_brandMark(invoice, name), pw.SizedBox(width: 12)],
        // Align both titles independently of logo height and the contact rows.
        pw.Expanded(
            child: pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
              pw.Expanded(
                  child: pw.Column(children: [
                if (name.isNotEmpty) ...[
                  pw.Text(name.toUpperCase(),
                      textAlign: pw.TextAlign.center,
                      tightBounds: true,
                      style: SignatureStyle.display(nameSize, tracking: 1.1)),
                  pw.SizedBox(height: 5),
                ],
                if (address.isNotEmpty) _contact('location', address),
                _contacts([
                  if (phones.isNotEmpty || primary.isNotEmpty)
                    ('phone', phones.isEmpty ? primary : phones),
                  if (email.isNotEmpty) ('mail', email)
                ]),
                _contacts([
                  if (invoice.shouldPrintTaxRegistrationDetails &&
                      gstin.isNotEmpty &&
                      gstin.toLowerCase() != 'not registered')
                    ('gst', 'GSTIN: $gstin'),
                  if (bis.isNotEmpty) ('bis', 'BIS: $bis')
                ]),
              ])),
              pw.SizedBox(width: 12),
              pw.SizedBox(
                  width: 107,
                  child: pw.Column(children: [
                    if (name.isNotEmpty)
                      pw.SizedBox(height: (nameSize - titleSize) * .42),
                    pw.Text(gst ? 'TAX INVOICE' : 'SALES INVOICE',
                        style: SignatureStyle.display(titleSize, tracking: .35),
                        tightBounds: true),
                    pw.SizedBox(height: 5),
                    pw.Container(
                        width: 86, height: .85, color: SignatureStyle.gold),
                    pw.SizedBox(height: 4),
                    pw.Text('CUSTOMER COPY',
                        style: SignatureStyle.ink(8.1,
                            tracking: 1.15, color: SignatureStyle.bronze)),
                    if (gst &&
                        invoice.gstPricingMode == GstPricingMode.inclusive) ...[
                      pw.SizedBox(height: 3),
                      pw.Text('GST INCLUDED',
                          style: SignatureStyle.ink(7.6, tracking: .65)),
                    ]
                  ])),
            ])),
      ]),
      pw.SizedBox(height: 6),
      SignatureStyle.ornament(),
    ]);
  }

  pw.Widget _contacts(List<(String, String)> fields) {
    if (fields.length < 2 || fields.any((e) => e.$2.length > 25)) {
      return pw.Column(children: [
        for (final (icon, value) in fields) _contact(icon, value)
      ]);
    }
    return pw.Row(children: [
      pw.Expanded(child: _contact(fields[0].$1, fields[0].$2)),
      pw.Expanded(child: _contact(fields[1].$1, fields[1].$2)),
    ]);
  }

  pw.Widget _contact(String icon, String value) => pw.Padding(
      padding: const pw.EdgeInsets.only(top: 3),
      child: pw.Row(mainAxisAlignment: pw.MainAxisAlignment.center, children: [
        pw.SizedBox(
            width: 11,
            height: 11,
            child: LotusStandardHeaderPrimitives.contactIcon(icon)),
        pw.SizedBox(width: 4),
        pw.Flexible(
            child: pw.Text(value,
                textAlign: pw.TextAlign.center, style: SignatureStyle.ink(9.1)))
      ]));

  pw.Widget _brandMark(PosInvoiceModel invoice, String name) {
    final path = invoice.shopLogoPath.trim();
    pw.MemoryImage? logo;
    if (path.isNotEmpty) {
      try {
        final uri = Uri.tryParse(path);
        final file = uri != null && uri.isScheme('file')
            ? File.fromUri(uri)
            : File(path);
        if (file.existsSync()) logo = pw.MemoryImage(file.readAsBytesSync());
      } catch (_) {
        // Missing or damaged artwork must not prevent printing a saved bill.
      }
    }
    final initials = name
        .split(RegExp(r'\s+'))
        .where((s) => s.isNotEmpty)
        .take(2)
        .map((s) => String.fromCharCode(s.runes.first))
        .join()
        .toUpperCase();
    final circle = invoice.shopLogoShape.trim().toLowerCase() == 'circle';
    final shape = circle ? pw.BoxShape.circle : pw.BoxShape.rectangle;
    final monogram = pw.Container(
        margin: const pw.EdgeInsets.all(3),
        decoration: pw.BoxDecoration(
            shape: shape,
            border: pw.Border.all(color: SignatureStyle.gold, width: 1.1)),
        padding: const pw.EdgeInsets.all(3),
        child: pw.Container(
            decoration: pw.BoxDecoration(
                shape: shape,
                border: pw.Border.all(color: SignatureStyle.gold, width: .55),
                color: SignatureStyle.silk),
            alignment: pw.Alignment.center,
            child: pw.Column(mainAxisSize: pw.MainAxisSize.min, children: [
              SignatureStyle.star(size: 7),
              pw.SizedBox(height: 3),
              pw.Text(initials,
                  tightBounds: true,
                  style: SignatureStyle.display(23, tracking: 1)),
              pw.SizedBox(height: 3),
              SignatureStyle.star(size: 7),
            ])));
    final mark =
        logo == null ? monogram : pw.Image(logo, fit: pw.BoxFit.contain);
    return pw.SizedBox(
        width: 82, height: 82, child: circle ? pw.ClipOval(child: mark) : mark);
  }
}
