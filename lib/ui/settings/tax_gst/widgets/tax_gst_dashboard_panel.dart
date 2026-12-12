import 'package:flutter/material.dart';

abstract final class TaxGstDashboardPalette {
  static const canvas = Color(0xFFFAF7F1);
  static const ink = Color(0xFF101827);
  static const muted = Color(0xFF536078);
  static const gold = Color(0xFFC99100);
  static const goldLight = Color(0xFFFFF1D5);
  static const border = Color(0xFFD8D0C2);
  static const surface = Color(0xFFFFFFFF);
  static const inputSurface = Color(0xFFFBFAF7);
}

class TaxGstDashboardPanel extends StatelessWidget {
  const TaxGstDashboardPanel({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: TaxGstDashboardPalette.border),
          borderRadius: BorderRadius.circular(18),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0D5B451C),
              blurRadius: 16,
              offset: Offset(0, 5),
            ),
          ],
        ),
        child: DefaultTextStyle.merge(
          style: const TextStyle(color: TaxGstDashboardPalette.ink),
          child: child,
        ),
      );
}

class TaxGstPanelHeading extends StatelessWidget {
  const TaxGstPanelHeading({
    super.key,
    required this.icon,
    required this.title,
    this.action,
  });

  final IconData icon;
  final String title;
  final Widget? action;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          final heading = Row(children: [
            Container(
              width: 42,
              height: 42,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: TaxGstDashboardPalette.goldLight,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, color: TaxGstDashboardPalette.gold, size: 22),
            ),
            const SizedBox(width: 11),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          color: TaxGstDashboardPalette.ink,
                          fontSize: 20,
                          fontWeight: FontWeight.w800)),
                ],
              ),
            ),
          ]);
          if (action == null) return heading;
          if (constraints.maxWidth >= 490) {
            return Row(children: [
              Expanded(child: heading),
              const SizedBox(width: 12),
              action!,
            ]);
          }
          return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                heading,
                const SizedBox(height: 10),
                Align(alignment: Alignment.centerRight, child: action!),
              ]);
        },
      );
}
