import 'dart:isolate';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

/// Windows ignores the plugin's grayscale hint. Convert only the spool
/// copy, one page at a time. The archived PDF keeps its text and colour.
Future<Uint8List> monochromePrintCopy(Uint8List original) async {
  const dpi = 240.0;
  return grayscaleDocument(Printing.raster(original, dpi: dpi), dpi);
}

Future<Uint8List> grayscaleDocument(
    Stream<PdfRaster> source, double dpi) async {
  final document = pw.Document();
  var pages = 0;
  await for (final page in source) {
    final width = page.width;
    final height = page.height;
    final rgba = page.pixels;
    final png = await Isolate.run(() => grayscalePng(width, height, rgba));
    final image = pw.MemoryImage(png);
    final media = PdfPageFormat(
        width * PdfPageFormat.inch / dpi, height * PdfPageFormat.inch / dpi);
    document.addPage(pw.Page(
      pageFormat: media,
      build: (_) => pw.Image(image,
          fit: pw.BoxFit.fill, width: media.width, height: media.height),
    ));
    pages++;
  }
  if (pages == 0) throw StateError('Unable to rasterize print copy');
  return document.save();
}

Uint8List grayscalePng(int width, int height, Uint8List rgba) {
  final pixels = img.Image.fromBytes(
    width: width,
    height: height,
    bytes: rgba.buffer,
    bytesOffset: rgba.offsetInBytes,
    order: img.ChannelOrder.rgba,
  );
  final gray = img.grayscale(pixels);
  return img.encodePng(gray, level: 2);
}
