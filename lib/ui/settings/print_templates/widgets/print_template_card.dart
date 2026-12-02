part of '../print_templates_screen.dart';

class _TemplateCard extends StatelessWidget {
  const _TemplateCard({
    required this.template,
    required this.isApplying,
    required this.isSelected,
    required this.onView,
    required this.onApply,
  });

  final PrintTemplateDefinition template;
  final bool isApplying;
  final bool isSelected;
  final VoidCallback onView;
  final VoidCallback onApply;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      key: ValueKey('print-template-card-${template.id}'),
      duration: const Duration(milliseconds: 180),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _PrintTemplateTokens.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isSelected
              ? _PrintTemplateTokens.gold
              : _PrintTemplateTokens.border,
          width: isSelected ? 1.5 : 1,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0C49300B),
            blurRadius: 18,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _TemplateThumbnail(template: template),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(template.name,
                        style: const TextStyle(
                            color: _PrintTemplateTokens.ink,
                            fontSize: 17,
                            fontWeight: FontWeight.w800)),
                    const SizedBox(height: 7),
                    _TemplateStatus(isSelected: isSelected),
                    const SizedBox(height: 8),
                    Text(template.description,
                        style: const TextStyle(
                            color: _PrintTemplateTokens.body,
                            fontSize: 13,
                            height: 1.35,
                            fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(height: 1, color: _PrintTemplateTokens.border),
          const SizedBox(height: 14),
          const Text('SUPPORTED DOCUMENTS',
              style: _PrintTemplateTokens.sectionLabel),
          const SizedBox(height: 9),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: [
              for (final type in template.supportedDocuments)
                _DocumentChip(label: type.label),
            ],
          ),
          const SizedBox(height: 14),
          Text(template.designReference,
              style: const TextStyle(
                  color: _PrintTemplateTokens.body,
                  fontSize: 12.5,
                  height: 1.35,
                  fontWeight: FontWeight.w600)),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  key: ValueKey('print-template-preview-${template.id}'),
                  onPressed: onView,
                  icon: const Icon(Icons.visibility_outlined, size: 18),
                  label: const Text('Preview'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _PrintTemplateTokens.ink,
                    side: const BorderSide(color: _PrintTemplateTokens.border),
                    textStyle: const TextStyle(fontWeight: FontWeight.w800),
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton.icon(
                  key: ValueKey('print-template-apply-${template.id}'),
                  onPressed: isApplying || isSelected ? null : onApply,
                  icon: isApplying && !isSelected
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white))
                      : Icon(
                          isSelected
                              ? Icons.check_circle_rounded
                              : Icons.check_circle_outline_rounded,
                          size: 18),
                  label: Text(isSelected ? 'Current Default' : 'Set Default'),
                  style: FilledButton.styleFrom(
                    backgroundColor: _PrintTemplateTokens.gold,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: _PrintTemplateTokens.greenSoft,
                    disabledForegroundColor: _PrintTemplateTokens.green,
                    textStyle: const TextStyle(fontWeight: FontWeight.w800),
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TemplateStatus extends StatelessWidget {
  const _TemplateStatus({required this.isSelected});

  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: isSelected
            ? _PrintTemplateTokens.greenSoft
            : _PrintTemplateTokens.goldSoft,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        isSelected ? 'CURRENT DEFAULT' : 'AVAILABLE',
        style: TextStyle(
          color: isSelected
              ? _PrintTemplateTokens.green
              : _PrintTemplateTokens.gold,
          fontSize: 10.5,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.4,
        ),
      ),
    );
  }
}
