import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../../core/pdf/lotus_pdf_theme.dart';
import '../../../print_templates/domain/print_template_registry.dart';

/// Presentation only. Billing Setup supplies the same copy for every template.
enum InvoicePolicyStyle {
  standard,
  classic,
  economy,
  signature;

  static InvoicePolicyStyle forTemplate(String id) {
    final template = PrintTemplateRegistry.byId(id);
    if (template == PrintTemplateRegistry.lotusSignature) return signature;
    if (template == PrintTemplateRegistry.lotusEconomy) return economy;
    if (template == PrintTemplateRegistry.lotusClassic) return classic;
    return standard;
  }

  static const _brass = PdfColor.fromInt(0xFFA47A35);
  static const _gold = PdfColor(.72, .47, .10);
  static const _slate = PdfColor.fromInt(0xFF536071);
  static const _ivory = PdfColor.fromInt(0xFFFBF7EC);

  PdfColor get accent => switch (this) {
        classic => _brass,
        signature => _gold,
        _ => PdfColors.black,
      };

  PdfColor get line => this == classic ? _slate : accent;

  pw.TextStyle _title(double size) => pw.TextStyle(
        font: this == classic ? LotusPdfTheme.standardShopNameFont : null,
        fontWeight: pw.FontWeight.bold,
        color: PdfColors.black,
        fontSize: size,
        letterSpacing: this == classic ? .9 : 0,
      );

  pw.Widget rule({bool ornament = false}) {
    final width = this == economy ? .45 : .7;
    if (this != classic || !ornament) {
      return pw.Container(height: width, color: line);
    }
    return pw.CustomPaint(
        size: const PdfPoint(double.infinity, 6),
        painter: (canvas, size) {
          final x = size.x / 2;
          canvas
            ..setStrokeColor(_brass)
            ..setLineWidth(.6)
            ..drawLine(0, 3, x - 6, 3)
            ..drawLine(x + 6, 3, size.x, 3)
            ..moveTo(x - 3, 3)
            ..lineTo(x, 6)
            ..lineTo(x + 3, 3)
            ..lineTo(x, 0)
            ..closePath()
            ..strokePath();
        });
  }

  pw.Widget header(
      {required String metal,
      required String kind,
      required pw.Widget translation,
      required bool duplicate}) {
    final label = pw.TextStyle(
        fontSize: 9, fontWeight: pw.FontWeight.bold, color: PdfColors.black);
    final compact = this == economy;
    final heading = pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.center,
      children: [
        if (this == signature) ...[
          pw.Container(width: 3, height: 30, color: accent),
          pw.SizedBox(width: 9),
        ],
        pw.Expanded(
            child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
              pw.Text(metal, style: label.copyWith(fontSize: compact ? 8 : 9)),
              pw.Text('TERMS & CONDITIONS', style: _title(compact ? 14 : 18)),
            ])),
        if (compact) ...[
          pw.Container(width: .5, height: 27, color: line),
          pw.SizedBox(width: 10)
        ],
        pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
          pw.Text(kind, style: label),
          if (duplicate) pw.Text('DUPLICATE COPY', style: label),
          translation,
        ]),
      ],
    );
    return pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          if (compact)
            pw.Container(
              padding:
                  const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: pw.BoxDecoration(border: pw.Border.all(width: .6)),
              child: heading,
            )
          else ...[
            heading,
            pw.SizedBox(height: 3),
            rule(ornament: true),
          ],
          pw.SizedBox(height: 5),
        ]);
  }

  pw.Widget section(String title,
      {pw.Widget? translation, String? label, double? compactSize}) {
    final dense = compactSize != null;
    final size = compactSize ?? 9;
    final box = switch (this) {
      classic => pw.BoxDecoration(
          color: _ivory, border: pw.Border.all(color: _slate, width: .5)),
      signature => pw.BoxDecoration(
          border: pw.Border(bottom: pw.BorderSide(color: accent, width: .6))),
      _ => pw.BoxDecoration(
          border: pw.Border(
              bottom: pw.BorderSide(
                  color: line,
                  width: this == standard ? (dense ? .6 : 1) : .5))),
    };
    return pw.Container(
      width: double.infinity,
      padding: pw.EdgeInsets.symmetric(
          horizontal: this == economy || (this == standard && dense)
              ? 0
              : this == standard
                  ? 8
                  : 7,
          vertical: dense ? 0 : (this == standard ? 2 : 1.5)),
      decoration: box,
      child: pw.Row(children: [
        if (this == signature) ...[
          pw.Container(
              width: dense ? 4 : 6,
              height: dense ? 4 : 6,
              decoration: pw.BoxDecoration(
                  shape: pw.BoxShape.circle,
                  border: pw.Border.all(color: accent, width: 1))),
          pw.SizedBox(width: 5),
        ],
        if (translation != null) ...[translation, pw.Spacer()] else
          pw.Expanded(child: pw.Text(title, style: _title(size))),
        if (label != null)
          pw.Text(label,
              style: pw.TextStyle(
                  color: this == signature
                      ? const PdfColor.fromInt(0xFF875508)
                      : PdfColors.black,
                  fontWeight: pw.FontWeight.bold,
                  fontSize: this == economy ? 8 : size,
                  letterSpacing: this == economy || this == standard ? 0 : .6)),
      ]),
    );
  }

  pw.Widget number(String value, double size) {
    final text = pw.Text(value,
        style: pw.TextStyle(
            fontSize: size,
            color: PdfColors.black,
            fontWeight: pw.FontWeight.bold));
    return pw.SizedBox(
        width: 22,
        child: switch (this) {
          classic => pw.Container(
              alignment: pw.Alignment.center,
              decoration: pw.BoxDecoration(
                  border:
                      pw.Border(right: pw.BorderSide(color: accent, width: 1))),
              child: text),
          signature => pw.Container(
              alignment: pw.Alignment.center,
              decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: accent, width: .5),
                  borderRadius: pw.BorderRadius.circular(3)),
              child: text),
          _ => text,
        });
  }

  pw.BoxDecoration get deductions => pw.BoxDecoration(
        border: pw.Border.all(color: line, width: this == economy ? .45 : .7),
        borderRadius: this == signature ? pw.BorderRadius.circular(4) : null,
      );
}
