import 'package:flutter/material.dart';

import '../../../features/print_templates/domain/print_template_registry.dart';
import '../../../theme/sales/sales_pos_theme/sales_pos_theme.dart';
part 'pos_invoice_template_selector_picker.dart';

class PosInvoiceTemplateSelector extends StatelessWidget {
  final String selectedTemplateId;
  final PrintTemplateDocumentType documentType;
  final ValueChanged<String> onChanged;
  final String title;

  const PosInvoiceTemplateSelector({
    super.key,
    required this.selectedTemplateId,
    required this.onChanged,
    this.documentType = PrintTemplateDocumentType.salesInvoice,
    this.title = 'INVOICE TEMPLATE',
  });

  @override
  Widget build(BuildContext context) {
    final templates = PrintTemplateRegistry.forDocument(documentType);
    if (templates.isEmpty) return const SizedBox.shrink();

    final selectedTemplate = _resolveSelectedTemplate(templates);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: SalesPosColors.shellTextMuted,
            fontSize: SalesPosStyles.fontCaption,
            fontWeight: FontWeight.w800,
            letterSpacing: 0,
          ),
        ),
        const SizedBox(height: 10),
        InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () =>
              _showTemplatePicker(context, templates, selectedTemplate),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: SalesPosColors.shellPanelBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: SalesPosColors.brandGold.withValues(alpha: 0.45),
              ),
            ),
            child: Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    _TemplateThumbnail(template: selectedTemplate),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  selectedTemplate.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: SalesPosColors.shellTextTitle,
                                    fontSize: SalesPosStyles.fontLabel,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 0,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            selectedTemplate.shortName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: SalesPosColors.brandGold,
                              fontSize: SalesPosStyles.fontCaption,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    _ChangeButton(
                      enabled: templates.length > 1,
                      onTap: () => _showTemplatePicker(
                        context,
                        templates,
                        selectedTemplate,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    _InfoPill(
                      icon: Icons.article_outlined,
                      label: documentType.label,
                    ),
                    const SizedBox(width: 8),
                    _InfoPill(
                      icon: selectedTemplate.isSystemDefault
                          ? Icons.verified_rounded
                          : Icons.layers_rounded,
                      label: selectedTemplate.isSystemDefault
                          ? 'Default'
                          : '${templates.length} design${templates.length == 1 ? '' : 's'}',
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  PrintTemplateDefinition _resolveSelectedTemplate(
    List<PrintTemplateDefinition> templates,
  ) {
    for (final template in templates) {
      if (template.id == selectedTemplateId) return template;
    }
    final fallback = PrintTemplateRegistry.byId(selectedTemplateId);
    if (fallback.supports(documentType)) return fallback;
    return templates.first;
  }

  Future<void> _showTemplatePicker(
    BuildContext context,
    List<PrintTemplateDefinition> templates,
    PrintTemplateDefinition selectedTemplate,
  ) {
    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Close invoice design selector',
      barrierColor: Colors.black.withValues(alpha: 0.48),
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (dialogContext, _, __) {
        return Align(
          alignment: Alignment.centerRight,
          child: Material(
            color: Colors.transparent,
            child: _TemplatePickerPanel(
              title: title,
              documentType: documentType,
              templates: templates,
              selectedTemplateId: selectedTemplate.id,
              onSelect: (templateId) {
                onChanged(templateId);
                Navigator.of(dialogContext).pop();
              },
              onClose: () => Navigator.of(dialogContext).pop(),
            ),
          ),
        );
      },
      transitionBuilder: (_, animation, __, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0.12, 0),
            end: Offset.zero,
          ).animate(curved),
          child: FadeTransition(opacity: curved, child: child),
        );
      },
    );
  }
}
