import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// Dark ink for small type and a light tint only under column labels and totals.
class EconomyInvoiceStyle {
  const EconomyInvoiceStyle._();
  static const accent = PdfColor.fromInt(0xFF11595F);
  static const ink = PdfColor.fromInt(0xFF152A34);
  static const hairline = PdfColor.fromInt(0xFF819296);
  static const tint = PdfColor.fromInt(0xFFEDF4F4);
  static const edge = pw.BorderSide(color: accent, width: .85);
  static const thin = pw.BorderSide(color: hairline, width: .48);

  static pw.Widget doubleRule() => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          pw.Container(height: 1.4, color: accent),
          pw.SizedBox(height: 1.8),
          pw.Container(height: .45, color: ink),
        ],
      );

  static pw.Widget heading(String title, {bool extend = false}) =>
      pw.Row(children: [
        pw.Container(width: 2.5, height: 10, color: accent),
        pw.SizedBox(width: 5),
        pw.Text(title,
            style: pw.TextStyle(
              fontSize: 9.6,
              fontWeight: pw.FontWeight.bold,
              letterSpacing: .65,
              color: accent,
            )),
        if (extend) ...[
          pw.SizedBox(width: 9),
          pw.Expanded(child: pw.Container(height: .5, color: hairline)),
        ],
      ]);

  static const itemBorder = pw.TableBorder(
    top: edge,
    bottom: edge,
    horizontalInside: thin,
  );
  static const summaryBorder = pw.TableBorder(
    top: edge,
    bottom: edge,
    verticalInside: thin,
    horizontalInside: thin,
  );
}
