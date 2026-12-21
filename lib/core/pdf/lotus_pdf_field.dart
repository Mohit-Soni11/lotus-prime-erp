import 'package:pdf/widgets.dart' as pw;

import 'lotus_pdf_text_renderer.dart';

/// Keeps shaping and layout on the same font metrics for a receipt field
/// or a column of multilingual customer details.
class LotusPdfField {
  const LotusPdfField._(this._renderer, this._style, this._width);

  final LotusPdfTextRenderer _renderer;
  final pw.TextStyle _style;
  final double _width;

  static Future<LotusPdfField> prepare(
    Iterable<String> values, {
    required pw.TextStyle style,
    required double maxWidth,
  }) async {
    final renderer = await LotusPdfTextRenderer.create();
    await renderer.warmTextLines(values.toSet(), specs: [
      LotusPdfTextSpec.fromStyle(style, maxWidth: maxWidth),
    ]);
    return LotusPdfField._(renderer, style, maxWidth);
  }

  pw.Widget call(String value) =>
      _renderer.text(value, style: _style, maxWidth: _width);
}
