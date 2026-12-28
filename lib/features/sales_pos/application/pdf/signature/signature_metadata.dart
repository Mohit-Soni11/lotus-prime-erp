part of '../pos_lotus_signature_invoice_pdf_layout.dart';

extension _SignatureMetadata on PosLotusSignatureInvoicePdfLayout {
  pw.Widget _footer(PosInvoiceModel invoice) {
    final footer = _footerMessage(invoice);
    final compact = invoice.printShopName.length > 22 ||
        invoice.printCustomerAddress.length > 60 ||
        invoice.saleItems.length > 1;
    return pw.Column(
      children: [
        if (!compact)
          pw.Row(
            children: [
              pw.Expanded(child: _dottedRule()),
              pw.Container(
                width: 54,
                height: 54,
                margin: const pw.EdgeInsets.symmetric(horizontal: 18),
                alignment: pw.Alignment.center,
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(
                      color: PosLotusSignatureInvoicePdfLayout._gold, width: 1),
                  shape: pw.BoxShape.circle,
                ),
                child: pw.Text(
                  _initials(invoice.printShopName.isEmpty
                      ? invoice.shopName
                      : invoice.printShopName),
                  style: pw.TextStyle(
                    fontSize: 15,
                    fontWeight: pw.FontWeight.bold,
                    color: PosLotusSignatureInvoicePdfLayout._gold,
                  ),
                ),
              ),
              pw.Expanded(child: _dottedRule()),
            ],
          ),
        pw.SizedBox(height: 8),
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            pw.Expanded(
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  if (footer.isNotEmpty)
                    for (final line in _splitFooterLines(footer))
                      pw.Padding(
                        padding: const pw.EdgeInsets.only(bottom: 2),
                        child: _policyText(
                          line,
                          maxWidth: PosLotusSignatureInvoicePdfLayout
                              ._footerMessageMaxWidth,
                          style: pw.TextStyle(
                            fontSize: PosLotusSignatureInvoicePdfLayout
                                ._footerMessageFontSize,
                            color: PosLotusSignatureInvoicePdfLayout._ink,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                      ),
                ],
              ),
            ),
            pw.Container(
              width: 128,
              child: pw.Column(
                children: [
                  pw.Container(height: 24),
                  pw.Container(
                      height: 0.7,
                      color: PosLotusSignatureInvoicePdfLayout._ink),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    'Authorized Signature',
                    style: const pw.TextStyle(fontSize: 8.5),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  pw.Widget _sectionTitle(String title) {
    return pw.Row(
      children: [
        pw.Container(
          width: 20,
          height: 20,
          alignment: pw.Alignment.center,
          decoration: pw.BoxDecoration(
            border: pw.Border.all(
                color: PosLotusSignatureInvoicePdfLayout._gold, width: 0.8),
            borderRadius: pw.BorderRadius.circular(3),
          ),
          child: pw.Padding(
            padding: const pw.EdgeInsets.all(3),
            child: pw.SvgImage(svg: _sectionIconSvg(title)),
          ),
        ),
        pw.SizedBox(width: 8),
        pw.Text(
          title,
          style: pw.TextStyle(
            fontSize: 12.2,
            fontWeight: pw.FontWeight.bold,
            color: PosLotusSignatureInvoicePdfLayout._gold,
            letterSpacing: 0.4,
          ),
        ),
      ],
    );
  }

  pw.Widget _outlinedBox(String title, List<pw.Widget> children) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(
            color: PosLotusSignatureInvoicePdfLayout._line, width: 0.8),
        borderRadius: pw.BorderRadius.circular(4),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          _sectionTitle(title),
          pw.SizedBox(height: 10),
          ...children,
        ],
      ),
    );
  }

  pw.Widget _simpleTable(List<String> headers, List<List<String>> rows) {
    return pw.Table(
      border: pw.TableBorder.all(
          color: PosLotusSignatureInvoicePdfLayout._line, width: 0.7),
      children: [
        pw.TableRow(
          decoration: const pw.BoxDecoration(
              color: PosLotusSignatureInvoicePdfLayout._softGold),
          children: headers
              .map((header) => _tableCell(header, header: true))
              .toList(),
        ),
        ...rows
            .map((row) => pw.TableRow(children: row.map(_tableCell).toList())),
      ],
    );
  }

  pw.Widget _emptySection(String title, String message) {
    return _outlinedBox(title, [_smallText(message)]);
  }

  pw.Widget _tableCell(String value, {bool header = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      child: pw.Text(
        value,
        textAlign: header ? pw.TextAlign.center : pw.TextAlign.left,
        maxLines: header ? 1 : 2,
        overflow: pw.TextOverflow.clip,
        style: pw.TextStyle(
          fontSize: header ? 8.4 : 8.3,
          fontWeight: pw.FontWeight.bold,
          color: PosLotusSignatureInvoicePdfLayout._ink,
        ),
      ),
    );
  }

  pw.Widget _invoiceMeta(
    String label,
    String value, {
    PdfColor? valueColor,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 5),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.end,
        children: [
          pw.Text(
            label,
            style: pw.TextStyle(
              fontSize: 10.3,
              fontWeight: pw.FontWeight.bold,
              color: PosLotusSignatureInvoicePdfLayout._ink,
            ),
          ),
          pw.SizedBox(width: 5),
          pw.Text(
            ':',
            style: pw.TextStyle(
              fontSize: 10.3,
              fontWeight: pw.FontWeight.bold,
              color: PosLotusSignatureInvoicePdfLayout._ink,
            ),
          ),
          pw.SizedBox(width: 6),
          pw.Container(
            width: 70,
            child: pw.Text(
              value,
              textAlign: pw.TextAlign.left,
              maxLines: 1,
              overflow: pw.TextOverflow.clip,
              style: pw.TextStyle(
                fontSize: 10.7,
                fontWeight: pw.FontWeight.bold,
                color: valueColor ?? PosLotusSignatureInvoicePdfLayout._ink,
              ),
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _headerAddressBlock(List<String> lines) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 3),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          _headerIconBadge('location'),
          pw.SizedBox(width: 6),
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                for (final line in lines)
                  pw.Padding(
                    padding: const pw.EdgeInsets.only(bottom: 1),
                    child: _headerText(line, strong: true),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _headerInfoLine(
    String iconKey,
    String value, {
    bool strong = false,
    PdfColor? color,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 2),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          _headerIconBadge(iconKey),
          pw.SizedBox(width: 6),
          pw.Expanded(
            child: _headerText(
              value,
              strong: strong,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _headerGstinLine(String gstin) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 2),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          _headerIconBadge('gst'),
          pw.SizedBox(width: 6),
          pw.Expanded(
            child: pw.RichText(
              maxLines: 1,
              overflow: pw.TextOverflow.clip,
              text: pw.TextSpan(
                style: pw.TextStyle(
                  fontSize: 9.8,
                  color: PosLotusSignatureInvoicePdfLayout._ink,
                  fontWeight: pw.FontWeight.bold,
                ),
                children: [
                  pw.TextSpan(
                    text: 'GSTIN: ',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                  ),
                  pw.TextSpan(
                    text: gstin,
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
