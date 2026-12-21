import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:lotus_erp/core/pdf/lotus_pdf_field.dart';
import 'package:lotus_erp/core/pdf/lotus_pdf_theme.dart';
import 'package:lotus_erp/core/printing/issued_pdf_print.dart';
import 'package:lotus_erp/core/printing/monochrome_print.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('customer name and address are shaped before receipt table layout',
      () async {
    const values = ['कमल शर्मा', 'आज़ाद मार्ग, दिल्ली'];
    final field = await LotusPdfField.prepare(values,
        style: const pw.TextStyle(fontSize: 9), maxWidth: 180);
    expect(field(values.first), isA<pw.Image>());
    expect(field(values.last), isA<pw.Image>());
    expect(field('Lotus'), isA<pw.Text>());
    final doc = pw.Document(theme: await LotusPdfTheme.reportTheme())
      ..addPage(pw.Page(
          build: (_) => pw.TableHelper.fromTextArray(
                headers: const ['Customer', 'Address'],
                data: [values.map(field.call).toList()],
              )));
    expect(await doc.save(), isNotEmpty);
  });

  test('monochrome copy preserves page dimensions and original pixels',
      () async {
    final rgba = Uint8List.fromList([255, 0, 0, 255, 255, 255, 255, 255]);
    final color = img.decodePng(grayscalePng(2, 1, rgba))!.getPixel(0, 0);
    expect(color.r, color.g);
    expect(color.b, color.g);
    expect(rgba.first, 255);
    final bytes =
        await grayscaleDocument(Stream.value(PdfRaster(2, 1, rgba)), 1);
    final format = issuedPageFormat(bytes)!;
    expect(format.width, 144);
    expect(format.height, 72);
  });
}
