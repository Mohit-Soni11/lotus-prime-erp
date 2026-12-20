part of '../pos_lotus_signature_invoice_pdf_layout.dart';

extension _SignatureComponents on PosLotusSignatureInvoicePdfLayout {
  pw.Widget _detailLine(
    String iconKey,
    String label,
    String value, {
    PdfColor? valueColor,
    double valueFontSize = 10.4,
    int valueMaxLines = 2,
    bool showDivider = true,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 7),
      child: pw.Container(
        padding: const pw.EdgeInsets.only(bottom: 6),
        decoration: showDivider
            ? const pw.BoxDecoration(
                border: pw.Border(
                  bottom: pw.BorderSide(
                      color: PosLotusSignatureInvoicePdfLayout._line,
                      width: 0.45),
                ),
              )
            : null,
        child: pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            _detailIconBadge(iconKey),
            pw.SizedBox(width: 8),
            pw.SizedBox(
              width: 82,
              child: pw.Text(
                label,
                maxLines: 2,
                overflow: pw.TextOverflow.clip,
                style: pw.TextStyle(
                  fontSize: 9.8,
                  fontWeight: pw.FontWeight.bold,
                  color: PosLotusSignatureInvoicePdfLayout._ink,
                ),
              ),
            ),
            pw.SizedBox(width: 5),
            pw.Text(
              ':',
              style: pw.TextStyle(
                fontSize: 10.1,
                fontWeight: pw.FontWeight.bold,
                color: PosLotusSignatureInvoicePdfLayout._ink,
              ),
            ),
            pw.SizedBox(width: 7),
            pw.Expanded(
              child: pw.Text(
                value,
                maxLines: valueMaxLines,
                overflow: pw.TextOverflow.clip,
                style: pw.TextStyle(
                  fontSize: valueFontSize,
                  fontWeight: pw.FontWeight.bold,
                  color: valueColor ?? PosLotusSignatureInvoicePdfLayout._ink,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  pw.Widget _addressDetailLine(String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 7),
      child: pw.Container(
        padding: const pw.EdgeInsets.only(bottom: 6),
        decoration: const pw.BoxDecoration(
          border: pw.Border(
            bottom: pw.BorderSide(
                color: PosLotusSignatureInvoicePdfLayout._line, width: 0.45),
          ),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                _detailIconBadge('location'),
                pw.SizedBox(width: 8),
                pw.Text(
                  'Address',
                  style: pw.TextStyle(
                    fontSize: 9.8,
                    fontWeight: pw.FontWeight.bold,
                    color: PosLotusSignatureInvoicePdfLayout._ink,
                  ),
                ),
              ],
            ),
            pw.SizedBox(height: 4),
            pw.Padding(
              padding: const pw.EdgeInsets.only(left: 27),
              child: pw.Text(
                value,
                style: pw.TextStyle(
                  fontSize: 10.2,
                  fontWeight: pw.FontWeight.bold,
                  color: PosLotusSignatureInvoicePdfLayout._ink,
                  lineSpacing: 1.05,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  pw.Widget _pair(
    String label,
    String value, {
    PdfColor? valueColor,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 9),
      child: pw.Row(
        children: [
          pw.Expanded(
            child: pw.Text(
              label,
              maxLines: 1,
              overflow: pw.TextOverflow.clip,
              style: pw.TextStyle(
                fontSize: 10.2,
                fontWeight: pw.FontWeight.bold,
                color: PosLotusSignatureInvoicePdfLayout._ink,
              ),
            ),
          ),
          pw.Text(
            ':',
            style: pw.TextStyle(
              fontSize: 10.2,
              fontWeight: pw.FontWeight.bold,
              color: PosLotusSignatureInvoicePdfLayout._ink,
            ),
          ),
          pw.SizedBox(width: 8),
          pw.Container(
            width: 108,
            child: pw.Text(
              value,
              maxLines: 1,
              overflow: pw.TextOverflow.clip,
              style: pw.TextStyle(
                fontSize: 10.2,
                fontWeight: pw.FontWeight.bold,
                color: valueColor ?? PosLotusSignatureInvoicePdfLayout._ink,
              ),
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _summaryLine(
    String label,
    String value, {
    bool strong = false,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 8),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            label,
            style: pw.TextStyle(
              fontSize: strong ? 13.2 : 10.4,
              fontWeight: pw.FontWeight.bold,
              color: PosLotusSignatureInvoicePdfLayout._ink,
            ),
          ),
          pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: strong ? 13.6 : 10.4,
              fontWeight: pw.FontWeight.bold,
              color: PosLotusSignatureInvoicePdfLayout._ink,
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _bulletLine(String value) {
    final text = '- $value';
    const style = pw.TextStyle(
        fontSize: 8.3, color: PosLotusSignatureInvoicePdfLayout._ink);
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 4),
      child: _policyText(
        text,
        maxWidth: 470,
        maxLines: 2,
        overflow: pw.TextOverflow.clip,
        style: style,
      ),
    );
  }

  pw.Widget _policyText(
    String value, {
    required pw.TextStyle style,
    required double maxWidth,
    int? maxLines,
    pw.TextOverflow? overflow,
  }) {
    final renderer = textRenderer;
    if (renderer == null) {
      return pw.Text(
        value,
        maxLines: maxLines,
        overflow: overflow,
        style: style,
      );
    }
    return renderer.text(
      value,
      maxWidth: maxWidth,
      maxLines: maxLines,
      overflow: overflow,
      style: style,
    );
  }

  pw.Widget _smallText(String value) {
    return pw.Text(value,
        style: const pw.TextStyle(
            fontSize: 8.4, color: PosLotusSignatureInvoicePdfLayout._ink));
  }

  pw.Widget _dottedRule() {
    return pw.Row(
      children: List.generate(
        24,
        (_) => pw.Expanded(
          child: pw.Container(
            margin: const pw.EdgeInsets.symmetric(horizontal: 1),
            height: 0.7,
            color: PosLotusSignatureInvoicePdfLayout._line,
          ),
        ),
      ),
    );
  }
}
