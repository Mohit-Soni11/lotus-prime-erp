part of '../pos_lotus_classic_invoice_pdf_layout.dart';

extension _ClassicHeader on PosLotusClassicInvoicePdfLayout {
  pw.Widget _header(PosInvoiceModel invoice) {
    final shopHeader = PosInvoiceShopHeaderDetails.fromInvoice(invoice);
    final metadata = <({String label, String value})>[
      (label: 'INVOICE NUMBER', value: invoice.invoiceNumber),
      (
        label: 'INVOICE DATE',
        value: PosLotusClassicInvoicePdfLayout._dateFormat
            .format(invoice.invoiceDate)
      ),
      (label: 'BILL TYPE', value: _billTypeLabel(invoice)),
      (label: 'MODULE', value: 'New Sales'),
    ];

    return pw.Container(
      decoration: const pw.BoxDecoration(
        color: PosLotusClassicInvoicePdfLayout._navy,
        borderRadius: pw.BorderRadius.all(pw.Radius.circular(8)),
      ),
      child: pw.Column(
        children: [
          pw.Padding(
            padding: const pw.EdgeInsets.fromLTRB(16, 15, 16, 12),
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                if (invoice.shouldPrintBrandMark) ...[
                  _brandMark(invoice),
                  pw.SizedBox(width: 14),
                ],
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      if (shopHeader.shopName.isNotEmpty)
                        pw.Text(
                          shopHeader.shopName,
                          maxLines: 1,
                          overflow: pw.TextOverflow.clip,
                          style: pw.TextStyle(
                            color: PdfColors.white,
                            fontSize: 19,
                            fontWeight: pw.FontWeight.bold,
                            letterSpacing: 0.4,
                          ),
                        ),
                      if (shopHeader.shopName.isNotEmpty)
                        pw.SizedBox(height: 3),
                      for (final line in shopHeader.lines.take(4)) ...[
                        pw.SizedBox(height: 2),
                        _shopHeaderLine(line),
                      ],
                    ],
                  ),
                ),
                pw.SizedBox(width: 12),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Container(
                      padding: const pw.EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 7,
                      ),
                      decoration: const pw.BoxDecoration(
                        color: PosLotusClassicInvoicePdfLayout._goldLight,
                        borderRadius:
                            pw.BorderRadius.all(pw.Radius.circular(5)),
                      ),
                      child: pw.Text(
                        _invoiceTitle(invoice),
                        style: pw.TextStyle(
                          color: PosLotusClassicInvoicePdfLayout._navy,
                          fontSize: 8.7,
                          fontWeight: pw.FontWeight.bold,
                          letterSpacing: 0.55,
                        ),
                      ),
                    ),
                    pw.SizedBox(height: 5),
                    pw.Text(
                      _billTypeLabel(invoice).toUpperCase(),
                      style: pw.TextStyle(
                        color: PosLotusClassicInvoicePdfLayout._gold,
                        fontSize: 6.7,
                        fontWeight: pw.FontWeight.bold,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          pw.Container(
              height: 1.4, color: PosLotusClassicInvoicePdfLayout._gold),
          pw.Padding(
            padding: const pw.EdgeInsets.symmetric(horizontal: 16, vertical: 9),
            child: pw.Row(
              children: [
                for (var index = 0; index < metadata.length; index++) ...[
                  if (index > 0)
                    pw.Container(
                      width: 0.7,
                      height: 27,
                      margin: const pw.EdgeInsets.symmetric(horizontal: 12),
                      color: PosLotusClassicInvoicePdfLayout._gold,
                    ),
                  pw.Expanded(
                    flex: index == 0 ? 2 : 1,
                    child: _headerMeta(
                      label: metadata[index].label,
                      value: metadata[index].value,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _brandMark(PosInvoiceModel invoice) {
    final details = PosInvoiceShopHeaderDetails.fromInvoice(invoice);
    final initials = _initials(details.shopName);
    final logoImage = _loadLogoImage(invoice.shopLogoPath);
    final logoShape = invoice.shopLogoShape.trim().toLowerCase();
    final isSquare = logoShape != 'circle';
    final content = logoImage == null
        ? pw.Container(
            alignment: pw.Alignment.center,
            color: PosLotusClassicInvoicePdfLayout._gold,
            child: pw.Text(
              initials,
              style: pw.TextStyle(
                color: PdfColors.white,
                fontSize: 22,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          )
        : pw.Container(
            color: PdfColors.white,
            child: pw.Image(
              logoImage,
              fit: pw.BoxFit.cover,
            ),
          );
    final clipped = isSquare
        ? pw.ClipRRect(
            horizontalRadius: 7,
            verticalRadius: 7,
            child: content,
          )
        : pw.ClipOval(child: content);

    return pw.Container(
      width: 52,
      height: 52,
      padding: const pw.EdgeInsets.all(2),
      decoration: pw.BoxDecoration(
        color: PosLotusClassicInvoicePdfLayout._gold,
        shape: isSquare ? pw.BoxShape.rectangle : pw.BoxShape.circle,
        borderRadius:
            isSquare ? const pw.BorderRadius.all(pw.Radius.circular(8)) : null,
      ),
      child: clipped,
    );
  }

  pw.Widget _shopHeaderLine(PosInvoiceShopHeaderLine line) {
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          '${line.label}: ',
          style: pw.TextStyle(
            color: PosLotusClassicInvoicePdfLayout._gold,
            fontSize: 7.4,
            fontWeight: pw.FontWeight.bold,
            letterSpacing: 0.2,
          ),
        ),
        pw.Expanded(
          child: pw.Text(
            line.value,
            maxLines: 1,
            overflow: pw.TextOverflow.clip,
            style: const pw.TextStyle(
              color: PdfColors.white,
              fontSize: 7.4,
              letterSpacing: 0.2,
            ),
          ),
        ),
      ],
    );
  }

  pw.Widget _headerMeta({
    required String label,
    required String value,
  }) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          label,
          style: pw.TextStyle(
            color: PdfColors.white,
            fontSize: 7.2,
            letterSpacing: 0.45,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
        pw.SizedBox(height: 2),
        pw.FittedBox(
          fit: pw.BoxFit.scaleDown,
          alignment: pw.Alignment.centerLeft,
          child: pw.Text(
            value,
            maxLines: 1,
            style: pw.TextStyle(
              color: PdfColors.white,
              fontSize: 9.5,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }

  pw.Widget _customerAndAmountPanel(PosInvoiceModel invoice) {
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Expanded(
          flex: 5,
          child: pw.Container(
            padding: const pw.EdgeInsets.all(13),
            decoration: pw.BoxDecoration(
              color: PdfColors.white,
              border:
                  pw.Border.all(color: PosLotusClassicInvoicePdfLayout._line),
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(7)),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                _eyebrow('CUSTOMER DETAILS'),
                pw.SizedBox(height: 6),
                pw.Text(
                  _fallback(invoice.customerName, 'Walk-in Customer'),
                  maxLines: 1,
                  overflow: pw.TextOverflow.clip,
                  style: pw.TextStyle(
                    color: PosLotusClassicInvoicePdfLayout._ink,
                    fontSize: 14,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 9),
                _metaPair(
                  label: 'MOBILE',
                  value: _fallback(invoice.customerMobile, 'Not provided'),
                ),
                if (invoice.printCustomerAddress.isNotEmpty) ...[
                  pw.SizedBox(height: 6),
                  _metaPair(
                    label: 'ADDRESS',
                    value: invoice.printCustomerAddress,
                  ),
                ],
              ],
            ),
          ),
        ),
        pw.SizedBox(width: 12),
        pw.Expanded(
          flex: 4,
          child: pw.Container(
            height: 105,
            padding: const pw.EdgeInsets.all(13),
            decoration: pw.BoxDecoration(
              color: PosLotusClassicInvoicePdfLayout._goldLight,
              border: pw.Border.all(
                  color: PosLotusClassicInvoicePdfLayout._gold, width: 0.8),
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(7)),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                _eyebrow(_amountPanelLabel(invoice),
                    color: PosLotusClassicInvoicePdfLayout._gold),
                pw.SizedBox(height: 6),
                pw.Text(
                  _signedAmount(invoice.netPayable),
                  maxLines: 1,
                  overflow: pw.TextOverflow.clip,
                  style: pw.TextStyle(
                    color: PosLotusClassicInvoicePdfLayout._navy,
                    fontSize: 18.5,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.Spacer(),
                if (!suppressPaymentSettlement)
                  pw.Container(
                    width: double.infinity,
                    padding: const pw.EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 6,
                    ),
                    decoration: pw.BoxDecoration(
                      color: PdfColors.white,
                      borderRadius:
                          const pw.BorderRadius.all(pw.Radius.circular(4)),
                      border: pw.Border.all(
                        color: const PdfColor.fromInt(0xFFEAD6A0),
                      ),
                    ),
                    child: pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text(
                          'PAYMENT STATUS',
                          style: pw.TextStyle(
                            color: PosLotusClassicInvoicePdfLayout._ink,
                            fontSize: 6.5,
                            fontWeight: pw.FontWeight.bold,
                            letterSpacing: 0.3,
                          ),
                        ),
                        pw.Text(
                          _paymentStatusLabel(invoice),
                          style: pw.TextStyle(
                            color: _statusColor(invoice),
                            fontSize: 8,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  pw.Widget _sectionHeading({
    required String number,
    required String title,
    required String subtitle,
  }) {
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.center,
      children: [
        pw.Container(
          width: 32,
          height: 32,
          alignment: pw.Alignment.center,
          decoration: pw.BoxDecoration(
            color: PosLotusClassicInvoicePdfLayout._goldLight,
            borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
            border: pw.Border.all(color: const PdfColor.fromInt(0xFFEAD6A0)),
          ),
          child: pw.Text(
            number,
            style: pw.TextStyle(
              color: PosLotusClassicInvoicePdfLayout._gold,
              fontSize: 11,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ),
        pw.SizedBox(width: 9),
        pw.Expanded(
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                title,
                style: pw.TextStyle(
                  color: PosLotusClassicInvoicePdfLayout._ink,
                  fontSize: 13,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              if (subtitle.trim().isNotEmpty) ...[
                pw.SizedBox(height: 2),
                pw.Text(
                  subtitle,
                  maxLines: 1,
                  overflow: pw.TextOverflow.clip,
                  style: pw.TextStyle(
                    color: PosLotusClassicInvoicePdfLayout._ink,
                    fontSize: 8,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
