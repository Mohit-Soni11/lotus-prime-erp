part of 'shop_print_information_widgets.dart';

class ShopPrintInformationTile extends StatelessWidget {
  final ShopPrintField field;
  final Color accent;
  final bool enabled;
  final ValueChanged<bool> onChanged;
  final VoidCallback onMissingFieldTap;

  const ShopPrintInformationTile({
    super.key,
    required this.field,
    required this.accent,
    required this.enabled,
    required this.onChanged,
    required this.onMissingFieldTap,
  });

  @override
  Widget build(BuildContext context) {
    final isAvailable = field.isConfigured;
    final isPrinted = enabled && isAvailable;
    final statusLabel = !isAvailable
        ? 'Missing data'
        : isPrinted
            ? 'Printed'
            : 'Available';
    final statusColor = !isAvailable
        ? BillingSetupColors.warning
        : isPrinted
            ? BillingSetupColors.success
            : BillingSetupColors.textMuted;
    final statusBg = !isAvailable
        ? BillingSetupColors.warningBg
        : isPrinted
            ? BillingSetupColors.successBg
            : BillingSetupColors.inputBg;
    final borderColor = !isAvailable
        ? BillingSetupColors.warning.withValues(alpha: 0.38)
        : isPrinted
            ? accent.withValues(alpha: 0.28)
            : BillingSetupColors.cardBorder;
    final backgroundColor = !isAvailable
        ? BillingSetupColors.warningBg
        : isPrinted
            ? accent.withValues(alpha: 0.07)
            : BillingSetupColors.inputBg;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  field.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    color: BillingSetupColors.textDark,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _PrintFieldStatusPill(
                label: statusLabel,
                color: statusColor,
                backgroundColor: statusBg,
              ),
              const SizedBox(width: 8),
              Transform.scale(
                scale: 0.82,
                child: Switch(
                  value: isPrinted,
                  onChanged: (value) {
                    if (!isAvailable) {
                      onMissingFieldTap();
                      return;
                    }
                    onChanged(value);
                  },
                  activeThumbColor: accent,
                  activeTrackColor: accent.withValues(alpha: 0.26),
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            field.description,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(
              color: BillingSetupColors.textMuted,
              fontSize: 11,
              height: 1.35,
              fontWeight: FontWeight.w500,
              letterSpacing: 0,
            ),
          ),
          const Spacer(),
          Row(
            children: [
              Icon(
                isAvailable
                    ? Icons.check_circle_outline_rounded
                    : Icons.info_outline_rounded,
                size: 14,
                color: isAvailable ? BillingSetupColors.success : statusColor,
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  isAvailable
                      ? field.value
                      : 'Add this detail in ${field.sourceSection}.',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    color: isAvailable
                        ? BillingSetupColors.textBody
                        : BillingSetupColors.textDark,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0,
                  ),
                ),
              ),
              if (!isAvailable) ...[
                const SizedBox(width: 8),
                TextButton.icon(
                  onPressed: onMissingFieldTap,
                  icon: const Icon(Icons.add_business_rounded, size: 14),
                  label: const Text('Add data'),
                  style: TextButton.styleFrom(
                    foregroundColor: BillingSetupColors.warning,
                    minimumSize: const Size(0, 30),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    textStyle: GoogleFonts.inter(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _PrintFieldStatusPill extends StatelessWidget {
  final String label;
  final Color color;
  final Color backgroundColor;

  const _PrintFieldStatusPill({
    required this.label,
    required this.color,
    required this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.22)),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: GoogleFonts.inter(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w800,
          letterSpacing: 0,
        ),
      ),
    );
  }
}

class ShopPrintGroupMeta {
  final String title;
  final String source;
  final IconData icon;
  final Color accent;

  const ShopPrintGroupMeta({
    required this.title,
    required this.source,
    required this.icon,
    required this.accent,
  });

  static ShopPrintGroupMeta forGroup(ShopPrintFieldGroup group) {
    switch (group) {
      case ShopPrintFieldGroup.identity:
        return const ShopPrintGroupMeta(
          title: 'Identity',
          source: 'Basic Info',
          icon: Icons.badge_rounded,
          accent: BillingSetupColors.brandGold,
        );
      case ShopPrintFieldGroup.contact:
        return const ShopPrintGroupMeta(
          title: 'Contact',
          source: 'Basic Info',
          icon: Icons.contact_phone_rounded,
          accent: BillingSetupColors.salesBrand,
        );
      case ShopPrintFieldGroup.statutory:
        return const ShopPrintGroupMeta(
          title: 'GST & Legal',
          source: 'GST & Legal',
          icon: Icons.verified_rounded,
          accent: BillingSetupColors.purchaseBrand,
        );
      case ShopPrintFieldGroup.address:
        return const ShopPrintGroupMeta(
          title: 'Address',
          source: 'Address',
          icon: Icons.location_on_rounded,
          accent: BillingSetupColors.girviBrand,
        );
      case ShopPrintFieldGroup.social:
        return const ShopPrintGroupMeta(
          title: 'Social Channels',
          source: 'Branding',
          icon: Icons.campaign_rounded,
          accent: BillingSetupColors.info,
        );
      case ShopPrintFieldGroup.banking:
        return const ShopPrintGroupMeta(
          title: 'Payment Details',
          source: 'Banking',
          icon: Icons.account_balance_rounded,
          accent: BillingSetupColors.success,
        );
    }
  }
}

class _MetricPill extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final Color? backgroundColor;

  const _MetricPill({
    required this.label,
    required this.icon,
    this.color = BillingSetupColors.success,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: backgroundColor ?? BillingSetupColors.inputBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.22)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: GoogleFonts.inter(
              color: BillingSetupColors.textBody,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0,
            ),
          ),
        ],
      ),
    );
  }
}
