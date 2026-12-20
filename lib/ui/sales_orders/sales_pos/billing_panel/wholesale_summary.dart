part of '../pos_right_billing_panel.dart';

extension _WholesaleSummary on _PosRightBillingPanelState {
  // ==========================================
  // WHOLESALE SUMMARY BOARD
  // ==========================================
  Widget _buildWholesaleSummaryBoard() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHead(
              icon: SalesPosIcons.emptyStateSync,
              title: "METAL LEDGERS",
              subtitle: "Fine metal & rate settlement"),
          _buildWholesaleMetalLedger(
              "GOLD",
              true,
              widget.ctrl.goldSoldFine,
              widget.ctrl.goldJamaFine,
              widget.ctrl.goldNetFine,
              widget.ctrl.goldBhawCtrl,
              widget.ctrl.goldBhawAmt,
              SalesPosColors.brandGold),
          _buildWholesaleMetalLedger(
              "SILVER",
              true,
              widget.ctrl.silverSoldFine,
              widget.ctrl.silverJamaFine,
              widget.ctrl.silverNetFine,
              widget.ctrl.silverBhawCtrl,
              widget.ctrl.silverBhawAmt,
              SalesPosColors.brandSilver),
          _buildWholesaleMetalLedger(
              "PLATINUM",
              true,
              widget.ctrl.platSoldFine,
              widget.ctrl.platJamaFine,
              widget.ctrl.platNetFine,
              widget.ctrl.platBhawCtrl,
              widget.ctrl.platBhawAmt,
              SalesPosColors.brandPlatinum),
          _buildWholesaleMetalLedger(
              "DIAMOND",
              false,
              widget.ctrl.diaSoldFine,
              widget.ctrl.diaJamaFine,
              widget.ctrl.diaNetFine,
              widget.ctrl.diaBhawCtrl,
              widget.ctrl.diaBhawAmt,
              SalesPosColors.brandDiamond),
          if (widget.ctrl.totalMakingCharge > 0) ...[
            const SizedBox(height: 8),
            _buildSubtleRow(
                "Total Labour Charges", widget.ctrl.totalMakingCharge,
                color: SalesPosColors.bodyTextMain),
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

  Widget _buildWholesaleMetalLedger(
      String name,
      bool isGrams,
      double sold,
      double jama,
      double net,
      TextEditingController bhawCtrl,
      double bhawAmt,
      Color color) {
    if (sold == 0 && jama == 0) return const SizedBox.shrink();

    String unit = isGrams ? "g" : "ct";
    final rateHint =
        !isGrams ? "Rate /ct" : (name == "SILVER" ? "Rate /kg" : "Rate /10g");

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.05),
        border: Border.all(color: color.withValues(alpha: 0.35), width: 1.5),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("$name LEDGER",
              style: TextStyle(
                  fontWeight: FontWeight.w900,
                  color: color,
                  fontSize: SalesPosStyles.fontCaption,
                  letterSpacing: 0)),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text("Total Fine Sold:",
                  style: TextStyle(
                      fontSize: SalesPosStyles.fontLabel,
                      fontWeight: FontWeight.w800,
                      color:
                          SalesPosColors.bodyTextMain.withValues(alpha: 0.8))),
              Text("${sold.toStringAsFixed(3)} $unit",
                  style: const TextStyle(
                      fontSize: SalesPosStyles.fontLabel,
                      fontWeight: FontWeight.w900,
                      color: SalesPosColors.bodyTextMain)),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text("Total Fine Jama:",
                  style: TextStyle(
                      fontSize: SalesPosStyles.fontLabel,
                      fontWeight: FontWeight.w800,
                      color:
                          SalesPosColors.bodyTextMain.withValues(alpha: 0.8))),
              Text("- ${jama.toStringAsFixed(3)} $unit",
                  style: const TextStyle(
                      fontSize: SalesPosStyles.fontLabel,
                      fontWeight: FontWeight.w900,
                      color: SalesPosColors.danger)),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Divider(color: color.withValues(alpha: 0.3), height: 1.5),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text("Net Fine Balance:",
                  style: TextStyle(
                      fontSize: SalesPosStyles.fontBody,
                      fontWeight: FontWeight.w900,
                      color: SalesPosColors.bodyTextMain)),
              Text("${net.toStringAsFixed(3)} $unit",
                  style: TextStyle(
                      fontSize: SalesPosStyles.fontBody,
                      fontWeight: FontWeight.w900,
                      color: net < 0
                          ? SalesPosColors.success
                          : SalesPosColors.bodyTextMain)),
            ],
          ),
          if (net != 0) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                    flex: 5,
                    child: SizedBox(
                        height: 38,
                        child: TextField(
                          controller: bhawCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration: InputDecoration(
                            hintText: rateHint,
                            hintStyle: TextStyle(
                                color: color.withValues(alpha: 0.5),
                                fontSize: SalesPosStyles.fontLabel),
                            filled: true,
                            fillColor: SalesPosColors.bodyBg,
                            contentPadding:
                                const EdgeInsets.symmetric(horizontal: 10),
                            enabledBorder: OutlineInputBorder(
                                borderSide: BorderSide(
                                    color: color.withValues(alpha: 0.4),
                                    width: 1.5),
                                borderRadius: BorderRadius.circular(6)),
                            focusedBorder: OutlineInputBorder(
                                borderSide:
                                    BorderSide(color: color, width: 2.0),
                                borderRadius: BorderRadius.circular(6)),
                          ),
                          style: TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: SalesPosStyles.fontBody,
                              color: color),
                        ))),
                const SizedBox(width: 14),
                Expanded(
                    flex: 5,
                    child: Text(
                      bhawAmt < 0
                          ? "- Rs ${bhawAmt.abs().toStringAsFixed(2)}"
                          : "Rs ${bhawAmt.toStringAsFixed(2)}",
                      textAlign: TextAlign.right,
                      style: TextStyle(
                          fontSize: SalesPosStyles.fontValue,
                          fontWeight: FontWeight.w900,
                          color: bhawAmt < 0
                              ? SalesPosColors.success
                              : SalesPosColors.bodyTextMain),
                    ))
              ],
            ),
          ],
        ],
      ),
    );
  }
}
