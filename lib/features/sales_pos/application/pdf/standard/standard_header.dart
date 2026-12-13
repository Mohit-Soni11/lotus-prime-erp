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

  pw.Widget _customerAndInvoiceDetails(PosInvoiceModel invoice) {
    final customerExtras = <pw.Widget>[
      if (invoice.customerPan.trim().isNotEmpty)
        _customerIdentityLine('PAN', invoice.customerPan),
      if (invoice.customerAadhaar.trim().isNotEmpty)
        _customerIdentityLine('Aadhaar', invoice.customerAadhaar),
      if (invoice.billType == BillType.gst &&
          invoice.customerGstin.trim().isNotEmpty)
        _customerIdentityLine('GSTIN', invoice.customerGstin),
    ];
    final invoiceExtras = <pw.Widget>[
      if (invoice.billType == BillType.gst &&
          invoice.placeOfSupply.trim().isNotEmpty)
        _invoiceDetailLine('Place of Supply', invoice.placeOfSupply),
    ];

    return pw.Column(
      children: [
        _alignedDetailRow(
          _detailHeading('CUSTOMER DETAILS'),
          _detailHeading('INVOICE DETAILS'),
        ),
        pw.SizedBox(height: 5),
        _alignedDetailRow(
          _customerIdentityLine(
            'Customer',
            invoice.customerName.trim().isEmpty
                ? 'Walk-in Customer'
                : invoice.customerName,
          ),
          _invoiceDetailLine('Invoice No.', invoice.invoiceNumber),
        ),
        _alignedDetailRow(
          invoice.customerMobile.trim().isEmpty
              ? pw.SizedBox()
              : _customerIdentityLine('Mobile', invoice.customerMobile),
          _invoiceDetailLine(
            'Invoice Date',
            PosLotusStandardInvoicePdfLayout._dateFormat
                .format(invoice.invoiceDate),
          ),
        ),
        _alignedDetailRow(
          invoice.printCustomerAddress.isEmpty
              ? pw.SizedBox()
              : _customerIdentityLine('Address', invoice.printCustomerAddress),
          _invoiceDetailLine(
            'Payment Status',
            PosInvoiceFinancialBreakdown.status(invoice).label,
          ),
        ),
        for (var index = 0;
            index < customerExtras.length || index < invoiceExtras.length;
            index++)
          _alignedDetailRow(
            index < customerExtras.length
                ? customerExtras[index]
                : pw.SizedBox(),
            index < invoiceExtras.length ? invoiceExtras[index] : pw.SizedBox(),
          ),
        pw.SizedBox(height: 11),
        pw.Container(height: 0.65, color: PdfColors.black),
      ],
    );
  }

  pw.Widget _alignedDetailRow(pw.Widget customer, pw.Widget invoice) => pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Expanded(
            child: pw.Padding(
              padding: const pw.EdgeInsets.only(left: 12),
              child: customer,
            ),
          ),
          pw.SizedBox(width: 8),
          pw.Expanded(
            child: pw.Padding(
              padding: const pw.EdgeInsets.only(left: 34),
              child: invoice,
            ),
          ),
        ],
      );

  pw.Widget _detailHeading(String title) => pw.Text(
        title,
        style: pw.TextStyle(
          fontSize: 9.2,
          fontWeight: pw.FontWeight.bold,
          color: PdfColors.black,
        ),
      );

  pw.Widget _customerIdentityLine(String label, String value) => pw.Padding(
        padding: const pw.EdgeInsets.only(top: 3, bottom: 1),
        child: pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.SizedBox(
              width: 86,
              child: pw.Text(
                label,
                style: pw.TextStyle(
                  fontSize: 9.1,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.black,
                ),
              ),
            ),
            pw.SizedBox(width: 8),
            pw.Expanded(
              child: pw.Text(
                value.trim(),
                style: pw.TextStyle(
                  fontSize: 9.1,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.black,
                ),
              ),
            ),
          ],
        ),
      );

  pw.Widget _invoiceDetailLine(String label, String value) => pw.Padding(
        padding: const pw.EdgeInsets.only(top: 3),
        child: pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Expanded(
              child: pw.Text(
                label,
                style: pw.TextStyle(
                  fontSize: 9.1,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.black,
                ),
              ),
            ),
            pw.SizedBox(width: 8),
            pw.Expanded(
              child: pw.Text(
                value.trim(),
                textAlign: pw.TextAlign.right,
                style: pw.TextStyle(
                  fontSize: 9.1,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.black,
                ),
              ),
            ),
          ],
        ),
      );
}
