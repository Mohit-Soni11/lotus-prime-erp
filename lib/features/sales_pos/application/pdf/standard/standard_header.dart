part of 'pos_lotus_standard_invoice_pdf_layout.dart';

extension _StandardHeader on PosLotusStandardInvoicePdfLayout {
  pw.Widget _header(PosInvoiceModel invoice) {
    final shopName = invoice.printShopName.isNotEmpty
        ? invoice.printShopName
        : (invoice.shopPrintProfileApplied ? '' : invoice.shopName);
    final logo = _image(invoice.shopLogoPath);
    final address = invoice.shopPrintProfileApplied
        ? invoice.shopPrintValue('business_address').trim()
        : invoice.printShopAddress.trim();
    final phones = LotusStandardHeaderPrimitives.phoneNumbers(
      invoice.shopPrintValue('owner_mobile'),
      invoice.shopPrintValue('help_desk_number'),
    );
    final email = invoice.shopPrintValue('business_email').trim();
    final gstin = invoice.printShopGstin.trim();
    final bis = PosInvoiceShopPrintBlocks.bisRegistrationNumber(invoice);
    return pw.Column(
      children: [
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            if (logo != null) ...[
              pw.Container(
                width: 58,
                height: 58,
                child: pw.Image(logo, fit: pw.BoxFit.contain),
              ),
              pw.SizedBox(width: 10),
            ],
            pw.Expanded(
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  if (shopName.isNotEmpty)
                    LotusStandardHeaderPrimitives.shopName(shopName),
                  if (address.isNotEmpty)
                    LotusStandardHeaderPrimitives.infoLine(
                      'location',
                      address,
                    ),
                  if (phones.isNotEmpty)
                    LotusStandardHeaderPrimitives.infoLine(
                      'phone',
                      phones,
                      maxLines: 1,
                    ),
                  if (email.isNotEmpty)
                    LotusStandardHeaderPrimitives.infoLine(
                      'mail',
                      email,
                      maxLines: 1,
                    ),
                  if (gstin.isNotEmpty &&
                      gstin.toLowerCase() != 'not registered')
                    LotusStandardHeaderPrimitives.infoLine(
                      'gst',
                      'GSTIN: $gstin',
                      maxLines: 1,
                    ),
                  if (bis.isNotEmpty)
                    LotusStandardHeaderPrimitives.infoLine(
                      'bis',
                      'BIS: $bis',
                    ),
                ],
              ),
            ),
            pw.SizedBox(width: 12),
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Text(
                  invoice.billType == BillType.gst
                      ? 'TAX INVOICE'
                      : 'SALES INVOICE',
                  style: pw.TextStyle(
                    fontSize: 14,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.black,
                  ),
                ),
                pw.SizedBox(height: 4),
                pw.Text('CUSTOMER COPY',
                    style: pw.TextStyle(
                      fontSize: 9.1,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.black,
                    )),
              ],
            ),
          ],
        ),
        pw.SizedBox(height: 9),
        pw.Container(height: 0.8, color: PdfColors.black),
      ],
    );
  }
}
