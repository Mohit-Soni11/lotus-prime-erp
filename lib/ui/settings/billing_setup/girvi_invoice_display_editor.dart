import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../models/setting/billing_setup/girvi_billing_model.dart';
import '../../../../theme/settings/billing_setup/billing_setup_colors.dart';
part 'girvi_invoice_display_editor_settings.dart';
part 'girvi_invoice_display_editor_options.dart';

class GirviInvoiceDisplayEditor extends StatelessWidget {
  const GirviInvoiceDisplayEditor({
    super.key,
    required this.model,
    required this.selectedMetal,
    required this.onMetalChanged,
    required this.onChanged,
  });

  final GirviBillingModel model;
  final String selectedMetal;
  final ValueChanged<String> onMetalChanged;
  final ValueChanged<GirviBillingModel> onChanged;

  static const options = <GirviDisplayOption>[
    GirviDisplayOption(
      key: 'serial',
      title: 'Serial Number',
      subtitle: 'Pledged item row number',
      icon: Icons.format_list_numbered_rounded,
      group: 'Item Identity',
    ),
    GirviDisplayOption(
      key: 'metal',
      title: 'Metal',
      subtitle: 'Gold, silver, diamond or platinum',
      icon: Icons.category_outlined,
      group: 'Item Identity',
    ),
    GirviDisplayOption(
      key: 'item',
      title: 'Item Description',
      subtitle: 'Name and description entered on New Girvi',
      icon: Icons.inventory_2_outlined,
      group: 'Item Identity',
    ),
    GirviDisplayOption(
      key: 'pieces',
      title: 'Pieces (Pcs)',
      subtitle: 'Number of pledged pieces',
      icon: Icons.numbers_rounded,
      group: 'Item Identity',
    ),
    GirviDisplayOption(
      key: 'huid',
      title: 'HUID / Hallmark Number',
      subtitle: 'Hallmark, certificate or tag number',
      icon: Icons.fingerprint_rounded,
      group: 'Item Identity',
    ),
    GirviDisplayOption(
      key: 'purity',
      title: 'Purity / Tunch',
      subtitle: 'Entered metal purity such as 22K or 925',
      icon: Icons.diamond_outlined,
      group: 'Weight Details',
    ),
    GirviDisplayOption(
      key: 'gross',
      title: 'Gross Weight',
      subtitle: 'Total weight before deductions',
      icon: Icons.scale_outlined,
      group: 'Weight Details',
    ),
    GirviDisplayOption(
      key: 'less',
      title: 'Less / Stone Weight',
      subtitle: 'Stone and non-metal weight deducted',
      icon: Icons.remove_circle_outline_rounded,
      group: 'Weight Details',
    ),
    GirviDisplayOption(
      key: 'net',
      title: 'Net Weight',
      subtitle: 'Gross weight minus less weight',
      icon: Icons.balance_outlined,
      group: 'Weight Details',
    ),
    GirviDisplayOption(
      key: 'photos',
      title: 'Pledged Item Photos',
      subtitle: 'Photos attached from the item ledger',
      icon: Icons.photo_camera_outlined,
      group: 'Media',
    ),
  ];

  static const groups = [
    'Item Identity',
    'Weight Details',
    'Media',
  ];

  @override
  Widget build(BuildContext context) {
    final settings = model.settingsForMetal(selectedMetal);
    final accent = BillingSetupColors.metalAccent(selectedMetal);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 9,
          runSpacing: 9,
          children: GirviBillingMetal.supported
              .map(
                (metal) => _MetalButton(
                  metal: metal,
                  selected: metal == selectedMetal,
                  onTap: () => onMetalChanged(metal),
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 14),
        _EditorSummary(
          title:
              '${GirviBillingMetal.displayName(selectedMetal)} Girvi Invoice',
          subtitle:
              '${settings.activeFieldCount} of ${options.length} fields enabled',
          accent: accent,
        ),
        const SizedBox(height: 12),
        _GroupLegend(groups: groups, accent: accent),
        const SizedBox(height: 10),
        _OptionGrid(
          options: options,
          accent: accent,
          valueFor: (key) => readGirviItemSetting(settings, key),
          onChanged: (key, value) {
            onChanged(
              model.withMetalSettings(
                selectedMetal,
                writeGirviItemSetting(settings, key, value),
              ),
            );
          },
        ),
      ],
    );
  }
}

class GirviInvoiceDocumentEditor extends StatelessWidget {
  const GirviInvoiceDocumentEditor({
    super.key,
    required this.model,
    required this.onChanged,
  });

  final GirviBillingModel model;
  final ValueChanged<GirviBillingModel> onChanged;

  static const options = <GirviDisplayOption>[
    GirviDisplayOption(
      key: 'customerMobile',
      title: 'Customer Mobile',
      subtitle: 'Selected customer mobile number',
      icon: Icons.phone_outlined,
      group: 'Customer Details',
    ),
    GirviDisplayOption(
      key: 'customerCity',
      title: 'Customer Address',
      subtitle: 'Full address saved in the customer profile',
      icon: Icons.location_on_outlined,
      group: 'Customer Details',
    ),
    GirviDisplayOption(
      key: 'loanAmount',
      title: 'Loan Amount',
      subtitle: 'Principal amount paid against the pledge',
      icon: Icons.account_balance_wallet_outlined,
      group: 'Loan & Interest',
    ),
    GirviDisplayOption(
      key: 'interestRate',
      title: 'Monthly Interest Rate',
      subtitle: 'Interest percentage per month',
      icon: Icons.percent_rounded,
      group: 'Loan & Interest',
    ),
    GirviDisplayOption(
      key: 'duration',
      title: 'Loan Duration',
      subtitle: 'Configured duration in months',
      icon: Icons.timelapse_rounded,
      group: 'Loan & Interest',
    ),
    GirviDisplayOption(
      key: 'startDate',
      title: 'Start Date',
      subtitle: 'Date from which the loan begins',
      icon: Icons.event_available_outlined,
      group: 'Loan & Interest',
    ),
    GirviDisplayOption(
      key: 'maturityDate',
      title: 'Maturity Date',
      subtitle: 'System-calculated loan maturity date',
      icon: Icons.event_busy_outlined,
      group: 'Loan & Interest',
    ),
    GirviDisplayOption(
      key: 'monthlyInterest',
      title: 'Monthly Interest Amount',
      subtitle: 'Interest amount payable for one month',
      icon: Icons.calendar_view_month_outlined,
      group: 'Loan & Interest',
    ),
    GirviDisplayOption(
      key: 'totalInterest',
      title: 'Total Interest at Maturity',
      subtitle: 'Estimated interest for the full duration',
      icon: Icons.show_chart_rounded,
      group: 'Loan & Interest',
    ),
    GirviDisplayOption(
      key: 'totalDue',
      title: 'Total Amount Due',
      subtitle: 'Principal plus estimated total interest',
      icon: Icons.payments_outlined,
      group: 'Loan & Interest',
    ),
    GirviDisplayOption(
      key: 'disbursement',
      title: 'Disbursement Breakdown',
      subtitle: 'Cash, UPI, bank and cheque split',
      icon: Icons.account_balance_outlined,
      group: 'Payment & Verification',
    ),
    GirviDisplayOption(
      key: 'kycDetails',
      title: 'KYC Type & Number',
      subtitle: 'Identity document name and card number',
      icon: Icons.badge_outlined,
      group: 'Payment & Verification',
    ),
    GirviDisplayOption(
      key: 'kycPhoto',
      title: 'KYC Card Photo',
      subtitle: 'Attached identity document image',
      icon: Icons.document_scanner_outlined,
      group: 'Payment & Verification',
    ),
    GirviDisplayOption(
      key: 'notes',
      title: 'Notes & Remarks',
      subtitle: 'Print entered remarks on the customer receipt',
      icon: Icons.notes_rounded,
      group: 'Payment & Verification',
    ),
    GirviDisplayOption(
      key: 'terms',
      title: 'Terms & Conditions',
      subtitle: 'Print bilingual Girvi terms line by line',
      icon: Icons.gavel_outlined,
      group: 'Print Content',
    ),
    GirviDisplayOption(
      key: 'declaration',
      title: 'Customer Declaration',
      subtitle: 'Print bilingual declaration above the signature area',
      icon: Icons.fact_check_outlined,
      group: 'Print Content',
    ),
    GirviDisplayOption(
      key: 'footer',
      title: 'Footer Message',
      subtitle: 'Print the optional saved footer message',
      icon: Icons.vertical_align_bottom_rounded,
      group: 'Print Content',
    ),
  ];

  static const groups = [
    'Customer Details',
    'Loan & Interest',
    'Payment & Verification',
    'Print Content',
  ];

  @override
  Widget build(BuildContext context) {
    const accent = BillingSetupColors.grvTerms;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _EditorSummary(
          title: 'Customer Receipt Sections',
          subtitle:
              '${model.visibleDocumentFieldCount} of ${options.length} fields enabled',
          accent: accent,
        ),
        const SizedBox(height: 12),
        const _GroupLegend(groups: groups, accent: accent),
        const SizedBox(height: 10),
        _OptionGrid(
          options: options,
          accent: accent,
          valueFor: (key) => readGirviDocumentSetting(model, key),
          onChanged: (key, value) =>
              onChanged(writeGirviDocumentSetting(model, key, value)),
        ),
      ],
    );
  }
}
