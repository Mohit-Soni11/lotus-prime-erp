part of 'standard_policy_pdf_layout.dart';

extension _StandardPolicyHeader on PosLotusStandardPolicyPdfLayout {
  String _metalLabel(PosInvoiceModel invoice) {
    final metals = scopeService.collectMetals(invoice);
    return metals.isEmpty
        ? 'GENERAL'
        : metals.map((metal) => metal.displayName.toUpperCase()).join(' & ');
  }

  pw.Widget _header(PosInvoiceModel invoice, bool includeDuplicateStamp) {
    final translation = textRenderer.text(
      'नियम और शर्तें',
      maxWidth: 180,
      style: pw.TextStyle(
          fontSize: 13,
          color: PosLotusStandardPolicyPdfLayout._ink,
          fontWeight: pw.FontWeight.bold),
    );
    final metal = '${_metalLabel(invoice)} JEWELLERY';
    final kind = invoice.billType == BillType.gst
        ? 'TAX INVOICE / POLICY PAGE'
        : 'SALES INVOICE / POLICY PAGE';
    if (style != InvoicePolicyStyle.standard) {
      return style.header(
          metal: metal,
          kind: kind,
          duplicate: includeDuplicateStamp,
          translation: translation);
    }
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Container(height: 2, color: PosLotusStandardPolicyPdfLayout._ink),
        pw.SizedBox(height: 5),
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Expanded(
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(metal,
                      style: pw.TextStyle(
                          fontSize: 9,
                          color: PosLotusStandardPolicyPdfLayout._ink,
                          fontWeight: pw.FontWeight.bold)),
                  pw.Text('TERMS & CONDITIONS',
                      style: pw.TextStyle(
                          fontSize: 18,
                          color: PosLotusStandardPolicyPdfLayout._ink,
                          fontWeight: pw.FontWeight.bold)),
                ],
              ),
            ),
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Text(
                  kind,
                  style: pw.TextStyle(
                      fontSize: PosLotusStandardPolicyPdfLayout._bodySize,
                      color: PosLotusStandardPolicyPdfLayout._ink,
                      fontWeight: pw.FontWeight.bold),
                ),
                if (includeDuplicateStamp)
                  pw.Text('DUPLICATE COPY',
                      style: pw.TextStyle(
                          fontSize: PosLotusStandardPolicyPdfLayout._bodySize,
                          color: PosLotusStandardPolicyPdfLayout._ink,
                          fontWeight: pw.FontWeight.bold)),
                translation,
              ],
            ),
          ],
        ),
        pw.SizedBox(height: 4),
        pw.Container(height: 0.8, color: PosLotusStandardPolicyPdfLayout._ink),
        pw.SizedBox(height: 5),
      ],
    );
  }
}
