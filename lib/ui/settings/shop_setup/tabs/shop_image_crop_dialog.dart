import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:lotus_erp/theme/lotus_tokens.dart';

typedef ShopImageResult = ({Uint8List bytes, String shape});

enum _Frame { wide, square, circle }

class ShopImageCropDialog extends StatefulWidget {
  const ShopImageCropDialog({
    super.key,
    required this.bytes,
    required this.isSignature,
    required this.initialShape,
    this.reEditing = false,
  });

  final Uint8List bytes;
  final bool isSignature;
  final String initialShape;
  final bool reEditing;

  @override
  State<ShopImageCropDialog> createState() => _ShopImageCropDialogState();
}

class _ShopImageCropDialogState extends State<ShopImageCropDialog> {
  ui.Image? _image;
  String? _error;
  bool _saving = false;
  late _Frame _frame;
  int _turns = 0;
  double _zoom = 1;
  Offset _shift = Offset.zero;
  double _startZoom = 1;

  @override
  void initState() {
    super.initState();
    _frame = widget.isSignature
        ? _Frame.wide
        : widget.initialShape == 'circle'
            ? _Frame.circle
            : _Frame.square;
    if (widget.reEditing) {
      _frame = widget.initialShape == 'circle' ? _Frame.circle : _Frame.square;
    }
    _load();
  }

  Future<void> _load() async {
    try {
      final buffer = await ui.ImmutableBuffer.fromUint8List(widget.bytes);
      try {
        final descriptor = await ui.ImageDescriptor.encoded(buffer);
        try {
          final longest = math.max(descriptor.width, descriptor.height);
          final scale = math.min(1.0, 3072 / longest);
          final codec = await descriptor.instantiateCodec(
            targetWidth: math.max(1, (descriptor.width * scale).round()),
            targetHeight: math.max(1, (descriptor.height * scale).round()),
          );
          try {
            final image = (await codec.getNextFrame()).image;
            if (!mounted) {
              image.dispose();
              return;
            }
            setState(() {
              _image = image;
              if (widget.reEditing &&
                  widget.isSignature &&
                  image.width > image.height) {
                _frame = _Frame.wide;
              }
            });
          } finally {
            codec.dispose();
          }
        } finally {
          descriptor.dispose();
        }
      } finally {
        buffer.dispose();
      }
    } catch (_) {
      if (mounted) {
        setState(() =>
            _error = 'Cannot open this image. Choose another JPG or PNG.');
      }
    }
  }

  @override
  void dispose() {
    _image?.dispose();
    super.dispose();
  }

  _CropPainter get _crop => _CropPainter(_image!, _frame, _turns, _zoom, _shift,
      insetCorners: !widget.reEditing || widget.initialShape != 'circle');

  void _fit({int? turns, _Frame? frame}) {
    setState(() {
      _turns = turns ?? _turns;
      _frame = frame ?? _frame;
      _zoom = 1;
      _shift = Offset.zero;
    });
  }

  void _move(double zoom,
      {Offset focus = Offset.zero, Offset delta = Offset.zero}) {
    setState(() {
      final old = _zoom;
      _zoom = zoom.clamp(0.5, 12.0);
      final next = focus + (_shift - focus) * (_zoom / old) + delta;
      // Use fractions of the frame so resizing the window preserves the crop.
      final drawn = _crop.drawSize(Size(_crop.ratio, 1));
      final dx = drawn.width / _crop.ratio / 2;
      final dy = drawn.height / 2;
      _shift = Offset(next.dx.clamp(-dx, dx), next.dy.clamp(-dy, dy));
    });
  }

  Future<void> _apply() async {
    if (_saving || _image == null) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final bytes = await _crop.png();
      if (!mounted) return;
      // The profile stores rectangular images under the existing square shape.
      Navigator.pop<ShopImageResult>(context, (
        bytes: bytes,
        shape: _frame == _Frame.circle ? 'circle' : 'square',
      ));
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = 'Could not prepare the image. Please retry.';
        });
      }
    }
  }

  Widget _preview() {
    final crop = _crop;
    final circle = _frame == _Frame.circle;
    return Center(
      child: AspectRatio(
        aspectRatio: crop.ratio,
        child: LayoutBuilder(builder: (context, box) {
          Offset fraction(Offset p) =>
              Offset(p.dx / box.maxWidth, p.dy / box.maxHeight);
          Offset focus(Offset p) => fraction(p) - const Offset(.5, .5);
          return MouseRegion(
            cursor: SystemMouseCursors.grab,
            child: Listener(
              onPointerSignal: (event) {
                if (event is PointerScrollEvent) {
                  GestureBinding.instance.pointerSignalResolver.register(event,
                      (_) {
                    _move(_zoom * math.exp(-event.scrollDelta.dy * .0015),
                        focus: focus(event.localPosition));
                  });
                }
              },
              child: GestureDetector(
                key: const ValueKey('shop-crop-frame'),
                behavior: HitTestBehavior.opaque,
                onScaleStart: (_) => _startZoom = _zoom,
                onScaleUpdate: (details) => _move(_startZoom * details.scale,
                    focus: focus(details.localFocalPoint),
                    delta: fraction(details.focalPointDelta)),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: circle ? BoxShape.circle : BoxShape.rectangle,
                    boxShadow: const [
                      BoxShadow(color: Colors.black12, blurRadius: 12)
                    ],
                  ),
                  child: CustomPaint(painter: crop),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _tools() {
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      children: [
        SegmentedButton<_Frame>(
          showSelectedIcon: false,
          segments: [
            if (widget.isSignature)
              const ButtonSegment(value: _Frame.wide, label: Text('Wide')),
            const ButtonSegment(value: _Frame.square, label: Text('Square')),
            if (!widget.isSignature ||
                (widget.reEditing && widget.initialShape == 'circle'))
              const ButtonSegment(value: _Frame.circle, label: Text('Circle')),
          ],
          selected: {_frame},
          onSelectionChanged: (values) => _fit(frame: values.single),
        ),
        Wrap(children: [
          TextButton.icon(
              onPressed: () => _fit(turns: (_turns + 1) % 4),
              icon: const Icon(Icons.rotate_right),
              label: const Text('Rotate')),
          TextButton.icon(
              onPressed: () => _fit(turns: 0),
              icon: const Icon(Icons.restart_alt),
              label: const Text('Reset')),
        ]),
      ],
    );
  }

  Widget _controls() {
    return LayoutBuilder(builder: (context, box) {
      final height = (box.maxHeight - (box.maxWidth < 460 ? 204 : 154))
          .clamp(150.0, 400.0);
      return SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          _tools(),
          const SizedBox(height: 8),
          Container(
            height: height,
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              color: LotusColors.label,
              borderRadius: LotusLayout.radius,
            ),
            child: _preview(),
          ),
          Row(children: [
            IconButton(
                tooltip: 'Zoom out',
                onPressed: () => _move(_zoom / 1.2),
                icon: const Icon(Icons.remove_circle_outline)),
            Expanded(
                child: Slider(
              min: math.log(.5),
              max: math.log(12),
              value: math.log(_zoom),
              onChanged: (value) => _move(math.exp(value)),
            )),
            IconButton(
                tooltip: 'Zoom in',
                onPressed: () => _move(_zoom * 1.2),
                icon: const Icon(Icons.add_circle_outline)),
            SizedBox(
                width: 58,
                child: Text('${(_zoom * 100).round()}%',
                    textAlign: TextAlign.end,
                    style: const TextStyle(fontWeight: FontWeight.bold))),
          ]),
          const Text('Drag to position. Scroll or use the slider to zoom.',
              textAlign: TextAlign.center,
              style: TextStyle(color: LotusColors.secondaryInk)),
        ]),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final name = widget.isSignature ? 'signature' : 'logo';
    final scheme = ColorScheme.fromSeed(
        seedColor: LotusColors.gold,
        primary: LotusColors.ink,
        secondaryContainer: LotusColors.goldLight,
        onSecondaryContainer: LotusColors.ink);
    return PopScope(
      canPop: !_saving,
      child: Theme(
        data: ThemeData(
            colorScheme: scheme,
            fontFamily: Theme.of(context).textTheme.bodyMedium?.fontFamily),
        child: Dialog(
          insetPadding: const EdgeInsets.all(12),
          backgroundColor: Colors.white,
          clipBehavior: Clip.antiAlias,
          shape: const RoundedRectangleBorder(
              borderRadius: LotusLayout.cardRadius),
          child: SizedBox(
              width: 720,
              height: 640,
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ColoredBox(
                        color: LotusColors.ink,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(18, 6, 8, 6),
                          child: Row(children: [
                            const Icon(Icons.crop, color: LotusColors.gold),
                            const SizedBox(width: 12),
                            Expanded(
                                child: Text('Adjust $name',
                                    style: LotusType.title)),
                            IconButton(
                                tooltip: 'Close',
                                color: Colors.white,
                                onPressed: _saving
                                    ? null
                                    : () => Navigator.pop(context),
                                icon: const Icon(Icons.close)),
                          ]),
                        )),
                    Expanded(
                        child: _image != null
                            ? AbsorbPointer(
                                absorbing: _saving, child: _controls())
                            : _error == null
                                ? const Center(
                                    child: CircularProgressIndicator())
                                : const SizedBox()),
                    if (_error != null)
                      Padding(
                          padding: const EdgeInsets.all(12),
                          child: Text(_error!,
                              style:
                                  const TextStyle(color: LotusColors.error))),
                    const Divider(height: 1, color: LotusColors.label),
                    Padding(
                        padding: const EdgeInsets.all(12),
                        child: Wrap(
                          alignment: WrapAlignment.end,
                          spacing: 10,
                          children: [
                            TextButton(
                                onPressed: _saving
                                    ? null
                                    : () => Navigator.pop(context),
                                child: const Text('Cancel')),
                            FilledButton.icon(
                              style: FilledButton.styleFrom(
                                  backgroundColor: LotusColors.gold,
                                  foregroundColor: LotusColors.ink,
                                  shape: const RoundedRectangleBorder(
                                      borderRadius: LotusLayout.radius)),
                              onPressed:
                                  _saving || _image == null ? null : _apply,
                              icon: _saving
                                  ? const SizedBox.square(
                                      dimension: 16,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2))
                                  : const Icon(Icons.check),
                              label: Text('Use $name'),
                            ),
                          ],
                        )),
                  ])),
        ),
      ),
    );
  }
}

// The on-screen preview and exported PNG use exactly the same transform.
// Only the editor paints a paper background, keeping transparent PNGs transparent.
class _CropPainter extends CustomPainter {
  const _CropPainter(this.image, this.frame, this.turns, this.zoom, this.shift,
      {required this.insetCorners});
  final bool insetCorners;

  final ui.Image image;
  final _Frame frame;
  final int turns;
  final double zoom;
  final Offset shift;

  double get ratio => frame == _Frame.wide ? 3 : 1;

  Size drawSize(Size size) {
    final original = Size(image.width.toDouble(), image.height.toDouble());
    final source = turns.isOdd ? original.flipped : original;
    final scale = insetCorners && frame == _Frame.circle
        ? size.width / Offset(source.width, source.height).distance
        : math.min(size.width / source.width, size.height / source.height);
    return source * (scale * zoom);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    canvas.save();
    if (frame == _Frame.circle) {
      canvas.clipPath(Path()..addOval(bounds));
    } else {
      canvas.clipRect(bounds);
    }
    canvas.translate(
        size.width * (.5 + shift.dx), size.height * (.5 + shift.dy));
    canvas.rotate(turns * math.pi / 2);
    final drawn = drawSize(size);
    final target = turns.isOdd ? drawn.flipped : drawn;
    canvas.drawImageRect(
        image,
        Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
        Rect.fromCenter(
            center: Offset.zero, width: target.width, height: target.height),
        Paint()..filterQuality = FilterQuality.medium);
    canvas.restore();
  }

  Future<Uint8List> png() async {
    final width = frame == _Frame.wide ? 1536 : 1024;
    final height = (width / ratio).round();
    final recorder = ui.PictureRecorder();
    paint(Canvas(recorder), Size(width.toDouble(), height.toDouble()));
    final picture = recorder.endRecording();
    try {
      final output = await picture.toImage(width, height);
      try {
        final data = await output.toByteData(format: ui.ImageByteFormat.png);
        if (data == null) throw StateError('PNG export failed');
        return Uint8List.sublistView(data);
      } finally {
        output.dispose();
      }
    } finally {
      picture.dispose();
    }
  }

  @override
  bool shouldRepaint(_CropPainter old) =>
      insetCorners != old.insetCorners ||
      image != old.image ||
      frame != old.frame ||
      turns != old.turns ||
      zoom != old.zoom ||
      shift != old.shift;
}
