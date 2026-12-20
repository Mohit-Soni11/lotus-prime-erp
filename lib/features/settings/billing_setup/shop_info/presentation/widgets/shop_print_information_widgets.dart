import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:lotus_erp/features/settings/billing_setup/shop_info/domain/shop_print_information.dart';
import 'package:lotus_erp/theme/settings/billing_setup/billing_setup_colors.dart';
part 'shop_print_information_tiles.dart';

class ShopPrintInformationSummary extends StatelessWidget {
  final ShopPrintInformationState state;
  final VoidCallback onOpenShopProfile;

  const ShopPrintInformationSummary({
    super.key,
    required this.state,
    required this.onOpenShopProfile,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: BillingSetupColors.cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: BillingSetupColors.cardBorder),
        boxShadow: const [
          BoxShadow(
            color: BillingSetupColors.shadowSubtle,
            blurRadius: 14,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 48,
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: BillingSetupColors.successBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: BillingSetupColors.successBorder),
            ),
            child: const Icon(
              Icons.storefront_rounded,
              color: BillingSetupColors.success,
              size: 25,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Shop Print Information',
                  style: GoogleFonts.manrope(
                    color: BillingSetupColors.textDark,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'Select which saved Shop Setup details should appear on printed bills, receipts and vouchers.',
                  style: GoogleFonts.inter(
                    color: BillingSetupColors.textBody,
                    fontSize: 12.5,
                    height: 1.45,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 0,
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _MetricPill(
                      label: '${state.enabledCount} enabled',
                      icon: Icons.check_circle_rounded,
                    ),
                    _MetricPill(
                      label: '${state.configuredCount} configured',
                      icon: Icons.verified_rounded,
                    ),
                    if (state.missingCount > 0)
                      _MetricPill(
                        label: '${state.missingCount} missing',
                        icon: Icons.info_outline_rounded,
                        color: BillingSetupColors.warning,
                        backgroundColor: BillingSetupColors.warningBg,
                      ),
                    _MetricPill(
                      label: '${state.fields.length} fields',
                      icon: Icons.tune_rounded,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          OutlinedButton.icon(
            onPressed: onOpenShopProfile,
            icon: const Icon(Icons.edit_note_rounded, size: 18),
            label: const Text('Open Shop Profile'),
            style: OutlinedButton.styleFrom(
              foregroundColor: BillingSetupColors.success,
              side: const BorderSide(color: BillingSetupColors.successBorder),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              textStyle: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                letterSpacing: 0,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ShopPrintInformationSection extends StatelessWidget {
  final ShopPrintFieldGroup group;
  final List<ShopPrintField> fields;
  final bool Function(ShopPrintField field) isEnabled;
  final void Function(ShopPrintField field, bool enabled) onChanged;
  final void Function(ShopPrintField field) onMissingFieldTap;

  const ShopPrintInformationSection({
    super.key,
    required this.group,
    required this.fields,
    required this.isEnabled,
    required this.onChanged,
    required this.onMissingFieldTap,
  });

  @override
  Widget build(BuildContext context) {
    final meta = ShopPrintGroupMeta.forGroup(group);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: BillingSetupColors.cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: BillingSetupColors.cardBorder),
        boxShadow: const [
          BoxShadow(
            color: BillingSetupColors.shadowSubtle,
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(meta.icon, color: meta.accent, size: 18),
              const SizedBox(width: 8),
              Text(
                meta.title,
                style: GoogleFonts.manrope(
                  color: BillingSetupColors.textDark,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0,
                ),
              ),
              const Spacer(),
              Text(
                meta.source,
                style: GoogleFonts.inter(
                  color: BillingSetupColors.textMuted,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 1180
                  ? 3
                  : constraints.maxWidth >= 760
                      ? 2
                      : 1;

              return GridView.builder(
                itemCount: fields.length,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  mainAxisExtent: 142,
                ),
                itemBuilder: (context, index) {
                  final field = fields[index];

                  return ShopPrintInformationTile(
                    field: field,
                    accent: meta.accent,
                    enabled: isEnabled(field),
                    onChanged: (value) => onChanged(field, value),
                    onMissingFieldTap: () => onMissingFieldTap(field),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}
