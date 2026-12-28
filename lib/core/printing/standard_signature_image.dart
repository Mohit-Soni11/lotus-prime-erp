import 'dart:io';

import 'package:image/image.dart' as img;
import 'package:pdf/widgets.dart' as pw;

/// Loads a shop signature for Lotus Standard PDFs and removes photographed
/// paper backgrounds while preserving the original ink proportions.
class StandardSignatureImage {
  const StandardSignatureImage._();

  static pw.MemoryImage? load(String? rawPath) {
    final path = rawPath?.trim() ?? '';
    if (path.isEmpty) return null;

    try {
      final uri = Uri.tryParse(path);
      final file =
          File(uri != null && uri.isScheme('file') ? uri.toFilePath() : path);
      if (!file.existsSync()) return null;

      final sourceBytes = file.readAsBytesSync();
      final source = img.decodeImage(sourceBytes);
      if (source == null) return null;
      final processed = _removePhotoBackground(
        img
            .bakeOrientation(source)
            .convert(format: img.Format.uint8, numChannels: 4),
      );
      return processed == null
          ? null
          : pw.MemoryImage(img.encodePng(processed));
    } catch (_) {
      return null;
    }
  }

  static img.Image? _removePhotoBackground(img.Image source) {
    // Work on the decoded RGBA copy only. Transparent pixels can have black RGB.
    var left = source.width;
    var top = source.height;
    var right = -1;
    var bottom = -1;

    for (var y = 0; y < source.height; y++) {
      for (var x = 0; x < source.width; x++) {
        final pixel = source.getPixel(x, y);
        if (pixel.a == 0) continue;
        // Fade near-white paper gradually to retain lighter colours and thin edges.
        final darkest = pixel.r < pixel.g ? pixel.r : pixel.g;
        final ink = 255 - (darkest < pixel.b ? darkest : pixel.b);
        final coverage = ((ink - 24) / 72).clamp(0.0, 1.0);
        final alpha = (pixel.a * coverage).round();
        pixel.a = alpha;
        if (alpha > 8) {
          if (x < left) left = x;
          if (x > right) right = x;
          if (y < top) top = y;
          if (y > bottom) bottom = y;
        }
      }
    }

    if (right < left || bottom < top) return null;

    final padding = (source.width * 0.025).round().clamp(2, 16).toInt();
    left = (left - padding).clamp(0, source.width - 1).toInt();
    top = (top - padding).clamp(0, source.height - 1).toInt();
    right = (right + 1 + padding).clamp(left + 1, source.width).toInt();
    bottom = (bottom + 1 + padding).clamp(top + 1, source.height).toInt();
    return img.copyCrop(
      source,
      x: left,
      y: top,
      width: right - left,
      height: bottom - top,
    );
  }
}
