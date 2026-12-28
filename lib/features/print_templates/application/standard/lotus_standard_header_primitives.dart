import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../../core/pdf/lotus_pdf_theme.dart';

class LotusStandardHeaderPrimitives {
  LotusStandardHeaderPrimitives._();

  static String phoneNumbers(String owner, String alternate) {
    final numbers = <String>[];
    for (final raw in [owner, alternate]) {
      final digits = raw.replaceAll(RegExp(r'\D'), '');
      final number = digits.length == 12 && digits.startsWith('91')
          ? digits.substring(2)
          : digits;
      if (number.length == 10 && !numbers.contains(number)) {
        numbers.add(number);
      }
    }
    return numbers.join(', ');
  }

  static pw.Widget shopName(String value) => pw.FittedBox(
        fit: pw.BoxFit.scaleDown,
        alignment: pw.Alignment.centerLeft,
        child: pw.Text(
          value,
          maxLines: 1,
          style: pw.TextStyle(
            font: LotusPdfTheme.standardShopNameFont,
            fontSize: 20,
            fontWeight: pw.FontWeight.bold,
            color: PdfColors.black,
          ),
        ),
      );

  static pw.Widget infoLine(
    String icon,
    String value, {
    int? maxLines = 2,
  }) =>
      pw.Padding(
        padding: const pw.EdgeInsets.only(top: 3),
        child: pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Container(
              width: 14,
              height: 14,
              alignment: pw.Alignment.center,
              child: contactIcon(icon),
            ),
            pw.SizedBox(width: 5),
            pw.Expanded(
              child: pw.Text(
                value,
                maxLines: maxLines,
                overflow: pw.TextOverflow.clip,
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

  static pw.Widget contactIcon(String kind) => pw.SvgImage(svg: _iconSvg(kind));

  static String _iconSvg(String kind) {
    const start = '<svg width="14" height="14" viewBox="0 0 24 24" '
        'fill="none" stroke="#000000" stroke-width="1.8" '
        'stroke-linecap="round" stroke-linejoin="round">';
    final body = switch (kind) {
      'location' => '<path d="M12 21s7-6 7-11a7 7 0 0 0-14 0c0 5 7 11 7 11z"/>'
          '<circle cx="12" cy="10" r="2.2"/>',
      'phone' =>
        '<path d="M22 16.9v3a2 2 0 0 1-2.2 2 19.7 19.7 0 0 1-8.6-3.1 19.1 19.1 0 0 1-5.9-5.9A19.7 19.7 0 0 1 2.2 4.2 2 2 0 0 1 4.2 2h3a2 2 0 0 1 2 1.7c.1 1 .4 2 .7 2.8a2 2 0 0 1-.5 2.1L8.1 9.9a16 16 0 0 0 6 6l1.3-1.3a2 2 0 0 1 2.1-.5c.9.3 1.8.6 2.8.7a2 2 0 0 1 1.7 2.1z"/>',
      'mail' => '<rect x="3" y="5" width="18" height="14" rx="2"/>'
          '<path d="m3 7 9 6 9-6"/>',
      'gst' || 'bis' => '<rect x="5" y="3" width="14" height="18" rx="2"/>'
          '<path d="M8 8h8M8 12h8M8 16h5"/>',
      _ => '<circle cx="12" cy="12" r="9"/>',
    };
    return '$start$body</svg>';
  }
}
