part of 'pos_sale_item_row.dart';

extension _PosSaleItemRowCharges on _PosSaleItemRowState {
  Widget _buildSaleTotalCell() {
    final warning = widget.item.shouldWarnStockCost;
    final color = widget.item.isBelowStockCost
        ? SalesPosColors.danger
        : (widget.item.isAtStockCost
            ? SalesPosColors.warning
            : SalesPosColors.bodyTextMain);
    final costBasis = widget.item.linkedStockCostBasis;
    final message = widget.item.isBelowStockCost
        ? 'Selling below stock cost. Cost Rs ${costBasis.toStringAsFixed(2)}'
        : widget.item.isAtStockCost
            ? 'Selling at stock cost. No profit on this item.'
            : 'Item total';

    return Tooltip(
      message: message,
      waitDuration: const Duration(milliseconds: 300),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          _buildAutoCell(
            value: "Rs ${widget.item.totalValue.toStringAsFixed(2)}",
            color: color,
            align: TextAlign.right,
            isBold: true,
          ),
          if (warning)
            Positioned(
              top: -5,
              right: -5,
              child: Container(
                width: 16,
                height: 16,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: color.withValues(alpha: 0.35),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.priority_high_rounded,
                  color: Colors.white,
                  size: 12,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMakingField(bool isWholesale) {
    String weightSymbol = widget.item.metal == MetalType.diamond ? "/ct" : "/g";
    String symbol = "";
    String hintText = "";

    if (widget.item.makingChargeType == MakingChargeType.percentage) {
      symbol = "%";
      hintText = "Rate %";
    } else if (widget.item.makingChargeType == MakingChargeType.perPiece) {
      symbol = "/pc";
      hintText = "Rate/pc";
    } else if (widget.item.makingChargeType == MakingChargeType.perKg) {
      symbol = "/kg";
      hintText = "Rate/kg";
    } else {
      symbol = weightSymbol;
      hintText = "Rate$weightSymbol";
    }

    return Row(
      children: [
        Expanded(
          child: PosAtomicTextField(
            controller: widget.item.makingCtrl,
            hint: hintText,
            isNumber: true,
            focusNode: widget.item.makingFocus,
            onSubmitted: (_) => widget.ctrl.addNewSaleItem(),
          ),
        ),
        const SizedBox(width: 4),
        Tooltip(
          message: isWholesale
              ? "Toggle: per gram > per kg > per piece"
              : "Toggle: rate > per piece > percentage",
          waitDuration: const Duration(milliseconds: 400),
          child: InkWell(
            onTap: () =>
                widget.item.toggleMakingChargeType(isWholesale: isWholesale),
            borderRadius: BorderRadius.circular(8),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeInOut,
              width: 38,
              height: 38,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: SalesPosColors.brandGold.withValues(alpha: 0.12),
                border: Border.all(
                    color: SalesPosColors.brandGold.withValues(alpha: 0.40)),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                symbol,
                style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: SalesPosStyles.fontLabel,
                    color: SalesPosColors.brandGold),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDeleteBtn() {
    return Center(
      child: Tooltip(
        message: "Remove item",
        waitDuration: const Duration(milliseconds: 400),
        child: InkWell(
          onTap: () => widget.ctrl.removeSaleItem(widget.index),
          borderRadius: BorderRadius.circular(8),
          child: Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: SalesPosColors.danger.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                  color: SalesPosColors.danger.withValues(alpha: 0.35)),
            ),
            child: const Icon(SalesPosIcons.deleteItem,
                color: SalesPosColors.danger, size: 20),
          ),
        ),
      ),
    );
  }
}
