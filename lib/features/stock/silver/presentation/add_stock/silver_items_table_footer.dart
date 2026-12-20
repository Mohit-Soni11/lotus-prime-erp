part of 'silver_items_table.dart';

extension _SilverItemsTableFooter on _SilverItemsTableState {
  Widget _buildBottomBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: const BoxDecoration(
        color: SilverStockColors.cardBg,
        border: Border(
          top: BorderSide(color: SilverStockColors.cardBorder, width: 1.5),
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(16)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final stackFooter = constraints.maxWidth < 980;

          if (stackFooter) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildActionButtons(),
                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(children: _buildFooterStats()),
                ),
              ],
            );
          }

          return Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _buildActionButtons(),
              const SizedBox(width: 16),
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  reverse: true,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: _buildFooterStats(),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildActionButtons() {
    return Wrap(
      spacing: 10,
      runSpacing: 8,
      children: [
        _buildAddItemButton(),
        _buildRoundOffButton(),
      ],
    );
  }

  Widget _buildAddItemButton() {
    return InkWell(
      onTap: () => ctrl.addRow(requestFocus: true),
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: SilverStockColors.success.withValues(alpha: 0.08),
          border: Border.all(
            color: SilverStockColors.success.withValues(alpha: 0.35),
            width: 1.5,
          ),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.add_circle_outline_rounded,
              color: SilverStockColors.success,
              size: 20,
            ),
            const SizedBox(width: 8),
            Text(
              'Add New Item',
              style: GoogleFonts.inter(
                color: SilverStockColors.success,
                fontSize: 13,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.1,
              ),
            ),
            const SizedBox(width: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: SilverStockColors.success.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                '[F2]',
                style: GoogleFonts.inter(
                  color: SilverStockColors.success,
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.0,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRoundOffButton() {
    final enabled = ctrl.canRoundOffInvoiceFine;
    final color =
        enabled ? SilverStockColors.accentPricing : SilverStockColors.textMuted;

    return Tooltip(
      message: 'Round valuation fine to the nearest gram',
      waitDuration: const Duration(milliseconds: 400),
      child: InkWell(
        onTap: enabled ? ctrl.roundOffInvoiceFine : null,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: color.withValues(alpha: enabled ? 0.08 : 0.04),
            border: Border.all(
              color: color.withValues(alpha: enabled ? 0.35 : 0.18),
              width: 1.5,
            ),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.exposure_plus_1_rounded, color: color, size: 20),
              const SizedBox(width: 8),
              Text(
                'Round Valuation Fine',
                style: GoogleFonts.inter(
                  color: color,
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildFooterStats() {
    return [
      _buildTotalBox(
        'TOTAL ROWS',
        ctrl.enteredRowCount.toString(),
        SilverStockColors.textDark,
      ),
      const SizedBox(width: 12),
      _buildTotalBox(
        'TOTAL WEIGHT',
        '${ctrl.totalNetWeight.toStringAsFixed(3)} g',
        SilverStockColors.brandSilver,
      ),
      const SizedBox(width: 12),
      _buildTotalBox(
        'UNITS',
        ctrl.totalQuantity.toString(),
        SilverStockColors.accentPricing,
      ),
      const SizedBox(width: 12),
      _buildTotalBox(
        'ACTUAL FINE',
        '${ctrl.totalActualFineWeight.toStringAsFixed(3)} g',
        SilverStockColors.success,
      ),
      const SizedBox(width: 12),
      _buildTotalBox(
        'VALUATION FINE',
        '${ctrl.totalValuationFineWeight.toStringAsFixed(3)} g',
        SilverStockColors.brandSilver,
      ),
      const SizedBox(width: 12),
      _buildTotalBox(
        'MAKING',
        'Rs ${ctrl.totalMakingAmount.toStringAsFixed(2)}',
        SilverStockColors.textDark,
      ),
      const SizedBox(width: 12),
      _buildTotalBox(
        'TOTAL AMOUNT',
        'Rs ${ctrl.totalEstimatedCost.toStringAsFixed(2)}',
        SilverStockColors.success,
      ),
    ];
  }

  Widget _buildTotalBox(String label, String value, Color color) {
    return Container(
      constraints: const BoxConstraints(minWidth: 128, maxWidth: 178),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        border: Border.all(color: color.withValues(alpha: 0.30), width: 1.5),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(
              fontWeight: FontWeight.w900,
              fontSize: 11,
              color: color,
              letterSpacing: 1.0,
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Text(
              value,
              maxLines: 1,
              softWrap: false,
              style: GoogleFonts.manrope(
                fontWeight: FontWeight.w900,
                fontSize: 15,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
