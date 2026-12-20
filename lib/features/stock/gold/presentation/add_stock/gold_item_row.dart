import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lotus_erp/features/stock/gold/application/gold_stock_controller.dart';
import 'package:lotus_erp/theme/stock/add_stock/add_stock_gold/gold_stock_colors.dart';

import 'package:lotus_erp/features/stock/gold/domain/models/gold_item_model.dart';
import 'package:lotus_erp/features/stock/gold/domain/models/gold_quantity_unit.dart';

part 'gold_item_row_widgets.dart';
part 'gold_item_row_item_fields.dart';

const double _invoiceFieldHeight = 40;
const double _invoiceFieldRadius = 8;

class GoldItemRow extends StatefulWidget {
  final int index;
  final GoldItemModel model;
  final GoldStockController ctrl;

  const GoldItemRow({
    super.key,
    required this.index,
    required this.model,
    required this.ctrl,
  });

  @override
  State<GoldItemRow> createState() => _GoldItemRowState();
}

class _GoldItemRowState extends State<GoldItemRow> {
  bool _isHovered = false;

  @override
  void initState() {
    super.initState();
    _handlePendingFocus();
  }

  @override
  void didUpdateWidget(covariant GoldItemRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    _handlePendingFocus();
  }

  void _handlePendingFocus() {
    if (!widget.ctrl.shouldRequestGoldFocus(widget.model.id)) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      widget.model.categoryFocus.requestFocus();
      widget.ctrl.clearGoldFocusRequest(widget.model.id);
    });
  }

  @override
  Widget build(BuildContext context) {
    final isEven = widget.index.isEven;

    return Focus(
      onFocusChange: (hasFocus) {
        if (hasFocus) {
          widget.ctrl.setGoldActiveRow(widget.model.id);
        }
      },
      child: ListenableBuilder(
        listenable: widget.model,
        builder: (context, _) {
          widget.model.syncHuidInputsWithPieces();
          return MouseRegion(
            onEnter: (_) => setState(() => _isHovered = true),
            onExit: (_) => setState(() => _isHovered = false),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 140),
              curve: Curves.easeOut,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: _isHovered
                    ? GoldStockColors.cardHoverBg
                    : (isEven
                        ? GoldStockColors.bodyBg
                        : GoldStockColors.cardBg),
                border: const Border(
                  bottom: BorderSide(
                    color: GoldStockColors.cardBorder,
                    width: 1,
                  ),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(flex: 2, child: _buildSNo()),
                  const SizedBox(width: 4),
                  Expanded(flex: 3, child: _buildCategoryField()),
                  const SizedBox(width: 4),
                  Expanded(flex: 3, child: _buildSegmentField()),
                  const SizedBox(width: 4),
                  Expanded(
                    flex: 4,
                    child: _GoldTextField(
                      controller: widget.model.itemNameCtrl,
                      focusNode: widget.model.itemNameFocus,
                      hint: 'Item name',
                      textInputAction: TextInputAction.next,
                      onSubmitted: (_) =>
                          widget.model.piecesFocus.requestFocus(),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(flex: 4, child: _buildQuantityFields()),
                  const SizedBox(width: 4),
                  Expanded(flex: 4, child: _buildHuidFields()),
                  const SizedBox(width: 4),
                  Expanded(
                    flex: 2,
                    child: _GoldTextField(
                      controller: widget.model.grossCtrl,
                      focusNode: widget.model.grossFocus,
                      hint: '0.000',
                      isNumber: true,
                      textInputAction: TextInputAction.next,
                      onSubmitted: (_) => widget.model.lessFocus.requestFocus(),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    flex: 2,
                    child: _GoldTextField(
                      controller: widget.model.lessCtrl,
                      focusNode: widget.model.lessFocus,
                      hint: '0.000',
                      isNumber: true,
                      textInputAction: TextInputAction.next,
                      onSubmitted: (_) =>
                          widget.model.purityFocus.requestFocus(),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    flex: 2,
                    child: _buildAutoCell(
                      value: widget.model.netWeight.toStringAsFixed(3),
                      color: GoldStockColors.brandGold,
                      align: TextAlign.center,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    flex: 2,
                    child: _GoldTextField(
                      controller: widget.model.purityCtrl,
                      focusNode: widget.model.purityFocus,
                      hint: 'Purity',
                      isNumber: true,
                      textAlign: TextAlign.center,
                      textInputAction: TextInputAction.next,
                      onSubmitted: (_) =>
                          widget.model.wastageFocus.requestFocus(),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    flex: 2,
                    child: _GoldTextField(
                      controller: widget.model.wastageCtrl,
                      focusNode: widget.model.wastageFocus,
                      hint: '0.00',
                      isNumber: true,
                      textAlign: TextAlign.center,
                      textInputAction: TextInputAction.next,
                      onSubmitted: (_) =>
                          widget.model.makingFocus.requestFocus(),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    flex: 2,
                    child: _buildAutoCell(
                      value: widget.model.totalPurityLabel,
                      color: GoldStockColors.brandGold,
                      align: TextAlign.center,
                      isBold: true,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    flex: 2,
                    child: _buildAutoCell(
                      value: widget.model.actualFineWeight.toStringAsFixed(3),
                      color: GoldStockColors.success,
                      align: TextAlign.center,
                      isBold: true,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    flex: 2,
                    child: _buildAutoCell(
                      value:
                          widget.model.valuationFineWeight.toStringAsFixed(3),
                      color: GoldStockColors.brandGold,
                      align: TextAlign.center,
                      isBold: true,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(flex: 3, child: _buildMakingField()),
                  const SizedBox(width: 4),
                  Expanded(
                    flex: 3,
                    child: Tooltip(
                      message:
                          'Valuation fine ${widget.model.valuationFineWeight.toStringAsFixed(3)} g includes wastage and is used only for cost calculation.',
                      waitDuration: const Duration(milliseconds: 400),
                      child: _buildAutoCell(
                        value:
                            'Rs ${widget.model.totalAmount.toStringAsFixed(2)}',
                        color: GoldStockColors.textDark,
                        align: TextAlign.right,
                        isBold: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(flex: 1, child: _buildRowActions()),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSNo() {
    return Center(
      child: Container(
        width: 54,
        height: _invoiceFieldHeight,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: GoldStockColors.brandGold.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(_invoiceFieldRadius),
          border: Border.all(
            color: GoldStockColors.brandGold.withValues(alpha: 0.35),
          ),
        ),
        child: Text(
          (widget.index + 1).toString().padLeft(2, '0'),
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w900,
            color: GoldStockColors.brandGold,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
      ),
    );
  }

  Widget _buildAutoCell({
    required String value,
    required Color color,
    required TextAlign align,
    bool isBold = false,
  }) {
    return Container(
      height: _invoiceFieldHeight,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      alignment:
          align == TextAlign.center ? Alignment.center : Alignment.centerRight,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(_invoiceFieldRadius),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: align == TextAlign.center
            ? Alignment.center
            : Alignment.centerRight,
        child: Text(
          value,
          maxLines: 1,
          softWrap: false,
          textAlign: align,
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.w900,
            fontSize: isBold ? 16 : 15,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ),
    );
  }

  Widget _buildMakingField() {
    return Row(
      children: [
        Expanded(
          child: _GoldTextField(
            controller: widget.model.makingCtrl,
            focusNode: widget.model.makingFocus,
            hint: widget.model.makingHint,
            isNumber: true,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) =>
                widget.ctrl.completeRowAndAdvanceGold(widget.model.id),
          ),
        ),
        const SizedBox(width: 4),
        Tooltip(
          message: 'Toggle: /g -> Flat -> %',
          waitDuration: const Duration(milliseconds: 400),
          child: InkWell(
            onTap: widget.model.toggleMakingType,
            borderRadius: BorderRadius.circular(8),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeInOut,
              width: _invoiceFieldHeight,
              height: _invoiceFieldHeight,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: GoldStockColors.brandGold.withValues(alpha: 0.12),
                border: Border.all(
                  color: GoldStockColors.brandGold.withValues(alpha: 0.40),
                ),
                borderRadius: BorderRadius.circular(_invoiceFieldRadius),
              ),
              child: Text(
                widget.model.makingTypeSymbol,
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 13,
                  color: GoldStockColors.brandGold,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRowActions() {
    return Center(
      child: Tooltip(
        message: 'Remove item',
        waitDuration: const Duration(milliseconds: 400),
        child: InkWell(
          onTap: () => widget.ctrl.removeRow(widget.model.id),
          borderRadius: BorderRadius.circular(8),
          child: Container(
            width: _invoiceFieldHeight,
            height: _invoiceFieldHeight,
            decoration: BoxDecoration(
              color: GoldStockColors.danger.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(_invoiceFieldRadius),
              border: Border.all(
                color: GoldStockColors.danger.withValues(alpha: 0.32),
              ),
            ),
            child: const Icon(
              Icons.delete_outline_rounded,
              color: GoldStockColors.danger,
              size: 18,
            ),
          ),
        ),
      ),
    );
  }
}
