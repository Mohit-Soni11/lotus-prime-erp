part of '../../inventory_screen.dart';

class _BatchOverviewPanel extends StatelessWidget {
  final _InventoryBatchGroup batch;
  final StockCategory metal;
  final StockMetalUiData ui;

  const _BatchOverviewPanel({
    required this.batch,
    required this.metal,
    required this.ui,
  });

  @override
  Widget build(BuildContext context) {
    return _DossierPanel(
      icon: Icons.inventory_2_rounded,
      title: 'Batch Overview',
      subtitle: 'Supplier, quantity, purity and valuation profile',
      accent: ui.accent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (batch.supplierName.trim().isNotEmpty)
            _DossierInfoRow(label: 'Supplier', value: batch.supplierName),
          if (batch.supplierInvoiceNo.trim().isNotEmpty)
            _DossierInfoRow(
              label: 'Supplier Invoice',
              value: batch.supplierInvoiceNo,
            ),
          if (batch.taxType.trim().isNotEmpty)
            _DossierInfoRow(
                label: 'Purchase Type',
                value: batch.isGst ? 'GST Purchase' : 'Non-GST Purchase'),
          if (batch.createdAt > 0)
            _DossierInfoRow(
              label: 'Batch Date',
              value: DateFormat('dd MMM yyyy').format(
                DateTime.fromMillisecondsSinceEpoch(batch.createdAt),
              ),
            ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _DossierMetric(
                  label: 'Total Qty',
                  value: batch.totalQuantityLabel,
                  accent: ui.accent),
              if (batch.purchaseRatePerGram > 0)
                _DossierMetric(
                  label: 'Purchase Rate',
                  value: batch.hasMixedPurchaseRates
                      ? 'Mixed Rates'
                      : _purchaseRateDisplayValue(
                          metal,
                          batch.purchaseRatePerGram,
                        ),
                  accent: InvColors.brandGold,
                ),
              _DossierMetric(
                  label: 'Available Qty',
                  value: batch.availableQuantityLabel,
                  accent: InvColors.success),
              _DossierMetric(
                  label: 'Sold Qty',
                  value: batch.soldQuantityLabel,
                  accent: InvColors.danger),
              if (_hasWeightDifference(
                  batch.totalGrossWeight, batch.totalNetWeight))
                _DossierMetric(
                    label: 'Gross Weight',
                    value: '${_weight(batch.totalGrossWeight)} g',
                    accent: ui.accent),
              _DossierMetric(
                  label: 'Total Weight',
                  value: '${_weight(batch.totalNetWeight)} g',
                  accent: ui.accent),
              _DossierMetric(
                  label: 'Available Weight',
                  value: '${_weight(batch.availableNetWeight)} g',
                  accent: const Color(0xFF0F766E)),
              if (batch.soldNetWeight > 0)
                _DossierMetric(
                    label: 'Sold Weight',
                    value: '${_weight(batch.soldNetWeight)} g',
                    accent: InvColors.danger),
              if (batch.hasScaleVariance)
                _DossierMetric(
                    label: 'Scale Variance',
                    value: batch.scaleVarianceLabel,
                    accent: batch.hasResidualWeight
                        ? const Color(0xFFF59E0B)
                        : InvColors.danger),
              if (batch.purityPercent > 0)
                _DossierMetric(
                    label: 'Base Purity',
                    value: '${_percent(batch.purityPercent)}%',
                    accent: const Color(0xFF2563EB)),
              if (batch.wastagePercent > 0)
                _DossierMetric(
                    label: 'Wastage',
                    value: '${_percent(batch.wastagePercent)}%',
                    accent: const Color(0xFFF59E0B)),
              if (batch.valuationPurityPercent > 0)
                _DossierMetric(
                    label: 'Valuation Purity',
                    value: '${_percent(batch.valuationPurityPercent)}%',
                    accent: InvColors.brandGold),
              if (batch.actualFine > 0)
                _DossierMetric(
                    label: 'Actual Fine',
                    value: '${_weight(batch.actualFine)} g',
                    accent: InvColors.success),
              if (batch.valuationFine > 0)
                _DossierMetric(
                    label: 'Valuation Fine',
                    value: '${_weight(batch.valuationFine)} g',
                    accent: InvColors.brandGold),
              if (batch.isGst && batch.valuation.gstAmount > 0)
                _DossierMetric(
                    label: 'GST',
                    value: _money(batch.valuation.gstAmount),
                    accent: ui.accent),
              if (batch.valuation.grandTotal > 0)
                _DossierMetric(
                    label: 'Final Stock Value',
                    value: _money(batch.valuation.grandTotal),
                    accent: InvColors.success),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeaderActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color textColor;
  final VoidCallback? onTap;

  const _HeaderActionButton({
    required this.label,
    required this.icon,
    required this.textColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.26),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withValues(alpha: 0.36)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: textColor),
            const SizedBox(width: 8),
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w900,
                color: textColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BatchDocumentPanel extends StatelessWidget {
  final _InventoryBatchGroup batch;
  final StockMetalUiData ui;

  const _BatchDocumentPanel({
    required this.batch,
    required this.ui,
  });

  @override
  Widget build(BuildContext context) {
    final path = batch.valuation.attachmentPath.trim();
    return _DossierPanel(
      icon: Icons.attach_file_rounded,
      title: 'Supplier Bill Document',
      subtitle: 'View or locate the bill attached during stock intake',
      accent: ui.accent,
      child: Row(
        children: [
          Expanded(
            child: Text(
              path.isEmpty
                  ? 'No supplier bill attachment is linked with this batch.'
                  : path,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: path.isEmpty ? InvColors.textMuted : InvColors.textDark,
              ),
            ),
          ),
          const SizedBox(width: 12),
          _DossierActionButton(
            label: 'Open Bill',
            icon: Icons.open_in_new_rounded,
            accent: ui.accent,
            enabled: path.isNotEmpty,
            onTap: () => _openLocalPath(path),
          ),
          const SizedBox(width: 10),
          _DossierActionButton(
            label: 'Show File',
            icon: Icons.folder_open_rounded,
            accent: ui.accent,
            enabled: path.isNotEmpty,
            onTap: () => _showLocalFile(path),
          ),
        ],
      ),
    );
  }
}

class _BatchStockLedgerPanel extends StatelessWidget {
  final _InventoryBatchGroup batch;
  final StockMetalUiData ui;

  const _BatchStockLedgerPanel({
    required this.batch,
    required this.ui,
  });

  @override
  Widget build(BuildContext context) {
    return _DossierPanel(
      icon: Icons.view_list_rounded,
      title: 'Batch Item Ledger',
      subtitle: 'Item-wise quantity, unit, weight and sale balance',
      accent: ui.accent,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final itemWidth = constraints.maxWidth >= 1180
              ? (constraints.maxWidth - 24) / 3
              : constraints.maxWidth >= 760
                  ? (constraints.maxWidth - 12) / 2
                  : constraints.maxWidth;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _DossierMetric(
                    label: 'Total Qty',
                    value: batch.totalQuantityLabel,
                    accent: ui.accent,
                  ),
                  _DossierMetric(
                    label: 'Available Qty',
                    value: batch.availableQuantityLabel,
                    accent: InvColors.success,
                  ),
                  _DossierMetric(
                    label: 'Sold Qty',
                    value: batch.soldQuantityLabel,
                    accent: InvColors.danger,
                  ),
                  _DossierMetric(
                    label: 'Total Weight',
                    value: '${_weight(batch.totalNetWeight)} g',
                    accent: ui.accent,
                  ),
                  _DossierMetric(
                    label: 'Available Weight',
                    value: '${_weight(batch.availableNetWeight)} g',
                    accent: InvColors.success,
                  ),
                  if (batch.soldNetWeight > 0)
                    _DossierMetric(
                      label: 'Sold Weight',
                      value: '${_weight(batch.soldNetWeight)} g',
                      accent: InvColors.danger,
                    ),
                  if (batch.hasScaleVariance)
                    _DossierMetric(
                      label: 'Scale Variance',
                      value: batch.scaleVarianceLabel,
                      accent: batch.hasResidualWeight
                          ? const Color(0xFFF59E0B)
                          : InvColors.danger,
                    ),
                ],
              ),
              const SizedBox(height: 18),
              _DossierLedgerSection(
                title: 'Stock Item Lines',
                subtitle: 'Total, available and sold movement per item',
                units: batch.units,
                itemWidth: itemWidth,
                ui: ui,
                accent: ui.accent,
              ),
            ],
          );
        },
      ),
    );
  }
}

class _DossierLedgerSection extends StatelessWidget {
  final String title;
  final String subtitle;
  final List<_InventoryGradeUnit> units;
  final double itemWidth;
  final StockMetalUiData ui;
  final Color accent;

  const _DossierLedgerSection({
    required this.title,
    required this.subtitle,
    required this.units,
    required this.itemWidth,
    required this.ui,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: accent,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              title,
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w900,
                color: InvColors.textDark,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: accent.withValues(alpha: 0.18)),
              ),
              child: Text(
                _stockUnitCountText(units.length),
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  color: accent,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 3),
        Text(
          subtitle,
          style: GoogleFonts.inter(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: InvColors.textMuted,
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final unit in units)
              SizedBox(
                width: itemWidth,
                child: _InventoryGradeUnitCard(unit: unit, ui: ui),
              ),
          ],
        ),
      ],
    );
  }
}

Color _dossierBatchStatusAccent(_InventoryBatchGroup batch) {
  if (batch.hasScaleVariance) return const Color(0xFFF59E0B);
  if (batch.isSoldOut) return InvColors.danger;
  if (batch.isPartiallySold) return const Color(0xFFF59E0B);
  return InvColors.success;
}
