part of '../print_templates_screen.dart';

class _TemplateThumbnail extends StatelessWidget {
  final PrintTemplateDefinition template;

  const _TemplateThumbnail({required this.template});

  @override
  Widget build(BuildContext context) {
    final isEconomy = template.id == PrintTemplateRegistry.lotusEconomy.id;
    final isSignature = template.id == PrintTemplateRegistry.lotusSignature.id;
    final isStandard = template.id == PrintTemplateRegistry.lotusStandard.id;
    final pageColor = isEconomy || isSignature || isStandard
        ? Colors.white
        : const Color(0xFF172437);
    final accentColor = isEconomy || isStandard
        ? const Color(0xFF111827)
        : isSignature
            ? const Color(0xFFB87819)
            : const Color(0xFFC89421);
    final lineColor = isEconomy || isStandard
        ? const Color(0xFFCBD5E1)
        : isSignature
            ? const Color(0xFFE8D7B3)
            : Colors.white.withValues(alpha: 0.86);

    return Container(
      width: 78,
      height: 116,
      padding: const EdgeInsets.all(9),
      decoration: BoxDecoration(
        color: pageColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: accentColor, width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: isEconomy ? 2 : (isSignature || isStandard ? 1.5 : 16),
            decoration: BoxDecoration(
              color: accentColor,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          const SizedBox(height: 8),
          ...List.generate(
            5,
            (index) => Container(
              height: index == 0 ? 6 : 4,
              width: index.isEven ? double.infinity : 44,
              margin: const EdgeInsets.only(bottom: 5),
              decoration: BoxDecoration(
                color: index == 0 ? accentColor : lineColor,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          if (isSignature) ...[
            const Spacer(),
            Center(
              child: Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: accentColor),
                ),
              ),
            ),
          ],
          const Spacer(),
          Row(
            children: List.generate(
              3,
              (index) => Expanded(
                child: Container(
                  height: 10,
                  margin: EdgeInsets.only(right: index == 2 ? 0 : 3),
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: isEconomy || isStandard
                          ? const Color(0xFFCBD5E1)
                          : accentColor,
                    ),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
