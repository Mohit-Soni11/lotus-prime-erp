import 'dart:io';
import 'dart:typed_data';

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
      if (source == null) return pw.MemoryImage(sourceBytes);

      final processed = _removePhotoBackground(source);
      return pw.MemoryImage(Uint8List.fromList(img.encodePng(processed)));
    } catch (_) {
      return null;
    }
  }

  static img.Image _removePhotoBackground(img.Image source) {
    final output = img.Image(
      width: source.width,
      height: source.height,
      numChannels: 4,
    );
    var left = source.width;
    var top = source.height;
    var right = -1;
    var bottom = -1;

    for (var y = 0; y < source.height; y++) {
      for (var x = 0; x < source.width; x++) {
        final pixel = source.getPixel(x, y);
        final red = pixel.r.toInt();
        final green = pixel.g.toInt();
        final blue = pixel.b.toInt();
        final luminance = (red * 299 + green * 587 + blue * 114) ~/ 1000;
        final maximum = red > green
            ? (red > blue ? red : blue)
            : (green > blue ? green : blue);
        final minimum = red < green
            ? (red < blue ? red : blue)
            : (green < blue ? green : blue);
        final chroma = maximum - minimum;
        final isBlueInk = blue > red + 12 && blue > green + 3 && chroma > 18;
        final isDarkInk = luminance < 88 && chroma < 70;

        var alpha = 0;
        if (isBlueInk) {
          alpha = ((blue - red - 8) * 10).clamp(0, 255).toInt();
        } else if (isDarkInk) {
          alpha = ((96 - luminance) * 8).clamp(0, 255).toInt();
        }

        output.setPixelRgba(x, y, red, green, blue, alpha);
        if (alpha > 8) {
          if (x < left) left = x;
          if (x > right) right = x;
          if (y < top) top = y;
          if (y > bottom) bottom = y;
        }
      }
    }

    if (right < left || bottom < top) return source;

    final padding = (source.width * 0.025).round().clamp(2, 16).toInt();
    left = (left - padding).clamp(0, source.width - 1).toInt();
    top = (top - padding).clamp(0, source.height - 1).toInt();
    right = (right + padding).clamp(left + 1, source.width).toInt();
    bottom = (bottom + padding).clamp(top + 1, source.height).toInt();
    return img.copyCrop(
      output,
      x: left,
      y: top,
      width: right - left,
      height: bottom - top,
    );
  }
}
