import 'dart:convert';
import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';

/// Lotus-generated PDFs store the page media box inline, in points.
/// For other PDF producers (including compressed page dictionaries), let
/// the driver choose its own paper instead of forcing a guessed size.
PdfPageFormat? issuedPageFormat(Uint8List bytes) {
  // Scan bounded, overlapping slices to avoid copying a photo-heavy
  // invoice into one large string on the UI isolate.
  const chunk = 64 * 1024;
  for (var start = 0; start < bytes.length; start += chunk) {
    final end = (start + chunk + 192).clamp(0, bytes.length);
    final media =
        _parseBox(latin1.decode(Uint8List.sublistView(bytes, start, end)));
    if (media != null) return media;
  }
  return null;
}

PdfPageFormat? _parseBox(String source) {
  for (final match in _mediaBox.allMatches(source)) {
    final coords =
        match.group(1)!.trim().split(_space).map(double.tryParse).toList();
    if (coords.length != 4 || coords.contains(null)) continue;
    final width = coords[2]! - coords[0]!;
    final height = coords[3]! - coords[1]!;
    if (width > 0 && height > 0 && width.isFinite && height.isFinite) {
      return PdfPageFormat(width, height);
    }
  }
  return null;
}

final _mediaBox = RegExp(r'/MediaBox\s*\[([0-9+.\s-]{7,128})\]');
final _space = RegExp(r'\s+');

Future<bool> printIssuedPdf(Uint8List bytes, {String name = 'Lotus ERP'}) {
  final media = issuedPageFormat(bytes);
  return Printing.layoutPdf(
    name: name,
    format: media ?? PdfPageFormat.standard,
    usePrinterSettings: media == null,
    dynamicLayout: false,
    onLayout: (_) async => bytes,
  );
}
