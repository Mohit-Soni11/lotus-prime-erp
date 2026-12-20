part of '../pos_right_billing_panel.dart';

extension _RetailSummary on _PosRightBillingPanelState {
  // ==========================================
  // RETAIL SUMMARY BOARD
  // ==========================================
  Widget _buildRetailSummaryBoard() {
    double tradeInGoldFine = 0.0,
        tradeInSilverFine = 0.0,
        tradeInPlatinumFine = 0.0,
        tradeInDiamondFine = 0.0;
    double tradeInGoldAmt = 0.0,
        tradeInSilverAmt = 0.0,
        tradeInPlatinumAmt = 0.0,
        tradeInDiamondAmt = 0.0;

    for (var item in widget.ctrl.tradeInItems) {
      if (item.metal == MetalType.gold) {
        tradeInGoldFine += item.fineWt;
        tradeInGoldAmt += item.totalValue;
      } else if (item.metal == MetalType.silver) {
        tradeInSilverFine += item.fineWt;
        tradeInSilverAmt += item.totalValue;
      } else if (item.metal == MetalType.platinum) {
        tradeInPlatinumFine += item.fineWt;
        tradeInPlatinumAmt += item.totalValue;
      } else if (item.metal == MetalType.diamond) {
        tradeInDiamondFine += item.fineWt;
        tradeInDiamondAmt += item.totalValue;
      }
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHead(
              icon: SalesPosIcons.invoiceOutline,
              title: "INVOICE SUMMARY",
              subtitle: "Detailed itemized breakdown"),

          //if (widget.ctrl.totalGoldWt > 0) _buildSubtleRow("Gold (${widget.ctrl.totalGoldWt.toStringAsFixed(3)} g)", widget.ctrl.totalGoldAmount),
          //if (widget.ctrl.totalSilverWt > 0) _buildSubtleRow("Silver (${widget.ctrl.totalSilverWt.toStringAsFixed(3)} g)", widget.ctrl.totalSilverAmount),
          //if (widget.ctrl.totalPlatinumWt > 0) _buildSubtleRow("Platinum (${widget.ctrl.totalPlatinumWt.toStringAsFixed(3)} g)", widget.ctrl.totalPlatinumAmount),
          //if (widget.ctrl.totalDiamondWt > 0) _buildSubtleRow("Diamond (${widget.ctrl.totalDiamondWt.toStringAsFixed(3)} ct)", widget.ctrl.totalDiamondAmount),

          // 2. pos_right_billing_panel.dart
          // Inside _buildRetailSummaryBoard() method, update the metal rows to use the new 'pure' variables:

          if (widget.ctrl.totalGoldWt > 0)
            _buildSubtleRow(
                "Gold (${widget.ctrl.totalGoldWt.toStringAsFixed(3)} g)",
                widget.ctrl.pureGoldAmount),
          if (widget.ctrl.totalSilverWt > 0)
            _buildSubtleRow(
                "Silver (${widget.ctrl.totalSilverWt.toStringAsFixed(3)} g)",
                widget.ctrl.pureSilverAmount),
          if (widget.ctrl.totalPlatinumWt > 0)
            _buildSubtleRow(
                "Platinum (${widget.ctrl.totalPlatinumWt.toStringAsFixed(3)} g)",
                widget.ctrl.purePlatinumAmount),
          if (widget.ctrl.totalDiamondWt > 0)
            _buildSubtleRow(
                "Diamond (${widget.ctrl.totalDiamondWt.toStringAsFixed(3)} ct)",
                widget.ctrl.pureDiamondAmount),

          if (widget.ctrl.totalMakingCharge > 0) _buildMakingChargesSection(),

          if (widget.ctrl.tradeInMode == TradeInAdjustMode.metalAdjust) ...[
            if (tradeInGoldFine > 0)
              _buildSubtleRow("Less: Customer Gold Fine", 0,
                  customVal: "- ${tradeInGoldFine.toStringAsFixed(3)} g",
                  color: SalesPosColors.brandGold),
            if (tradeInSilverFine > 0)
              _buildSubtleRow("Less: Customer Silver Fine", 0,
                  customVal: "- ${tradeInSilverFine.toStringAsFixed(3)} g",
                  color: SalesPosColors.brandSilver),
            if (tradeInPlatinumFine > 0)
              _buildSubtleRow("Less: Customer Platinum Fine", 0,
                  customVal: "- ${tradeInPlatinumFine.toStringAsFixed(3)} g",
                  color: SalesPosColors.brandPlatinum),
            if (tradeInDiamondFine > 0)
              _buildSubtleRow("Less: Customer Diamond Fine", 0,
                  customVal: "- ${tradeInDiamondFine.toStringAsFixed(3)} ct",
                  color: SalesPosColors.brandDiamond),
          ],

          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
                color: SalesPosColors.bodyBg,
                borderRadius: BorderRadius.circular(10),
                border:
                    Border.all(color: SalesPosColors.bodyBorder, width: 1.5)),
            child: _buildPillarRow("Gross Value", widget.ctrl.grossAmount),
          ),
          const SizedBox(height: 12),

          if (widget.ctrl.tradeInMode == TradeInAdjustMode.cashAdjust &&
              widget.ctrl.totalTradeInAmount > 0)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  InkWell(
                    onTap: () =>
                        _updateView(() => _tradeInExpanded = !_tradeInExpanded),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text("Customer Metal Adjusted",
                            style: TextStyle(
                                fontSize: SalesPosStyles.fontLabel,
                                fontWeight: FontWeight.w900,
                                color: SalesPosColors.danger
                                    .withValues(alpha: 0.90))),
                        Row(
                          children: [
                            Text(
                                "- Rs ${widget.ctrl.tradeInCashDeduction.toStringAsFixed(2)}",
                                style: const TextStyle(
                                    fontSize: SalesPosStyles.fontBody,
                                    fontWeight: FontWeight.w900,
                                    color: SalesPosColors.danger)),
                            const SizedBox(width: 4),
                            Icon(
                                _tradeInExpanded
                                    ? SalesPosIcons.arrowUp
                                    : SalesPosIcons.arrowDown,
                                color: SalesPosColors.danger,
                                size: 18),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (_tradeInExpanded)
                    Container(
                      margin: const EdgeInsets.only(top: 8),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                          color: SalesPosColors.danger.withValues(alpha: 0.04),
                          border: Border.all(
                              color:
                                  SalesPosColors.danger.withValues(alpha: 0.25),
                              width: 1.5),
                          borderRadius: BorderRadius.circular(8)),
                      child: Column(
                        children: [
                          if (tradeInGoldAmt > 0)
                            _buildSubtleRow("Gold Settlement", tradeInGoldAmt,
                                color: SalesPosColors.brandGold),
                          if (tradeInSilverAmt > 0)
                            _buildSubtleRow(
                                "Silver Settlement", tradeInSilverAmt,
                                color: SalesPosColors.brandSilver),
                          if (tradeInPlatinumAmt > 0)
                            _buildSubtleRow(
                                "Platinum Settlement", tradeInPlatinumAmt,
                                color: SalesPosColors.brandPlatinum),
                          if (tradeInDiamondAmt > 0)
                            _buildSubtleRow(
                                "Diamond Settlement", tradeInDiamondAmt,
                                color: SalesPosColors.brandDiamond),
                        ],
                      ),
                    ),
                ],
              ),
            ),

          _buildDiscountRow(),
          const SizedBox(height: 8),
          _buildPillarRow(
              widget.ctrl.billType == BillType.gst
                  ? widget.ctrl.gstPricingMode == GstPricingMode.inclusive
                      ? "Taxable Value (Legacy Included)"
                      : "Taxable Value"
                  : "Net Value",
              widget.ctrl.taxableAmount,
              isMid: true),
          const SizedBox(height: 10),

          if (widget.ctrl.billType == BillType.gst)
            _buildGstDropdownSection()
          else
            _buildNonGstBadge(),
          _buildRoundOffRow(),
        ],
      ),
    );
  }
}
