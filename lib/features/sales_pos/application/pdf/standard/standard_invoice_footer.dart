import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../../../core/printing/standard_signature_image.dart';
import '../../../../../models/sales_orders/sales_pos_models/pos_invoice_model.dart';

class LotusStandardInvoiceFooter {
  static const _ink = PdfColors.black;
  static const _textSize = 9.0;

  const LotusStandardInvoiceFooter._();

  static pw.Widget build(
    PosInvoiceModel invoice, {
    String? pageNote,
    String? pageNumberLabel,
  }) {
    final shopName = invoice.printShopName.trim();
    final signature = StandardSignatureImage.load(invoice.shopSignaturePath);
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Container(height: 0.7, color: _ink),
        pw.SizedBox(height: 8),
        pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.SizedBox(
            width: 200,
            child:
                _signatureField('Authorised Signatory', signature: signature),
          ),
        ),
        pw.SizedBox(height: 5),
        pw.Container(height: 0.7, color: _ink),
        pw.SizedBox(height: 4),
        pw.Center(
          child: pw.Column(
            children: [
              pw.Text(
                shopName.isEmpty
                    ? 'Thank you for choosing us.'
                    : 'Thank you for choosing $shopName.',
                style: _textStyle(),
              ),
              pw.Text('Your Trust. Our Commitment.', style: _textStyle()),
              pw.Text('Please retain this invoice for future transactions.',
                  style: _textStyle()),
            ],
          ),
        ),
        if (pageNote != null && pageNumberLabel != null) ...[
          pw.SizedBox(height: 4),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(pageNote, style: _textStyle()),
              pw.Text(pageNumberLabel, style: _textStyle()),
            ],
          ),
        ],
      ],
    );
  }

  static pw.Widget _signatureField(String label, {pw.MemoryImage? signature}) =>
      pw.Column(
        children: [
          if (signature != null)
            pw.SizedBox(
              width: 175,
              height: 34,
              child: pw.Image(
                signature,
                fit: pw.BoxFit.contain,
                alignment: pw.Alignment.bottomCenter,
              ),
            )
          else
            pw.SizedBox(height: 30),
          pw.Container(height: 0.7, width: 175, color: _ink),
          pw.SizedBox(height: 2),
          pw.Text(label, style: _textStyle()),
        ],
      );

  static pw.TextStyle _textStyle() => pw.TextStyle(
        fontSize: _textSize,
        color: _ink,
        fontWeight: pw.FontWeight.bold,
      );
}
