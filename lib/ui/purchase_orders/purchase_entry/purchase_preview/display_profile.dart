part of '../customer_metal_purchase_invoice_preview_screen.dart';

class _PurchaseDisplayProfileCard extends StatelessWidget {
  final PurchaseBillingModel model;
  final Color accentColor;
  final int activeFieldCount;
  final int totalFieldCount;
  final bool isLoading;
  final VoidCallback onConfigure;
  final VoidCallback onReload;

  const _PurchaseDisplayProfileCard({
    required this.model,
    required this.accentColor,
    required this.activeFieldCount,
    required this.totalFieldCount,
    required this.isLoading,
    required this.onConfigure,
    required this.onReload,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: Color.alphaBlend(
          accentColor.withValues(alpha: 0.05),
          PurchaseEntryColors.shellPanel,
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accentColor.withValues(alpha: 0.45)),
        boxShadow: [
          BoxShadow(
            color: accentColor.withValues(alpha: 0.08),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: accentColor.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(
                          color: accentColor.withValues(alpha: 0.22),
                        ),
                      ),
                      child: Icon(
                        Icons.tune_rounded,
                        size: 18,
                        color: accentColor,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${_metalLabel(model.metal)} Display Profile',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: PurchaseEntryColors.shellTitle,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            'Purchase Billing Setup controls',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: PurchaseEntryColors.shellMuted,
                              fontSize: 11,
                              height: 1.2,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _MetricPill(
                  icon: Icons.view_column_rounded,
                  label: isLoading
                      ? 'Loading Fields'
                      : '$activeFieldCount/$totalFieldCount Fields',
                  color: accentColor,
                ),
              ],
            ),
          ),
          const Divider(color: PurchaseEntryColors.shellBorder, height: 1),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: isLoading ? null : onConfigure,
                    icon: const Icon(
                      Icons.dashboard_customize_rounded,
                      size: 18,
                    ),
                    label: Text(
                      '$activeFieldCount of $totalFieldCount visible',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: accentColor.withValues(alpha: 0.14),
                      foregroundColor: accentColor,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                        side: BorderSide(
                          color: accentColor.withValues(alpha: 0.34),
                        ),
                      ),
                      textStyle: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: isLoading ? null : onReload,
                    icon: const Icon(
                      Icons.settings_backup_restore_rounded,
                      size: 17,
                    ),
                    label: const Text('Reload Saved Purchase Setup'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: PurchaseEntryColors.shellMuted,
                      side: const BorderSide(
                        color: PurchaseEntryColors.shellBorder,
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      textStyle: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static String _metalLabel(String metal) {
    switch (metal) {
      case 'gold':
        return 'GOLD';
      case 'silver':
        return 'SILVER';
      case 'platinum':
        return 'PLATINUM';
      case 'diamond':
        return 'DIAMOND';
      default:
        return metal.toUpperCase();
    }
  }
}

enum _PurchasePolicyPrintKey {
  sellerDeclaration,
  termsAndConditions,
  payoutPolicy,
  reclaimPolicy,
  footerMessage,
}

class _PurchasePolicyPrintDefinition {
  final _PurchasePolicyPrintKey key;
  final String label;
  final String description;

  const _PurchasePolicyPrintDefinition({
    required this.key,
    required this.label,
    required this.description,
  });
}

const List<_PurchasePolicyPrintDefinition> _purchasePolicyPrintDefinitions = [
  _PurchasePolicyPrintDefinition(
    key: _PurchasePolicyPrintKey.sellerDeclaration,
    label: 'Seller Declaration',
    description: 'Print seller ownership and responsibility declaration.',
  ),
  _PurchasePolicyPrintDefinition(
    key: _PurchasePolicyPrintKey.termsAndConditions,
    label: 'Terms & Conditions',
    description: 'Print purchase terms saved in Billing Setup.',
  ),
  _PurchasePolicyPrintDefinition(
    key: _PurchasePolicyPrintKey.payoutPolicy,
    label: 'Payout Policy',
    description: 'Print valuation, deduction and payout policy.',
  ),
  _PurchasePolicyPrintDefinition(
    key: _PurchasePolicyPrintKey.reclaimPolicy,
    label: 'Seller Reclaim Policy',
    description: 'Print reclaim window and penalty policy.',
  ),
  _PurchasePolicyPrintDefinition(
    key: _PurchasePolicyPrintKey.footerMessage,
    label: 'Footer Message',
    description: 'Print footer acknowledgement at the end of the invoice.',
  ),
];

bool _purchasePolicyPrintValue(
  PurchaseBillingModel model,
  _PurchasePolicyPrintKey key,
) {
  switch (key) {
    case _PurchasePolicyPrintKey.sellerDeclaration:
      return model.printSellerDeclaration;
    case _PurchasePolicyPrintKey.termsAndConditions:
      return model.printTermsAndConditions;
    case _PurchasePolicyPrintKey.payoutPolicy:
      return model.printBuybackPolicy;
    case _PurchasePolicyPrintKey.reclaimPolicy:
      return model.printReturnPolicy;
    case _PurchasePolicyPrintKey.footerMessage:
      return model.printFooterMessage;
  }
}

PurchaseBillingModel _setPurchasePolicyPrintValue(
  PurchaseBillingModel model,
  _PurchasePolicyPrintKey key,
  bool value,
) {
  switch (key) {
    case _PurchasePolicyPrintKey.sellerDeclaration:
      return model.copyWith(printSellerDeclaration: value);
    case _PurchasePolicyPrintKey.termsAndConditions:
      return model.copyWith(printTermsAndConditions: value);
    case _PurchasePolicyPrintKey.payoutPolicy:
      return model.copyWith(printBuybackPolicy: value);
    case _PurchasePolicyPrintKey.reclaimPolicy:
      return model.copyWith(printReturnPolicy: value);
    case _PurchasePolicyPrintKey.footerMessage:
      return model.copyWith(printFooterMessage: value);
  }
}
