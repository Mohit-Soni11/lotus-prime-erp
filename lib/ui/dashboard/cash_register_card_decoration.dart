part of 'cash_register_card.dart';

// â”€â”€ Extension for withColor â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
extension _TextExtension on Text {
  Text withColor(Color color) {
    return Text(
      data ?? '',
      key: key,
      style: (style ?? const TextStyle()).copyWith(color: color),
    );
  }
}

// â”€â”€ Ambient Glows â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
class _AmbientGlows extends StatelessWidget {
  const _AmbientGlows();

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: Stack(children: [
        Positioned(
          top: -40,
          right: -30,
          child: Container(
            width: 140,
            height: 140,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: CashRegisterColors.accentGold.withValues(alpha: 0.05),
              boxShadow: [
                BoxShadow(
                  color: CashRegisterColors.accentGold.withValues(alpha: 0.07),
                  blurRadius: 70,
                )
              ],
            ),
          ),
        ),
        Positioned(
          bottom: -20,
          left: -20,
          child: Container(
            width: 90,
            height: 90,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: CashRegisterColors.receivedAccent.withValues(alpha: 0.04),
              boxShadow: [
                BoxShadow(
                  color:
                      CashRegisterColors.receivedAccent.withValues(alpha: 0.05),
                  blurRadius: 50,
                )
              ],
            ),
          ),
        ),
      ]),
    );
  }
}
