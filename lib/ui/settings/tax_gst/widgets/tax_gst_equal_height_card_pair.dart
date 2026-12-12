import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

class TaxGstEqualHeightCardPair extends MultiChildRenderObjectWidget {
  TaxGstEqualHeightCardPair({
    super.key,
    required Widget left,
    required Widget right,
    this.spacing = 20,
  }) : super(children: [left, right]);

  final double spacing;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderEqualHeightCardPair(spacing);

  @override
  void updateRenderObject(
      BuildContext context, _RenderEqualHeightCardPair renderObject) {
    renderObject.spacing = spacing;
  }
}

class _CardPairParentData extends ContainerBoxParentData<RenderBox> {}

class _RenderEqualHeightCardPair extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _CardPairParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _CardPairParentData> {
  _RenderEqualHeightCardPair(this._spacing);

  double _spacing;

  set spacing(double value) {
    if (_spacing == value) return;
    _spacing = value;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _CardPairParentData) {
      child.parentData = _CardPairParentData();
    }
  }

  @override
  void performLayout() {
    assert(childCount == 2);
    final left = firstChild!;
    final right = lastChild!;
    final width = constraints.maxWidth;
    final gap = math.min(_spacing, width);
    final cardWidth = (width - gap) / 2;
    final naturalConstraints = BoxConstraints(
      minWidth: cardWidth,
      maxWidth: cardWidth,
      maxHeight: constraints.maxHeight,
    );
    left.layout(naturalConstraints, parentUsesSize: true);
    right.layout(naturalConstraints, parentUsesSize: true);

    final height = math.max(left.size.height, right.size.height);
    size = constraints.constrain(Size(width, height));
    final equalConstraints = BoxConstraints.tightFor(
      width: cardWidth,
      height: size.height,
    );
    if (left.size.height != size.height) {
      left.layout(equalConstraints, parentUsesSize: true);
    }
    if (right.size.height != size.height) {
      right.layout(equalConstraints, parentUsesSize: true);
    }
    (left.parentData! as _CardPairParentData).offset = Offset.zero;
    (right.parentData! as _CardPairParentData).offset =
        Offset(cardWidth + gap, 0);
  }

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}
