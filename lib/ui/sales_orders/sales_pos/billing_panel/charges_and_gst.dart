part of '../pos_right_billing_panel.dart';

extension _ChargesAndGst on _PosRightBillingPanelState {
  Widget _buildMakingChargesSection() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, top: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () => _updateView(() => _makingExpanded = !_makingExpanded),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text("Total Making Charges",
                    style: TextStyle(
                        fontSize: SalesPosStyles.fontLabel,
                        fontWeight: FontWeight.w800,
                        color: SalesPosColors.bodyTextMain)),
                Row(
                  children: [
                    Text(
                        "Rs ${widget.ctrl.totalMakingCharge.toStringAsFixed(2)}",
                        style: const TextStyle(
                            fontSize: SalesPosStyles.fontLabel,
                            fontWeight: FontWeight.w900,
                            color: SalesPosColors.bodyTextMain)),
                    const SizedBox(width: 4),
                    Icon(
                        _makingExpanded
                            ? SalesPosIcons.arrowUp
                            : SalesPosIcons.arrowDown,
                        color: SalesPosColors.bodyTextMain,
                        size: 18),
                  ],
                ),
              ],
            ),
          ),
          if (_makingExpanded)
            Container(
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                  color: SalesPosColors.bodyBg,
                  border:
                      Border.all(color: SalesPosColors.bodyBorder, width: 1.5),
                  borderRadius: BorderRadius.circular(8)),
              child: Column(
                children: [
                  if (widget.ctrl.goldMakingCharge > 0)
                    _buildSubtleRow(
                        "Gold Making", widget.ctrl.goldMakingCharge),
                  if (widget.ctrl.silverMakingCharge > 0)
                    _buildSubtleRow(
                        "Silver Making", widget.ctrl.silverMakingCharge),
                  if (widget.ctrl.platinumMakingCharge > 0)
                    _buildSubtleRow(
                        "Platinum Making", widget.ctrl.platinumMakingCharge),
                  if (widget.ctrl.diamondMakingCharge > 0)
                    _buildSubtleRow(
                        "Diamond Making", widget.ctrl.diamondMakingCharge),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildWholesaleMetalGstBlock(
      String metalName, MetalType metal, double totalGst, Color brandColor) {
    final tax = widget.ctrl.metalTaxBreakdown(metal);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
          color: brandColor.withValues(alpha: 0.04),
          border:
              Border.all(color: brandColor.withValues(alpha: 0.25), width: 1.5),
          borderRadius: BorderRadius.circular(10)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("$metalName GST BREAKDOWN",
              style: TextStyle(
                  fontSize: SalesPosStyles.fontCaption,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0,
                  color: brandColor)),
          const SizedBox(height: 8),
          _buildSubtleRow(
              tax.metalTaxable > 0
                  ? "GST on Jewellery (${widget.ctrl.metalGstRateLabel(metal)} on Rs ${tax.metalTaxable.toStringAsFixed(2)})"
                  : "GST on Jewellery (0.00)",
              0,
              customVal: "Rs ${tax.metalTax.toStringAsFixed(2)}"),
          Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Divider(
                  color: brandColor.withValues(alpha: 0.2), height: 1.5)),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text("Total GST",
                  style: TextStyle(
                      fontSize: SalesPosStyles.fontLabel,
                      fontWeight: FontWeight.w900,
                      color: SalesPosColors.bodyTextMain)),
              Text("Rs ${totalGst.toStringAsFixed(2)}",
                  style: TextStyle(
                      fontSize: SalesPosStyles.fontBody,
                      fontWeight: FontWeight.w900,
                      color: brandColor)),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildGstDropdownSection() {
    bool isWholesale = widget.ctrl.billingMode == BillingMode.wholesale;
    String gstTitle = "Total GST (${widget.ctrl.jewelleryGstRateLabel})";
    if (widget.ctrl.gstPricingMode == GstPricingMode.inclusive) {
      gstTitle = '$gstTitle - Included';
    }
    final isInterStateSupply = widget.ctrl.isInterStateSupplyPreview;
    final classificationLines = widget.ctrl.gstClassificationLines;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8, top: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isWholesale)
            PosGstClassificationCard(
              lines: classificationLines,
            ),
          InkWell(
            onTap: () => _updateView(() => _gstExpanded = !_gstExpanded),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(gstTitle,
                    style: const TextStyle(
                        fontSize: SalesPosStyles.fontLabel,
                        fontWeight: FontWeight.w800,
                        color: SalesPosColors.bodyTextMain)),
                Row(
                  children: [
                    Text("Rs ${widget.ctrl.totalGst.toStringAsFixed(2)}",
                        style: const TextStyle(
                            fontSize: SalesPosStyles.fontLabel,
                            fontWeight: FontWeight.w900,
                            color: SalesPosColors.bodyTextMain)),
                    const SizedBox(width: 4),
                    Icon(
                        _gstExpanded
                            ? SalesPosIcons.arrowUp
                            : SalesPosIcons.arrowDown,
                        color: SalesPosColors.bodyTextMain,
                        size: 18),
                  ],
                ),
              ],
            ),
          ),
          if (_gstExpanded)
            Container(
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                  color: SalesPosColors.brandGold.withValues(alpha: 0.05),
                  border: Border.all(
                      color: SalesPosColors.brandGold.withValues(alpha: 0.25),
                      width: 1.5),
                  borderRadius: BorderRadius.circular(8)),
              child: Column(
                children: [
                  _buildSubtleRow(
                    "Supply Type",
                    0,
                    customVal: widget.ctrl.gstJurisdictionLabel,
                  ),
                  if (isInterStateSupply)
                    _buildSubtleRow(
                      "IGST (${widget.ctrl.jewelleryGstRateLabel})",
                      widget.ctrl.outputIgst,
                    )
                  else ...[
                    _buildSubtleRow(
                      isWholesale
                          ? "Total CGST Amount"
                          : "CGST (${widget.ctrl.halfJewelleryGstRateLabel})",
                      widget.ctrl.outputCgst,
                    ),
                    _buildSubtleRow(
                      isWholesale
                          ? "Total SGST Amount"
                          : "SGST (${widget.ctrl.halfJewelleryGstRateLabel})",
                      widget.ctrl.outputSgst,
                    ),
                  ],
                  Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Divider(
                          color:
                              SalesPosColors.brandGold.withValues(alpha: 0.3),
                          height: 1.5)),
                  if (isWholesale) ...[
                    if (widget.ctrl.goldNetFine != 0 ||
                        widget.ctrl.goldMakingCharge > 0)
                      _buildWholesaleMetalGstBlock("GOLD", MetalType.gold,
                          widget.ctrl.goldGst, SalesPosColors.brandGold),
                    if (widget.ctrl.silverNetFine != 0 ||
                        widget.ctrl.silverMakingCharge > 0)
                      _buildWholesaleMetalGstBlock("SILVER", MetalType.silver,
                          widget.ctrl.silverGst, SalesPosColors.brandSilver),
                    if (widget.ctrl.platNetFine != 0 ||
                        widget.ctrl.platinumMakingCharge > 0)
                      _buildWholesaleMetalGstBlock(
                          "PLATINUM",
                          MetalType.platinum,
                          widget.ctrl.platinumGst,
                          SalesPosColors.brandPlatinum),
                    if (widget.ctrl.diaNetFine != 0 ||
                        widget.ctrl.diamondMakingCharge > 0)
                      _buildWholesaleMetalGstBlock("DIAMOND", MetalType.diamond,
                          widget.ctrl.diamondGst, SalesPosColors.brandDiamond),
                  ] else ...[
                    if (widget.ctrl.totalGoldWt > 0 ||
                        widget.ctrl.goldNetFine != 0)
                      _buildSubtleRow("Gold Jewellery", 0,
                          customVal:
                              "Rs ${widget.ctrl.goldGst.toStringAsFixed(2)}"),
                    if (widget.ctrl.totalSilverWt > 0 ||
                        widget.ctrl.silverNetFine != 0)
                      _buildSubtleRow("Silver Jewellery", 0,
                          customVal:
                              "Rs ${widget.ctrl.silverGst.toStringAsFixed(2)}"),
                    if (widget.ctrl.totalPlatinumWt > 0 ||
                        widget.ctrl.platNetFine != 0)
                      _buildSubtleRow("Platinum Jewellery", 0,
                          customVal:
                              "Rs ${widget.ctrl.platinumGst.toStringAsFixed(2)}"),
                    if (widget.ctrl.totalDiamondWt > 0 ||
                        widget.ctrl.diaNetFine != 0)
                      _buildSubtleRow("Loose Diamond / Stone", 0,
                          customVal:
                              "Rs ${widget.ctrl.diamondGst.toStringAsFixed(2)}"),
                  ]
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildNonGstBadge() {
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: SalesPosColors.bodyBg,
        border: Border.all(color: SalesPosColors.bodyBorder, width: 1.5),
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Center(
        child: Text("SALES INVOICE    GST NOT APPLIED",
            style: TextStyle(
                fontSize: SalesPosStyles.fontCaption,
                fontWeight: FontWeight.w900,
                color: SalesPosColors.bodyTextMain,
                letterSpacing: 0)),
      ),
    );
  }

  void _handleParkBillPressed() {
    final parked = widget.ctrl.holdCurrentBill();
    if (!parked) {
      AppFeedback.show(
        context,
        type: AppFeedbackType.warning,
        message:
            "Finalized invoices cannot be parked. Start a new sale instead.",
      );
      return;
    }
    AppFeedback.show(
      context,
      type: AppFeedbackType.success,
      message: "Bill successfully parked!",
    );
  }
}
