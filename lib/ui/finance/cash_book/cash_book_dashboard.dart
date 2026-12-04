import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../logic/finance/cash_book/cash_book_dashboard_controller.dart';
import 'cash_book_available_balance_card.dart';
import 'cash_book_design.dart';

class CashBookDashboard extends StatelessWidget {
  const CashBookDashboard({super.key, required this.controller});
  final CashBookDashboardController controller;

  Future<void> _pickDate(BuildContext context) async {
    final date = await showDatePicker(
      context: context,
      initialDate: controller.activeDate.isAfter(DateTime.now())
          ? DateTime.now()
          : controller.activeDate,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (date != null) controller.setDate(date);
  }

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CashBookSurface(
              child: Padding(
            padding: const EdgeInsets.all(3),
            child: Row(children: [
              for (final item in const [
                (CashBookPeriod.day, 'Day'),
                (CashBookPeriod.month, 'Month'),
                (CashBookPeriod.year, 'Year'),
              ])
                Expanded(
                    child: InkWell(
                  onTap: () => controller.setPeriod(item.$1),
                  borderRadius: BorderRadius.circular(10),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    height: 38,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: controller.period == item.$1
                          ? CashBookDesign.gold
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(item.$2,
                        style: TextStyle(
                            color: controller.period == item.$1
                                ? Colors.white
                                : CashBookDesign.ink,
                            fontWeight: FontWeight.w800)),
                  ),
                )),
            ]),
          )),
          const SizedBox(height: 12),
          CashBookSurface(
              child: SizedBox(
                  height: 46,
                  child: Row(children: [
                    IconButton(
                        tooltip: 'Previous period',
                        onPressed: () => controller.navigate(-1),
                        icon: const Icon(Icons.chevron_left_rounded)),
                    Expanded(
                        child: InkWell(
                            onTap: () => _pickDate(context),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Flexible(
                                    child: Text(controller.periodLabel,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                            color: CashBookDesign.ink))),
                                const SizedBox(width: 5),
                                const Icon(Icons.calendar_month_outlined,
                                    size: 16),
                              ],
                            ))),
                    IconButton(
                        tooltip: 'Next period',
                        onPressed: controller.canNavigateNext
                            ? () => controller.navigate(1)
                            : null,
                        icon: const Icon(Icons.chevron_right_rounded)),
                  ]))),
          const SizedBox(height: 12),
          CashBookAvailableBalanceCard(controller: controller),
          const SizedBox(height: 12),
          CashBookMetric(
              label: 'Current Cash Balance',
              value: controller.currentCashBalance,
              icon: Icons.savings_rounded,
              accent: CashBookDesign.gold,
              highlighted: true),
          const SizedBox(height: 12),
          CashBookMetric(
              label: 'Period Cash In',
              value: controller.loading ? null : controller.summary.totalIncome,
              icon: Icons.south_rounded,
              accent: CashBookDesign.green),
          const SizedBox(height: 12),
          CashBookMetric(
              label: 'Period Cash Out',
              value:
                  controller.loading ? null : controller.summary.totalExpense,
              icon: Icons.north_rounded,
              accent: CashBookDesign.red),
          const SizedBox(height: 12),
          _CashMovementChart(controller: controller),
        ],
      );
}

class _CashMovementChart extends StatelessWidget {
  const _CashMovementChart({required this.controller});
  final CashBookDashboardController controller;

  @override
  Widget build(BuildContext context) {
    final summary = controller.summary;
    final entries = [
      ('Cash In', summary.totalIncome, CashBookDesign.green),
      ('Cash Out', summary.totalExpense, CashBookDesign.red),
      ('Closing Cash', summary.closingBalance, CashBookDesign.gold),
    ];
    return CashBookSurface(
        child: Padding(
      padding: const EdgeInsets.all(17),
      child: Column(children: [
        const Align(
            alignment: Alignment.centerLeft,
            child: Text('MONEY MOVEMENT',
                style: TextStyle(
                    color: CashBookDesign.ink,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8))),
        Align(
            alignment: Alignment.centerLeft,
            child: Text(controller.periodLabel,
                style: const TextStyle(
                    color: CashBookDesign.ink, fontWeight: FontWeight.w700))),
        const SizedBox(height: 16),
        SizedBox(
            width: 164,
            height: 164,
            child: Stack(alignment: Alignment.center, children: [
              CustomPaint(
                  size: const Size.square(164),
                  painter: _RingPainter(
                      entries.map((e) => math.max(0.0, e.$2)).toList(),
                      entries.map((e) => e.$3).toList())),
              Column(mainAxisSize: MainAxisSize.min, children: [
                Text(
                    controller.loading
                        ? '—'
                        : CashBookDesign.money(summary.closingBalance),
                    style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 15,
                        color: CashBookDesign.ink)),
                const Text('Closing cash',
                    style: TextStyle(
                        color: CashBookDesign.ink,
                        fontWeight: FontWeight.w700)),
              ]),
            ])),
        const SizedBox(height: 12),
        for (final entry in entries)
          Padding(
              padding: const EdgeInsets.only(top: 7),
              child: Row(children: [
                CircleAvatar(radius: 5, backgroundColor: entry.$3),
                const SizedBox(width: 8),
                Expanded(
                    child: Text(entry.$1,
                        style: const TextStyle(
                            color: CashBookDesign.ink,
                            fontWeight: FontWeight.w700))),
                Text(CashBookDesign.money(entry.$2),
                    style: const TextStyle(
                        color: CashBookDesign.ink,
                        fontWeight: FontWeight.w800)),
              ])),
      ]),
    ));
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter(this.values, this.colors);
  final List<double> values;
  final List<Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Rect.fromLTWH(12, 12, size.width - 24, size.height - 24);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 19;
    final total = values.fold<double>(0, (sum, value) => sum + value);
    if (total <= 0) {
      canvas.drawArc(
          bounds, 0, 2 * math.pi, false, paint..color = CashBookDesign.border);
      return;
    }
    var start = -math.pi / 2;
    for (var i = 0; i < values.length; i++) {
      final sweep = values[i] / total * 2 * math.pi;
      if (sweep <= 0) continue;
      canvas.drawArc(bounds, start, sweep, false, paint..color = colors[i]);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) {
    if (values.length != old.values.length) return true;
    for (var i = 0; i < values.length; i++) {
      if (values[i] != old.values[i]) return true;
    }
    return false;
  }
}
