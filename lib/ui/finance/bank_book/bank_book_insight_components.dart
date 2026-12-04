import 'package:flutter/material.dart';

import '../../../theme/finance/bank_book/bank_book_theme.dart';
import 'bank_book_surface.dart';

const bankBookInk = BankBookColors.textPrimary;
const bankBookGold = Color(0xFFB98600);

class BankBookMetricTile extends StatelessWidget {
  const BankBookMetricTile(
      {super.key,
      required this.label,
      required this.value,
      required this.icon,
      this.caption,
      this.accent = bankBookGold,
      this.highlighted = false});

  final String label;
  final String value;
  final String? caption;
  final IconData icon;
  final Color accent;
  final bool highlighted;

  @override
  Widget build(BuildContext context) => BankBookSurface(
        highlighted: highlighted,
        child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.13),
                          borderRadius: BorderRadius.circular(10)),
                      child: Icon(icon, color: accent, size: 20)),
                  const SizedBox(width: 9),
                  Expanded(
                      child: Text(label,
                          style: const TextStyle(
                              color: bankBookInk,
                              fontSize: 13,
                              fontWeight: FontWeight.w800))),
                ]),
                const SizedBox(height: 12),
                FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(value,
                        style: const TextStyle(
                            color: bankBookInk,
                            fontSize: 23,
                            fontWeight: FontWeight.w900))),
                if (caption != null) ...[
                  const SizedBox(height: 5),
                  Text(caption!,
                      style: const TextStyle(
                          color: bankBookInk,
                          fontSize: 12,
                          fontWeight: FontWeight.w700)),
                ],
              ],
            )),
      );
}

class BankBookInsightSection extends StatelessWidget {
  const BankBookInsightSection(
      {super.key, required this.title, required this.child, this.subtitle});

  final String title;
  final String? subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) => BankBookSurface(
        child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        color: bankBookInk,
                        fontSize: 17,
                        fontWeight: FontWeight.w900)),
                if (subtitle != null) ...[
                  const SizedBox(height: 4),
                  Text(subtitle!,
                      style: const TextStyle(
                          color: bankBookInk,
                          fontSize: 12,
                          fontWeight: FontWeight.w700)),
                ],
                const SizedBox(height: 14),
                child,
              ],
            )),
      );
}

class BankBookBreakdownRow extends StatelessWidget {
  const BankBookBreakdownRow(
      {super.key,
      required this.label,
      required this.amount,
      required this.fraction,
      required this.color,
      this.caption});

  final String label;
  final String amount;
  final double fraction;
  final Color color;
  final String? caption;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 15),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
                width: 8,
                height: 8,
                decoration:
                    BoxDecoration(color: color, shape: BoxShape.circle)),
            const SizedBox(width: 8),
            Expanded(
                child: Text(label,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: bankBookInk,
                        fontSize: 13,
                        fontWeight: FontWeight.w800))),
            Text(amount,
                style: const TextStyle(
                    color: bankBookInk,
                    fontSize: 13,
                    fontWeight: FontWeight.w900)),
          ]),
          if (caption != null) ...[
            const SizedBox(height: 3),
            Text(caption!,
                style: const TextStyle(
                    color: bankBookInk,
                    fontSize: 12,
                    fontWeight: FontWeight.w700)),
          ],
          const SizedBox(height: 7),
          ClipRRect(
              borderRadius: BorderRadius.circular(5),
              child: LinearProgressIndicator(
                  value: fraction.clamp(0.0, 1.0),
                  minHeight: 7,
                  backgroundColor: BankBookColors.bodyBg,
                  valueColor: AlwaysStoppedAnimation<Color>(color))),
        ]),
      );
}

class BankBookExportButton extends StatelessWidget {
  const BankBookExportButton(
      {super.key, required this.enabled, required this.onExport});
  final bool enabled;
  final ValueChanged<String> onExport;

  @override
  Widget build(BuildContext context) => PopupMenuButton<String>(
        enabled: enabled,
        color: Colors.white,
        surfaceTintColor: Colors.white,
        tooltip: 'Download or print report',
        onSelected: onExport,
        itemBuilder: (_) => const [
          PopupMenuItem(
              value: 'csv',
              child: Text('Download CSV',
                  style: TextStyle(
                      color: bankBookInk, fontWeight: FontWeight.w800))),
          PopupMenuItem(
              value: 'pdf',
              child: Text('Print / Save PDF',
                  style: TextStyle(
                      color: bankBookInk, fontWeight: FontWeight.w800))),
        ],
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
          decoration: BoxDecoration(
              color: const Color(0xFFFFF3D4),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: bankBookGold)),
          child: const Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.download_rounded, size: 17, color: bankBookInk),
            SizedBox(width: 7),
            Text('Export',
                style: TextStyle(
                    color: bankBookInk,
                    fontSize: 13,
                    fontWeight: FontWeight.w800)),
            SizedBox(width: 4),
            Icon(Icons.expand_more_rounded, size: 17, color: bankBookInk),
          ]),
        ),
      );
}
