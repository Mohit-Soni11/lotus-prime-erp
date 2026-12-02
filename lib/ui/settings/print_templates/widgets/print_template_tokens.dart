part of '../print_templates_screen.dart';

abstract final class _PrintTemplateTokens {
  static const canvas = Color(0xFFFAF6EF);
  static const surface = Colors.white;
  static const ink = Color(0xFF111827);
  static const body = Color(0xFF243044);
  static const border = Color(0xFFE9DECE);
  static const gold = Color(0xFFBE8308);
  static const goldSoft = Color(0xFFFFF3D7);
  static const green = Color(0xFF167447);
  static const greenSoft = Color(0xFFE5F5EA);

  static const sectionLabel = TextStyle(
    color: ink,
    fontSize: 13,
    fontWeight: FontWeight.w800,
    letterSpacing: 0.8,
  );

  static BoxDecoration panel({Color color = surface}) => BoxDecoration(
        color: color,
        border: Border.all(color: border),
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0C49300B),
            blurRadius: 18,
            offset: Offset(0, 5),
          ),
        ],
      );
}
