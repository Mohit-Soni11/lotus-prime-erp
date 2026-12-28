part of '../pos_lotus_signature_invoice_pdf_layout.dart';

extension _SignatureHeader on PosLotusSignatureInvoicePdfLayout {
  pw.Widget _header(PosInvoiceModel invoice) {
    final name = _fallback(invoice.printShopName, invoice.shopName);
    final addressLines = _addressLines(invoice);
    final phoneLine = _shopPhoneLine(invoice);
    final emailLine = _shopEmailLine(invoice);
    final gstinLine = _shopGstinLine(invoice);
    final bisLine = _shopBisLine(invoice);

    return pw.Container(
      padding: const pw.EdgeInsets.only(bottom: 12),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
            bottom: pw.BorderSide(
                color: PosLotusSignatureInvoicePdfLayout._gold, width: 1)),
      ),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Container(
            width: 124,
            padding: const pw.EdgeInsets.only(right: 14),
            child: _brandMark(invoice),
          ),
          pw.Container(
              width: 1,
              height: 124,
              color: PosLotusSignatureInvoicePdfLayout._line),
          pw.SizedBox(width: 16),
          pw.Expanded(
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        name,
                        style: pw.TextStyle(
                          fontSize: name.length > 22 ? 14 : 24,
                          fontWeight: pw.FontWeight.bold,
                          letterSpacing: 0.8,
                          color: PosLotusSignatureInvoicePdfLayout._ink,
                        ),
                      ),
                      pw.SizedBox(height: 8),
                      if (addressLines.isNotEmpty)
                        _headerAddressBlock(
                          addressLines.take(2).toList(growable: false),
                        ),
                      if (phoneLine.isNotEmpty)
                        _headerInfoLine('phone', phoneLine, strong: true),
                      if (emailLine.isNotEmpty)
                        _headerInfoLine('mail', emailLine, strong: true),
                      if (gstinLine.isNotEmpty) _headerGstinLine(gstinLine),
                      if (bisLine.isNotEmpty)
                        _headerInfoLine('gst', bisLine, strong: true),
                    ],
                  ),
                ),
                pw.SizedBox(width: 14),
                pw.Container(
                  width: 132,
                  padding: const pw.EdgeInsets.only(top: 3),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text(
                        _invoiceTitle(invoice),
                        style: pw.TextStyle(
                          fontSize: 17.5,
                          fontWeight: pw.FontWeight.bold,
                          letterSpacing: 0.6,
                        ),
                      ),
                      pw.Container(
                        width: 58,
                        height: 1,
                        margin: const pw.EdgeInsets.only(top: 6, bottom: 4),
                        color: PosLotusSignatureInvoicePdfLayout._gold,
                      ),
                      pw.Text(
                        _metalInvoiceLabel(invoice),
                        style: pw.TextStyle(
                          fontSize: 10.8,
                          fontWeight: pw.FontWeight.bold,
                          color: PosLotusSignatureInvoicePdfLayout._gold,
                          letterSpacing: 0.5,
                        ),
                      ),
                      pw.SizedBox(height: 13),
                      if (invoice.invoiceNumber.length > 10)
                        pw.Padding(
                          padding: const pw.EdgeInsets.only(bottom: 5),
                          child: pw.Text(
                              'Invoice No.\n${invoice.invoiceNumber}',
                              textAlign: pw.TextAlign.right,
                              style: pw.TextStyle(
                                  fontSize: 9.8,
                                  fontWeight: pw.FontWeight.bold)),
                        )
                      else
                        _invoiceMeta('Invoice No.', invoice.invoiceNumber),
                      _invoiceMeta(
                        'Invoice Date',
                        PosLotusSignatureInvoicePdfLayout._dateFormat
                            .format(invoice.invoiceDate),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _brandMark(PosInvoiceModel invoice) {
    final logoImage = invoice.shouldPrintBrandMark
        ? _loadLogoImage(invoice.shopLogoPath)
        : null;
    if (logoImage != null) {
      return pw.Container(
        height: 94,
        width: 104,
        alignment: pw.Alignment.center,
        child: pw.Image(
          logoImage,
          fit: pw.BoxFit.contain,
          alignment: pw.Alignment.center,
        ),
      );
    }

    return pw.Column(
      mainAxisAlignment: pw.MainAxisAlignment.center,
      children: [
        pw.Container(
          width: 46,
          height: 46,
          alignment: pw.Alignment.center,
          decoration: pw.BoxDecoration(
            border: pw.Border.all(
                color: PosLotusSignatureInvoicePdfLayout._gold, width: 1),
            shape: pw.BoxShape.circle,
          ),
          child: pw.Text(
            _initials(_fallback(invoice.printShopName, invoice.shopName)),
            style: pw.TextStyle(
              fontSize: 17,
              fontWeight: pw.FontWeight.bold,
              color: PosLotusSignatureInvoicePdfLayout._gold,
            ),
          ),
        ),
        pw.SizedBox(height: 8),
        pw.Text(
          _firstBrandWord(_fallback(invoice.printShopName, invoice.shopName)),
          textAlign: pw.TextAlign.center,
          style: pw.TextStyle(
            fontSize: 19,
            fontWeight: pw.FontWeight.bold,
            letterSpacing: 1.2,
            color: PosLotusSignatureInvoicePdfLayout._gold,
          ),
        ),
        pw.Text(
          'JEWELLERS',
          textAlign: pw.TextAlign.center,
          style: const pw.TextStyle(
            fontSize: 7.5,
            letterSpacing: 2,
            color: PosLotusSignatureInvoicePdfLayout._gold,
          ),
        ),
      ],
    );
  }

  pw.Widget _customerAndInvoiceDetails(PosInvoiceModel invoice) {
    final supply = PosInvoiceSupply.fromInvoice(invoice);
    final status = PosInvoiceFinancialBreakdown.status(invoice);
    final statusColor = status.isDue
        ? PosLotusSignatureInvoicePdfLayout._danger
        : PosLotusSignatureInvoicePdfLayout._success;

    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Expanded(
          child: _outlinedBox(
            'CUSTOMER DETAILS',
            [
              _detailLine(
                'customer',
                'Customer Name',
                _fallback(invoice.customerName, 'Walk-in Customer'),
                valueFontSize: 10.6,
                valueMaxLines: null,
              ),
              if (invoice.customerMobile.trim().isNotEmpty)
                _detailLine(
                  'phone',
                  'Mobile',
                  _formatPhone(invoice.customerMobile),
                ),
              if (supply.address.isNotEmpty)
                _addressDetailLine(supply.address, label: supply.addressLabel),
              if (invoice.shouldPrintTaxRegistrationDetails &&
                  invoice.customerGstin.trim().isNotEmpty)
                _detailLine(
                  'gst',
                  'Customer GSTIN (if applicable)',
                  invoice.customerGstin,
                  showDivider: false,
                ),
            ],
          ),
        ),
        if (supply.place.isNotEmpty || !suppressPaymentSettlement) ...[
          pw.SizedBox(width: 14),
          pw.Expanded(
            child: _outlinedBox(
              'INVOICE DETAILS',
              [
                if (supply.place.isNotEmpty)
                  _detailLine(
                    'location',
                    'Place of Supply',
                    supply.place,
                    valueMaxLines: null,
                    showDivider: !suppressPaymentSettlement,
                  ),
                if (!suppressPaymentSettlement)
                  _detailLine(
                    'status',
                    'Payment Status',
                    status.label,
                    valueColor: statusColor,
                    showDivider: status.isDue && invoice.promiseDate != null,
                  ),
                if (!suppressPaymentSettlement &&
                    status.isDue &&
                    invoice.promiseDate != null)
                  _detailLine(
                    'calendar',
                    PosInvoiceFinancialBreakdown.paymentDueBy,
                    _dueDate(invoice),
                    valueColor: PosLotusSignatureInvoicePdfLayout._danger,
                    showDivider: false,
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
