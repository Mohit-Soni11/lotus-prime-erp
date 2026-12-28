import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../../../core/pdf/lotus_pdf_theme.dart';

/// Fine vector engraving stays sharp at the printer's native resolution.
abstract final class SignatureStyle {
  static const navy = PdfColor.fromInt(0xFF112A3D);
  static const bronze = PdfColor.fromInt(0xFF80521F);
  static const gold = PdfColor.fromInt(0xFFAE803D);
  static const silk = PdfColor.fromInt(0xFFFAF6EA);
  static const line = PdfColor.fromInt(0xFFC6B797);
  static const hairline = pw.BorderSide(color: line, width: .55);

  static pw.TextStyle display(double size,
          {double tracking = .35, PdfColor color = navy}) =>
      pw.TextStyle(
          font: LotusPdfTheme.standardShopNameFont,
          fontSize: size,
          fontWeight: pw.FontWeight.bold,
          letterSpacing: tracking,
          color: color);

  static pw.TextStyle ink(double size,
          {PdfColor color = PdfColors.black, double tracking = 0}) =>
      pw.TextStyle(
          fontSize: size,
          fontWeight: pw.FontWeight.bold,
          color: color,
          letterSpacing: tracking);

  static pw.Widget star({double size = 9}) => pw.CustomPaint(
      size: PdfPoint(size, size),
      painter: (g, s) {
        final h = s.x / 2;
        g
          ..setFillColor(gold)
          ..moveTo(h, 0)
          ..lineTo(h * 1.3, h * .7)
          ..lineTo(s.x, h)
          ..lineTo(h * 1.3, h * 1.3)
          ..lineTo(h, s.y)
          ..lineTo(h * .7, h * 1.3)
          ..lineTo(0, h)
          ..lineTo(h * .7, h * .7)
          ..closePath()
          ..fillPath();
      });

  static pw.Widget heading(String label, {bool extend = false}) =>
      pw.Row(children: [
        star(),
        pw.SizedBox(width: 6),
        pw.Text(label, tightBounds: true, style: display(11.4, tracking: 1.05)),
        if (extend) ...[
          pw.SizedBox(width: 10),
          pw.Expanded(child: pw.Container(height: .55, color: line))
        ],
      ]);

  // A symmetrical five-petal lotus between tapered gold rules.
  static pw.Widget ornament({double height = 16}) => pw.CustomPaint(
      size: PdfPoint(double.infinity, height),
      painter: (g, s) {
        final cx = s.x / 2;
        final k = height / 16;
        g
          ..setLineWidth(.8)
          ..setStrokeColor(gold);
        for (final side in [-1, 1]) {
          double x(double dx) => cx + side * dx * k;
          double y(double dy) => dy * k;
          final edge = side < 0 ? 0.0 : s.x;
          g
            ..drawLine(edge, y(8), x(23), y(8))
            ..drawLine(edge + side * -14, y(5.7), x(36), y(5.7))
            ..moveTo(cx, y(1))
            ..curveTo(x(9), y(1), x(12), y(4), x(15), y(7))
            ..curveTo(x(12), y(7.5), x(6), y(7), cx, y(1))
            ..moveTo(cx, y(1))
            ..curveTo(x(6), y(3), x(9), y(8), x(9), y(12))
            ..curveTo(x(3), y(11), x(2), y(6), cx, y(1))
            ..moveTo(cx, y(1))
            ..curveTo(x(3.8), y(6), x(3.4), y(11.3), cx, y(15))
            ..strokePath()
            ..setFillColor(gold)
            ..moveTo(x(17), y(8))
            ..lineTo(x(20), y(9.6))
            ..lineTo(x(23), y(8))
            ..lineTo(x(20), y(6.4))
            ..closePath()
            ..fillPath();
        }
      });

  static pw.Widget continuation(String name, String number, int page) =>
      pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 12),
          child: pw.Column(children: [
            pw.Row(children: [
              pw.Expanded(child: pw.Text(name, style: display(12))),
              pw.SizedBox(width: 12),
              pw.Expanded(
                  child: pw.Text('Invoice No. $number',
                      textAlign: pw.TextAlign.right, style: ink(9.5))),
              pw.SizedBox(width: 14),
              star(),
              pw.SizedBox(width: 8),
              pw.Text('Page $page', style: ink(9.5, color: bronze))
            ]),
            pw.Container(height: .7, color: gold)
          ]));

  static const pageMargin = pw.EdgeInsets.fromLTRB(38, 40, 38, 36);
  static const policyMargin =
      pw.EdgeInsets.symmetric(horizontal: 30, vertical: 34);
  static const frameInset = 19.0;

  static pw.Widget frame() => pw.FullPage(
      ignoreMargins: true,
      child: pw.Padding(
          padding: const pw.EdgeInsets.all(frameInset),
          child: pw.CustomPaint(
              size: const PdfPoint(double.infinity, double.infinity),
              painter: (g, s) {
                g
                  ..setStrokeColor(gold)
                  ..setLineWidth(.8)
                  ..drawRect(0, 0, s.x, s.y)
                  ..strokePath();
                for (final right in [false, true]) {
                  for (final top in [false, true]) {
                    double x(double d) => right ? s.x - d : d;
                    double y(double d) => top ? s.y - d : d;
                    g
                      ..setStrokeColor(navy)
                      ..setLineWidth(.95)
                      ..moveTo(x(0), y(40))
                      ..lineTo(x(0), y(0))
                      ..lineTo(x(40), y(0))
                      ..strokePath()
                      ..setStrokeColor(gold)
                      ..setLineWidth(.75)
                      ..moveTo(x(4), y(32))
                      ..lineTo(x(4), y(13))
                      ..lineTo(x(13), y(4))
                      ..lineTo(x(32), y(4))
                      ..moveTo(x(4), y(4))
                      ..lineTo(x(4), y(9))
                      ..lineTo(x(9), y(9))
                      ..lineTo(x(9), y(4))
                      ..closePath()
                      ..strokePath();
                  }
                }
              })));
}
