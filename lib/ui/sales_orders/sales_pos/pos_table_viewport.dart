import 'package:flutter/material.dart';

/// Keep editable cells and their headings aligned and readable on laptops.
class PosTableViewport extends StatefulWidget {
  const PosTableViewport(
      {super.key, required this.child, required this.minWidth});
  final Widget child;
  final double minWidth;
  @override
  State<PosTableViewport> createState() => _PosTableViewportState();
}

class _PosTableViewportState extends State<PosTableViewport> {
  final _controller = ScrollController();
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final width =
            widget.minWidth * MediaQuery.textScalerOf(context).scale(14) / 14;
        if (width <= box.maxWidth) return widget.child;
        return RawScrollbar(
            thumbColor: const Color(0xFF53748F),
            trackColor: const Color(0xFFE4EAF0),
            trackVisibility: true,
            interactive: true,
            thickness: 10,
            radius: const Radius.circular(6),
            controller: _controller,
            thumbVisibility: true,
            child: ScrollConfiguration(
                behavior:
                    ScrollConfiguration.of(context).copyWith(scrollbars: false),
                child: SingleChildScrollView(
                    controller: _controller,
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.only(bottom: 12),
                    child: SizedBox(width: width, child: widget.child))));
      });
}
