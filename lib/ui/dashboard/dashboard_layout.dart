import 'dashboard_metric.dart';
import 'package:flutter/material.dart';
import '../../theme/lotus_tokens.dart';
import '../shared/workspace_card_motion.dart';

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
        final width = (box.maxWidth - 2 * inset).clamp(1.0, double.infinity);
        final split = width >= 710;
        final side =
            (width * .285).clamp(width < 930 ? 280.0 : 306.0, double.infinity);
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
                SizedBox(width: cell, child: _card(metrics[j])),
              ]
            ]),
          ],
        ]);

        final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
        final summaryHeight = DashboardMetric.heightFor(context);
        // Only the left panel determines the height. The right follows in the same layout pass.
        Widget pair(Widget left, Widget right, {bool limitOnly = false}) =>
            Stack(children: [
              SizedBox(
                  width: width,
                  child: Align(
                      alignment: Alignment.topLeft,
                      child: SizedBox(width: main, child: left))),
              Positioned.fill(
                  left: main + gap,
                  child: limitOnly
                      ? Align(alignment: Alignment.topCenter, child: right)
                      : right),
            ]);
        return SingleChildScrollView(
          key: const PageStorageKey('dashboard-scroll'),
          padding: EdgeInsets.all(inset),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (split) ...[
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SizedBox(width: main, child: summary),
                SizedBox(width: gap),
                Expanded(
                    child: ConstrainedBox(
                        constraints: BoxConstraints(minHeight: summaryHeight),
                        child: _card(identity))),
              ]),
              SizedBox(height: gap),
              pair(
                  ConstrainedBox(
                      constraints: BoxConstraints(
                          minHeight: 244 + 40 * (scale - 1).clamp(0, 2)),
                      child: _card(rates)),
                  _card(shortcuts)),
              SizedBox(height: gap),
              pair(
                  Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _card(counter),
                        SizedBox(height: gap),
                        _card(cash),
                      ]),
                  _card(payments),
                  limitOnly: true),
            ] else ...[
              summary,
              for (final child in [
                shortcuts,
                identity,
                rates,
                counter,
                cash,
                payments
              ]) ...[SizedBox(height: gap), _card(child)]
            ]
          ]),
        );
      });
  Widget _card(Widget child) =>
      WorkspaceCardMotion(child: RepaintBoundary(child: child));
}
