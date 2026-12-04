import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

abstract final class CashBookDesign {
  static const ink = Color(0xFF0B1220);
  static const gold = Color(0xFFB98600);
  static const green = Color(0xFF059669);
  static const red = Color(0xFFDC2626);
  static const background = Color(0xFFF9F6F0);
  static const border = Color(0xFFE5E0D8);

  static String money(double value) => NumberFormat.currency(
        locale: 'en_IN',
        symbol: '₹',
        decimalDigits: 2,
      ).format(value);
}

class CashBookSurface extends StatelessWidget {
  const CashBookSurface(
      {super.key, required this.child, this.highlighted = false});
  final Widget child;
  final bool highlighted;

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
          color: highlighted ? const Color(0xFFFFF8E6) : Colors.white,
          border: Border.all(color: CashBookDesign.border),
          borderRadius: BorderRadius.circular(14),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0B263447),
              blurRadius: 10,
              offset: Offset(0, 3),
            )
          ],
        ),
        child: child,
      );
}

class CashBookMetric extends StatelessWidget {
  const CashBookMetric(
      {super.key,
      required this.label,
      required this.value,
      required this.icon,
      required this.accent,
      this.highlighted = false});
  final String label;
  final double? value;
  final IconData icon;
  final Color accent;
  final bool highlighted;

  @override
  Widget build(BuildContext context) => CashBookSurface(
        highlighted: highlighted,
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Row(children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(13)),
              child: Icon(icon, color: accent),
            ),
            const SizedBox(width: 12),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(label,
                      style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: CashBookDesign.ink)),
                  const SizedBox(height: 4),
                  FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                          value == null ? '—' : CashBookDesign.money(value!),
                          style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              color: CashBookDesign.ink))),
                ])),
          ]),
        ),
      );
}
