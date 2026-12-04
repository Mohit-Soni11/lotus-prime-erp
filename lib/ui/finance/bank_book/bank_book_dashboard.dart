import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../logic/finance/bank_book/bank_book_controller.dart';
import '../../../models/finance/bank_book/bank_account_model.dart';
import '../../../theme/finance/bank_book/bank_book_theme.dart';
import 'bank_book_period_controls.dart';
import 'bank_book_surface.dart';

const _ink = BankBookColors.textPrimary;
const _muted = BankBookColors.textPrimary;
const _gold = Color(0xFFB98600);

class BankBookDashboard extends StatelessWidget {
  const BankBookDashboard({super.key, required this.controller});
  final BankBookController controller;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BankBookPeriodControls(controller: controller),
          const SizedBox(height: 12),
          _ClosingBalanceCard(controller: controller),
          const SizedBox(height: 12),
          _OverviewCard(
              icon: Icons.account_balance_wallet_rounded,
              label: 'Available Bank Balance',
              value: BankAccountModel.formatAmount(
                  controller.totalAvailableBalance),
              accent: _gold,
              highlighted: true),
          const SizedBox(height: 12),
          _OverviewCard(
              icon: Icons.south_rounded,
              label: 'Period Credits',
              value: BankAccountModel.formatAmount(controller.portfolioCredits),
              accent: BankBookColors.creditAccent),
          const SizedBox(height: 12),
          _OverviewCard(
              icon: Icons.north_rounded,
              label: 'Period Debits',
              value: BankAccountModel.formatAmount(controller.portfolioDebits),
              accent: BankBookColors.debitAccent),
          const SizedBox(height: 12),
          _MovementChart(controller: controller),
        ],
      );
}

class _ClosingBalanceCard extends StatelessWidget {
  const _ClosingBalanceCard({required this.controller});
  final BankBookController controller;

  @override
  Widget build(BuildContext context) => BankBookSurface(
        child: Padding(
            padding: const EdgeInsets.all(17),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(children: [
                  Icon(Icons.account_balance_wallet_rounded, color: _gold),
                  SizedBox(width: 9),
                  Expanded(
                      child: Text('Total Available Balance',
                          style: TextStyle(
                              color: _ink, fontWeight: FontWeight.w800))),
                ]),
                const SizedBox(height: 9),
                FittedBox(
                    child: Text(
                        BankAccountModel.formatAmount(
                            controller.overallAvailableBalance),
                        style: const TextStyle(
                            color: _ink,
                            fontSize: 26,
                            fontWeight: FontWeight.w900))),
                const Divider(height: 22),
                _balanceLine('Cash', controller.cashBalance),
                const SizedBox(height: 7),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                      color: const Color(0xFFFFF4D7),
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(color: const Color(0xFFE8C873))),
                  child: _balanceLine('Bank', controller.totalAvailableBalance,
                      emphasized: true),
                ),
                if (controller.unassignedBalance.abs() > 0.005) ...[
                  const SizedBox(height: 7),
                  _balanceLine(
                      'Unassigned digital', controller.unassignedBalance),
                ],
              ],
            )),
      );

  Widget _balanceLine(String label, double amount, {bool emphasized = false}) =>
      Row(children: [
        Expanded(
            child: Text(label,
                style: TextStyle(
                    color: emphasized ? _ink : _muted,
                    fontWeight:
                        emphasized ? FontWeight.w800 : FontWeight.w600))),
        Text(BankAccountModel.formatAmount(amount),
            style: TextStyle(
                color: _ink,
                fontWeight: emphasized ? FontWeight.w900 : FontWeight.w700)),
      ]);
}

class _OverviewCard extends StatelessWidget {
  const _OverviewCard(
      {required this.icon,
      required this.label,
      required this.value,
      required this.accent,
      this.highlighted = false});
  final IconData icon;
  final String label;
  final String value;
  final Color accent;
  final bool highlighted;

  @override
  Widget build(BuildContext context) => BankBookSurface(
        highlighted: highlighted,
        child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(children: [
              Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(13)),
                  child: Icon(icon, color: accent, size: 26)),
              const SizedBox(width: 12),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(label,
                        style: const TextStyle(
                            color: _ink,
                            fontSize: 13,
                            fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(value,
                            style: const TextStyle(
                                color: _ink,
                                fontSize: 23,
                                fontWeight: FontWeight.w900))),
                  ])),
            ])),
      );
}

class _MovementChart extends StatelessWidget {
  const _MovementChart({required this.controller});
  final BankBookController controller;

  @override
  Widget build(BuildContext context) {
    final entries = [
      ('Credits', controller.portfolioCredits, BankBookColors.creditAccent),
      ('Debits', controller.portfolioDebits, BankBookColors.debitAccent),
      ('Available Bank', controller.totalAvailableBalance, _gold),
    ];
    return BankBookSurface(
        child: Padding(
      padding: const EdgeInsets.all(17),
      child: Column(children: [
        const Align(
            alignment: Alignment.centerLeft,
            child: Text('MONEY MOVEMENT',
                style: TextStyle(
                    color: _ink,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.9))),
        const SizedBox(height: 4),
        Align(
            alignment: Alignment.centerLeft,
            child: Text(controller.activeDateLabel,
                style: const TextStyle(
                    color: _muted, fontSize: 12, fontWeight: FontWeight.w700))),
        const SizedBox(height: 16),
        SizedBox(
            width: 164,
            height: 164,
            child: Stack(alignment: Alignment.center, children: [
              CustomPaint(
                  size: const Size.square(164),
                  painter: _MovementRingPainter(
                      entries.map((entry) => math.max(0.0, entry.$2)).toList(),
                      entries.map((entry) => entry.$3).toList())),
              Column(mainAxisSize: MainAxisSize.min, children: [
                Text(
                    BankAccountModel.formatAmount(
                        controller.totalAvailableBalance),
                    style: const TextStyle(
                        color: _ink,
                        fontSize: 15,
                        fontWeight: FontWeight.w900)),
                const Text('Bank balance',
                    style: TextStyle(
                        color: _muted,
                        fontSize: 12,
                        fontWeight: FontWeight.w700)),
              ]),
            ])),
        const SizedBox(height: 14),
        for (final (label, value, color) in entries)
          Padding(
              padding: const EdgeInsets.only(top: 7),
              child: Row(children: [
                CircleAvatar(radius: 5, backgroundColor: color),
                const SizedBox(width: 8),
                Expanded(
                    child: Text(label,
                        style: const TextStyle(
                            color: _ink, fontWeight: FontWeight.w700))),
                Text(BankAccountModel.formatAmount(value),
                    style: const TextStyle(
                        color: _ink, fontWeight: FontWeight.w800)),
              ])),
      ]),
    ));
  }
}

class _MovementRingPainter extends CustomPainter {
  const _MovementRingPainter(this.values, this.colors);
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
      canvas.drawArc(bounds, 0, math.pi * 2, false,
          paint..color = BankBookColors.bodyBorder);
      return;
    }
    var start = -math.pi / 2;
    for (var i = 0; i < values.length; i++) {
      final sweep = values[i] / total * math.pi * 2;
      if (sweep <= 0) continue;
      canvas.drawArc(bounds, start, sweep, false, paint..color = colors[i]);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _MovementRingPainter oldDelegate) {
    if (values.length != oldDelegate.values.length) return true;
    for (var i = 0; i < values.length; i++) {
      if (values[i] != oldDelegate.values[i]) return true;
    }
    return false;
  }
}
