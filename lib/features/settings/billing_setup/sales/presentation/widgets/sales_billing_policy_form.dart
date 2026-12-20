import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../../../../models/setting/billing_setup/sales_billing_model.dart';
import '../../../../../../../theme/settings/billing_setup/billing_setup_colors.dart';
import '../../../../../../../theme/settings/billing_setup/billing_setup_strings.dart';
import '../../domain/sales_billing_metal_profile.dart';
import '../../domain/sales_billing_policy_input.dart';
import 'sales_billing_section_card.dart';
import 'sales_billing_toggle_tile.dart';
import 'sales_billing_visuals.dart';
part 'sales_billing_policy_print_settings.dart';

class SalesBillingPolicyForm extends StatelessWidget {
  final SalesBillingModel model;
  final SalesBillingPolicyInput input;
  final TextEditingController returnWindowController;
  final TextEditingController handlingChargeController;
  final TextEditingController buybackRateController;
  final TextEditingController purityDeductionController;
  final TextEditingController termsController;
  final TextEditingController returnPolicyController;
  final TextEditingController buybackPolicyController;
  final TextEditingController footerController;
  final ValueChanged<SalesBillingPolicyInput> onInputChanged;
  final ValueChanged<String> onReturnModeChanged;
  final void Function(SalesBillingFieldKey key, bool value) onFieldChanged;
  final ValueChanged<bool> onPrintTermsChanged;
  final ValueChanged<bool> onPrintReturnPolicyChanged;
  final ValueChanged<bool> onPrintBuybackPolicyChanged;
  final ValueChanged<bool> onPrintFooterChanged;
  final ValueChanged<String> onTemplateChanged;

  const SalesBillingPolicyForm({
    super.key,
    required this.model,
    required this.input,
    required this.returnWindowController,
    required this.handlingChargeController,
    required this.buybackRateController,
    required this.purityDeductionController,
    required this.termsController,
    required this.returnPolicyController,
    required this.buybackPolicyController,
    required this.footerController,
    required this.onInputChanged,
    required this.onReturnModeChanged,
    required this.onFieldChanged,
    required this.onPrintTermsChanged,
    required this.onPrintReturnPolicyChanged,
    required this.onPrintBuybackPolicyChanged,
    required this.onPrintFooterChanged,
    required this.onTemplateChanged,
  });

  @override
  Widget build(BuildContext context) {
    final accent = SalesBillingVisuals.accentFor(model.metal);

    return Column(
      children: [
        SalesBillingSectionCard(
          title: 'Invoice Item Display',
          subtitle: 'Choose the fields printed on every item row',
          icon: Icons.receipt_long_rounded,
          accent: accent,
          child: _DisplayFieldGrid(
            model: model,
            accent: accent,
            onFieldChanged: onFieldChanged,
          ),
        ),
        const SizedBox(height: 16),
        SalesBillingSectionCard(
          title: 'Return & Buyback Policy',
          subtitle:
              'Control eligibility, deductions, settlement mode and bilingual invoice copy',
          icon: Icons.swap_horiz_rounded,
          accent: accent,
          child: _PolicyFields(
            model: model,
            input: input,
            accent: accent,
            returnWindowController: returnWindowController,
            handlingChargeController: handlingChargeController,
            buybackRateController: buybackRateController,
            purityDeductionController: purityDeductionController,
            returnPolicyController: returnPolicyController,
            buybackPolicyController: buybackPolicyController,
            onInputChanged: onInputChanged,
            onReturnModeChanged: onReturnModeChanged,
          ),
        ),
        const SizedBox(height: 16),
        SalesBillingSectionCard(
          title: 'Bilingual Terms & Footer',
          subtitle:
              'English and Hindi customer copy printed line by line on the bill',
          icon: Icons.article_outlined,
          accent: accent,
          child: _TermsAndPrintFields(
            model: model,
            input: input,
            accent: accent,
            termsController: termsController,
            footerController: footerController,
            onInputChanged: onInputChanged,
            onPrintTermsChanged: onPrintTermsChanged,
            onPrintReturnPolicyChanged: onPrintReturnPolicyChanged,
            onPrintBuybackPolicyChanged: onPrintBuybackPolicyChanged,
            onPrintFooterChanged: onPrintFooterChanged,
          ),
        ),
        const SizedBox(height: 16),
        SalesBillingSectionCard(
          title: 'Invoice Design Template',
          subtitle: 'Choose the default PDF layout used by new sales invoices',
          icon: Icons.design_services_outlined,
          accent: accent,
          child: _TemplateFields(
            model: model,
            accent: accent,
            onTemplateChanged: onTemplateChanged,
          ),
        ),
      ],
    );
  }
}

class _TemplateFields extends StatelessWidget {
  final SalesBillingModel model;
  final Color accent;
  final ValueChanged<String> onTemplateChanged;

  const _TemplateFields({
    required this.model,
    required this.accent,
    required this.onTemplateChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SelectInput(
          label: BillingSetupStrings.lblTemplate,
          helper:
              'Saved per metal and applied automatically in New Sales invoice preview.',
          value: model.selectedTemplate,
          items: TemplateOptions.all,
          itemLabel: TemplateOptions.labelFor,
          accent: accent,
          onChanged: onTemplateChanged,
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: TemplateOptions.all
              .map(
                (templateId) => _TemplateStatusChip(
                  label: TemplateOptions.labelFor(templateId),
                  selected: templateId == model.selectedTemplate,
                  accent: accent,
                ),
              )
              .toList(growable: false),
        ),
      ],
    );
  }
}

class _TemplateStatusChip extends StatelessWidget {
  final String label;
  final bool selected;
  final Color accent;

  const _TemplateStatusChip({
    required this.label,
    required this.selected,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: selected ? accent.withValues(alpha: 0.10) : Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: selected
              ? accent.withValues(alpha: 0.42)
              : const Color(0xFFE5E7EB),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            selected
                ? Icons.check_circle_rounded
                : Icons.radio_button_unchecked_rounded,
            size: 15,
            color: selected ? accent : BillingSetupColors.textMuted,
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: GoogleFonts.inter(
              color: selected ? accent : BillingSetupColors.textDark,
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _DisplayFieldGrid extends StatelessWidget {
  final SalesBillingModel model;
  final Color accent;
  final void Function(SalesBillingFieldKey key, bool value) onFieldChanged;

  const _DisplayFieldGrid({
    required this.model,
    required this.accent,
    required this.onFieldChanged,
  });

  @override
  Widget build(BuildContext context) {
    final fields = SalesBillingMetalProfiles.fieldsFor(model.metal);

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 820
            ? 3
            : constraints.maxWidth >= 560
                ? 2
                : 1;
        const gap = 12.0;
        final itemWidth =
            (constraints.maxWidth - (gap * (columns - 1))) / columns;

        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: fields
              .map(
                (field) => SizedBox(
                  width: itemWidth,
                  child: SalesBillingToggleTile(
                    label: field.label,
                    description: field.description,
                    value: SalesBillingMetalProfiles.valueFor(
                      model,
                      field.key,
                    ),
                    accent: accent,
                    onChanged: (value) => onFieldChanged(field.key, value),
                  ),
                ),
              )
              .toList(growable: false),
        );
      },
    );
  }
}

class _PolicyFields extends StatelessWidget {
  final SalesBillingModel model;
  final SalesBillingPolicyInput input;
  final Color accent;
  final TextEditingController returnWindowController;
  final TextEditingController handlingChargeController;
  final TextEditingController buybackRateController;
  final TextEditingController purityDeductionController;
  final TextEditingController returnPolicyController;
  final TextEditingController buybackPolicyController;
  final ValueChanged<SalesBillingPolicyInput> onInputChanged;
  final ValueChanged<String> onReturnModeChanged;

  const _PolicyFields({
    required this.model,
    required this.input,
    required this.accent,
    required this.returnWindowController,
    required this.handlingChargeController,
    required this.buybackRateController,
    required this.purityDeductionController,
    required this.returnPolicyController,
    required this.buybackPolicyController,
    required this.onInputChanged,
    required this.onReturnModeChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _PolicyControlGrid(
          children: [
            _TextInput(
              label: 'Return Window',
              helper: 'Operational return period',
              suffix: 'days',
              controller: returnWindowController,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              onChanged: (value) => onInputChanged(
                input.copyWith(returnWindowDays: value),
              ),
            ),
            _SelectInput(
              label: 'Return Mode',
              helper: 'Customer settlement option',
              value: model.returnMode,
              items: ReturnModeOptions.all,
              itemLabel: _returnModeLabel,
              accent: accent,
              onChanged: onReturnModeChanged,
            ),
            _TextInput(
              label: 'Handling Charge',
              helper: 'Making or restocking deduction',
              suffix: '%',
              controller: handlingChargeController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [_DecimalInputFormatter()],
              onChanged: (value) => onInputChanged(
                input.copyWith(handlingChargePercent: value),
              ),
            ),
            _TextInput(
              label: 'Buyback Rate',
              helper: 'Market-rate settlement value',
              suffix: '%',
              controller: buybackRateController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [_DecimalInputFormatter()],
              onChanged: (value) => onInputChanged(
                input.copyWith(buybackRatePercent: value),
              ),
            ),
            _TextInput(
              label: 'Purity Deduction',
              helper: 'Testing or refining deduction',
              suffix: '%',
              controller: purityDeductionController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [_DecimalInputFormatter()],
              onChanged: (value) => onInputChanged(
                input.copyWith(buybackPurityDeductPercent: value),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _ResponsivePair(
          first: _TextInput(
            label: 'Return Policy',
            helper: 'English and Hindi invoice copy for return rules',
            hintText:
                'Example:\nExchange and refund both are available within 24 hours.\n24 घंटे के अंदर एक्सचेंज और रिफंड दोनों उपलब्ध हैं.\n\nDamaged items may attract making charge deduction.\nटूटी हुई वस्तु पर मेकिंग चार्ज काटा जा सकता है.',
            controller: returnPolicyController,
            maxLines: 8,
            onChanged: (value) => onInputChanged(
              input.copyWith(returnPolicyText: value),
            ),
          ),
          second: _TextInput(
            label: 'Buyback Policy',
            helper: 'English and Hindi invoice copy for buyback rules',
            hintText:
                'Example:\nBuyback value depends on purity, rate and item condition.\nबायबैक मूल्य शुद्धता, दर और वस्तु की स्थिति पर निर्भर करेगा.\n\nFinal settlement is confirmed after inspection.\nअंतिम भुगतान जांच के बाद तय होगा.',
            controller: buybackPolicyController,
            maxLines: 8,
            onChanged: (value) => onInputChanged(
              input.copyWith(buybackPolicyText: value),
            ),
          ),
        ),
      ],
    );
  }

  String _returnModeLabel(String value) {
    switch (value) {
      case ReturnModeOptions.exchangeOnly:
        return 'Exchange only';
      case ReturnModeOptions.refund:
        return 'Refund available';
      case ReturnModeOptions.both:
        return 'Exchange and refund both are available';
      default:
        return value;
    }
  }
}
