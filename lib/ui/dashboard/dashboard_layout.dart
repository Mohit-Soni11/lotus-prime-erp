import 'package:flutter/material.dart';
import '../../theme/lotus_tokens.dart';

/// Measure the space available after the sidebar, including while it animates.
class DashboardLayout extends StatelessWidget {
  const DashboardLayout({
    super.key,
    required this.metrics,
    required this.rates,
    required this.counter,
    required this.identity,
    required this.shortcuts,
    required this.payments,
    required this.cash,
  });

  final List<Widget> metrics;
  final Widget rates, counter, identity, shortcuts, payments, cash;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final gap = LotusLayout.gap(box.maxWidth);
        final inset = LotusLayout.inset(box.maxWidth);
        final width =
            (box.maxWidth - 2 * inset).clamp(1.0, LotusLayout.contentMax);
        final split = width >= 710;
        final side = (width * .295).clamp(width < 930 ? 280.0 : 306.0, 414.0);
        final main = split ? width - side - gap : width;
        final columns = main >= 560
            ? 4
            : main >= 295
                ? 2
                : 1;
        final spacing = main < 760 ? 10.0 : 14.0;
        final cell = (main - (columns - 1) * spacing) / columns;
        final summary = Column(children: [
          for (var i = 0; i < metrics.length; i += columns) ...[
            if (i > 0) SizedBox(height: spacing),
            Row(children: [
              for (var j = i; j < i + columns && j < metrics.length; j++) ...[
                if (j > i) SizedBox(width: spacing),
                SizedBox(
                    width: cell, child: RepaintBoundary(child: metrics[j])),
              ]
            ]),
          ],
        ]);

        return SingleChildScrollView(
          key: const PageStorageKey('dashboard-scroll'),
          padding: EdgeInsets.all(inset),
          child: Center(
              child: SizedBox(
            width: width,
            child: split
                ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    SizedBox(
                        width: main,
                        child: _stack([summary, rates, counter, cash], gap)),
                    SizedBox(width: gap),
                    Expanded(
                        child: _stack([identity, shortcuts, payments], gap)),
                  ])
                : _stack([
                    summary,
                    shortcuts,
                    identity,
                    rates,
                    counter,
                    cash,
                    payments
                  ], gap),
          )),
        );
      });

  Widget _stack(List<Widget> cards, double gap) => Column(children: [
        for (var i = 0; i < cards.length; i++) ...[
          if (i > 0) SizedBox(height: gap),
          SizedBox(
              width: double.infinity, child: RepaintBoundary(child: cards[i])),
        ]
      ]);
}
