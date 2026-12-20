import 'package:flutter/material.dart';
import '../../../theme/sales/sales_pos_theme/sales_pos_theme.dart';

class PosMetalTotal extends StatelessWidget {
  const PosMetalTotal(this.name, this.weight, this.amount, this.accent,
      {super.key,
      required this.isGrams,
      this.wtLabel = 'Fine:',
      this.isWholesale = false});
  final String name, wtLabel;
  final double weight, amount;
  final Color accent;
  final bool isGrams, isWholesale;

  @override
  Widget build(BuildContext context) {
    final border = Color.lerp(accent, Colors.black, .32)!;
    const style = TextStyle(
        fontWeight: FontWeight.w800,
        color: Colors.black,
        fontSize: SalesPosStyles.fontLabel);
    return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: border, width: 1.4),
            borderRadius: BorderRadius.circular(10)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(isWholesale ? '$name INWARD' : '$name TOTAL', style: style),
          const SizedBox(height: 4),
          Wrap(
              spacing: 12,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                    '$wtLabel ${weight.toStringAsFixed(3)} ${isGrams ? 'g' : 'ct'}',
                    style: style),
                if (!isWholesale)
                  Text('Rs ${amount.toStringAsFixed(2)}',
                      style: style.copyWith(
                          fontWeight: FontWeight.w900,
                          fontSize: SalesPosStyles.fontBody))
              ])
        ]));
  }
}
