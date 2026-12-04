import 'package:flutter/material.dart';

import '../../../theme/finance/bank_book/bank_book_theme.dart';

const _gold = Color(0xFFB98600);
const _line = BankBookColors.bodyBorder;

class BankBookSurface extends StatelessWidget {
  const BankBookSurface(
      {super.key,
      required this.child,
      this.highlighted = false,
      this.selected = false});

  final Widget child;
  final bool highlighted;
  final bool selected;

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
          color: highlighted ? const Color(0xFFFFF8E6) : Colors.white,
          border: Border.all(
              color: selected ? _gold : _line, width: selected ? 1.5 : 1),
          borderRadius: BorderRadius.circular(14),
          boxShadow: const [
            BoxShadow(
                color: Color(0x0B263447), blurRadius: 10, offset: Offset(0, 3)),
          ],
        ),
        child: child,
      );
}
