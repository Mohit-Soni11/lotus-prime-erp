part of '../pos_right_billing_panel.dart';

extension _DiscountControls on _PosRightBillingPanelState {
  // ==========================================
  // COMMON HELPER WIDGETS
  // ==========================================

  Widget _buildSectionHead(
      {required IconData icon,
      required String title,
      required String subtitle}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: SalesPosColors.brandGold.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                  color: SalesPosColors.brandGold.withValues(alpha: 0.35),
                  width: 1.5),
            ),
            child: Icon(icon, color: SalesPosColors.brandGold, size: 20),
          ),
          const SizedBox(width: 14),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: const TextStyle(
                      fontSize: SalesPosStyles.fontBody,
                      letterSpacing: 0,
                      color: SalesPosColors.bodyTextMain,
                      fontWeight: FontWeight.w900)),
              const SizedBox(height: 2),
              Text(subtitle,
                  style: const TextStyle(
                      fontSize: SalesPosStyles.fontCaption,
                      fontWeight: FontWeight.w800,
                      color: SalesPosColors.bodyTextMuted)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSubtleRow(String label, double amount,
      {String? customVal, Color? color}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: const TextStyle(
                  fontSize: SalesPosStyles.fontLabel,
                  fontWeight: FontWeight.w800,
                  color: SalesPosColors.bodyTextMain)),
          Text(customVal ?? "Rs ${amount.toStringAsFixed(2)}",
              style: TextStyle(
                  fontSize: SalesPosStyles.fontLabel,
                  fontWeight: FontWeight.w900,
                  color: color ?? SalesPosColors.bodyTextMain)),
        ],
      ),
    );
  }

  Widget _buildPillarRow(String label, double amount, {bool isMid = false}) {
    bool isCredit = amount < 0;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: TextStyle(
                fontSize:
                    isMid ? SalesPosStyles.fontBody : SalesPosStyles.fontInput,
                fontWeight: FontWeight.w900,
                color: SalesPosColors.bodyTextMain)),
        Text(
            isCredit
                ? "- Rs ${amount.abs().toStringAsFixed(2)}"
                : "Rs ${amount.toStringAsFixed(2)}",
            style: TextStyle(
                fontSize:
                    isMid ? SalesPosStyles.fontValue : SalesPosStyles.fontTitle,
                fontWeight: FontWeight.w900,
                color: isCredit
                    ? SalesPosColors.success
                    : SalesPosColors.bodyTextMain)),
      ],
    );
  }

  Widget _buildDiscountRow() {
    final discAmt = widget.ctrl.discountAmount;
    if (widget.ctrl.presentPaymentAllocationMetals.length > 1) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: _buildSubtleRow('Metal-wise Discount', discAmt,
            customVal: '- Rs ${discAmt.toStringAsFixed(2)}'),
      );
    }
    final isPercent = widget.ctrl.discountType == DiscountType.percentage;
    // Show a warning when percentage mode exceeds 100%.
    final double inputVal = widget.ctrl.discountInputAmount;
    final bool isInvalidPct = isPercent && inputVal > 100;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Text("Discount Applied",
                      style: TextStyle(
                          fontSize: SalesPosStyles.fontLabel,
                          fontWeight: FontWeight.w900,
                          color: SalesPosColors.bodyTextMain)),
                  const SizedBox(width: 10),
                  InkWell(
                    onTap: () => widget.ctrl.toggleDiscountType(isPercent
                        ? DiscountType.flatAmount
                        : DiscountType.percentage),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                          color: SalesPosColors.bodyBg,
                          border: Border.all(
                              color: SalesPosColors.bodyBorder, width: 1.5),
                          borderRadius: BorderRadius.circular(6)),
                      child: Row(
                        children: [
                          Text(widget.ctrl.discountType.symbol,
                              style: const TextStyle(
                                  color: SalesPosColors.brandGold,
                                  fontSize: SalesPosStyles.fontLabel,
                                  fontWeight: FontWeight.w900)),
                          const SizedBox(width: 4),
                          const Icon(SalesPosIcons.arrowDown,
                              color: SalesPosColors.bodyTextMain, size: 16),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  if (discAmt > 0)
                    Padding(
                      padding: const EdgeInsets.only(right: 10),
                      child: Text("- Rs ${discAmt.toStringAsFixed(2)}",
                          style: const TextStyle(
                              fontSize: SalesPosStyles.fontBody,
                              fontWeight: FontWeight.w900,
                              color: SalesPosColors.danger)),
                    ),
                  SizedBox(
                    width: 85,
                    height: 34,
                    child: TextField(
                      controller: widget.ctrl.discountCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        color: isInvalidPct
                            ? SalesPosColors.danger
                            : SalesPosColors.danger,
                        fontSize: SalesPosStyles.fontBody,
                        fontWeight: FontWeight.w900,
                      ),
                      decoration: InputDecoration(
                        hintText: "0",
                        hintStyle: const TextStyle(
                            color: SalesPosColors.bodyTextMuted),
                        filled: true,
                        fillColor: isInvalidPct
                            ? SalesPosColors.danger.withValues(alpha: 0.08)
                            : SalesPosColors.bodyBg,
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 0),
                        enabledBorder: OutlineInputBorder(
                          borderSide: BorderSide(
                              color: isInvalidPct
                                  ? SalesPosColors.danger
                                  : SalesPosColors.bodyBorder,
                              width: isInvalidPct ? 2.0 : 1.5),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderSide: const BorderSide(
                              color: SalesPosColors.danger, width: 2.0),
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          //  Warn when percentage exceeds 100%.
          if (isInvalidPct)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  const Icon(Icons.warning_amber_rounded,
                      color: SalesPosColors.danger, size: 13),
                  const SizedBox(width: 4),
                  Text(
                    "Max 100%  -  Auto-capped at 100%",
                    style: TextStyle(
                        fontSize: SalesPosStyles.fontCaption,
                        color: SalesPosColors.danger.withValues(alpha: 0.85),
                        fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildRoundOffRow() {
    final roundOff = widget.ctrl.roundOffAmount;
    if (roundOff.abs() <= 0.005) return const SizedBox.shrink();

    final label = roundOff > 0
        ? "+ Rs ${roundOff.toStringAsFixed(2)}"
        : "- Rs ${roundOff.abs().toStringAsFixed(2)}";
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: _buildSubtleRow(
        "Round Off",
        roundOff,
        customVal: label,
        color: SalesPosColors.bodyTextMain,
      ),
    );
  }
}
