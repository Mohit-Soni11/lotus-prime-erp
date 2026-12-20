import 'package:flutter/material.dart';
import '../../../theme/sales/sales_pos_theme/sales_pos_theme.dart';

/// One column definition keeps the headings aligned with their input fields.
/// A narrower window scales the same row instead of moving fields below it.
class PosTableViewport extends StatelessWidget {
  const PosTableViewport(
      {super.key,
      required this.wholesale,
      this.settlement = false,
      this.cells});
  final bool wholesale, settlement;
  final List<Widget>? cells;

  List<(String, int)> get _columns => [
        ('S.No.', 12),
        ('METAL', 30),
        if (!settlement || !wholesale)
          ('ITEM DESCRIPTION', wholesale ? 30 : 40),
        if (!settlement) ...[
          ('QTY', 23),
          if (!wholesale) ...[('HUID / SET', 30), ('PURITY', 23)],
        ],
        ('GR. WT', 21),
        ('LESS', wholesale && !settlement ? 31 : 21),
        ('NET WT', 21),
        if (settlement || wholesale) ...[
          (wholesale ? 'TUNCH' : 'PURITY', 22),
          ('FINE WT', 21),
        ],
        if (!wholesale) ('RATE', 28),
        if (!settlement) (wholesale ? 'LABOUR CHARGE' : 'MAKING', 33),
        if (!settlement || !wholesale)
          (
            settlement
                ? 'VALUE'
                : wholesale
                    ? 'MAKING AMT'
                    : 'TOTAL',
            33
          ),
        ('', 11),
      ];

  @override
  Widget build(BuildContext context) {
    final columns = _columns;
    final inputs = cells;
    assert(inputs == null || inputs.length == columns.length);
    final row = LayoutBuilder(builder: (context, box) {
      // A button, dropdown or unit picker needs a minimum amount of space.
      // Use exactly the same widths for the headings and all editable rows.
      final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
      final minimum = (settlement ? (wholesale ? 700.0 : 940.0) : 1120.0) +
          (scale - 1).clamp(0.0, 1.0) * 540;
      final width = box.maxWidth < minimum ? minimum : box.maxWidth;
      return FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: SizedBox(
            width: width,
            child: Row(children: [
              for (int i = 0; i < columns.length; i++) ...[
                if (i > 0) const SizedBox(width: 5),
                Expanded(
                    flex: columns[i].$2,
                    child: inputs?[i] ?? _heading(columns[i].$1)),
              ]
            ])),
      );
    });
    if (inputs != null) return row;
    return Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: const BoxDecoration(
            color: SalesPosColors.bodyBg,
            border: Border(
                bottom:
                    BorderSide(color: SalesPosColors.bodyBorder, width: 1.5))),
        child: row);
  }

  Widget _heading(String label) {
    if (label.isEmpty) {
      return const Icon(Icons.more_horiz_rounded,
          size: 16, color: SalesPosColors.textDark, semanticLabel: 'Actions');
    }
    return FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child:
            Text(label, maxLines: 1, style: SalesPosStyles.tableColumnHeader));
  }
}
